import Foundation
import Combine

/// 从 Keychain 里已保存的短信登录会话（SessionVault）恢复一个独立的云端客户端。
/// 旧界面登录过之后，新界面和调试页都直接复用该会话，不需要重新登录。
enum CarSession {
    struct RestoredCloud {
        let client: CarCloudClient
        let vin: String
        let clientId: String
        let saved: [String: String]
    }

    @MainActor
    static func restoreCloud(preferredVin: String) -> RestoredCloud? {
        guard let saved = SessionVault.load(),
              let deviceId = saved["deviceId"], !deviceId.isEmpty,
              let tsp = saved["tspToken"], !tsp.isEmpty else { return nil }
        let api = RisingKeyAPI(deviceId: deviceId)
        if let udid = saved["udid"], !udid.isEmpty { api.session.udid = udid }
        api.session.capiToken = saved["capiToken"] ?? ""
        api.session.tspToken = tsp
        let modelVin = preferredVin.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedVin = (saved["vin"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let useVin = modelVin.count == 17 ? modelVin : savedVin
        api.session.vin = useVin
        api.session.keyId = saved["keyId"] ?? ""
        if let uid = saved["userId"], !uid.isEmpty { api.session.userId = uid }
        if let tenant = saved["tenantCode"], !tenant.isEmpty { api.session.tenantCode = tenant }
        // 官方 4.3.2 CommandExecuteManager.postCommand：CommandRequest.clientId 与 vcResult 查询都用当前车辆 VIN，
        // 不是设备 ID；服务端按 clientId 查车辆版本中心/控车配置，传设备 ID 会得到业务码 700618。
        return RestoredCloud(client: CarCloudClient(api: api), vin: useVin,
                             clientId: useVin.count == 17 ? useVin : api.session.deviceHex, saved: saved)
    }

    static func maskedVinTail(_ vin: String) -> String {
        vin.count == 17 ? "VIN 尾号 \(vin.suffix(4))" : "未选择车辆"
    }
}

/// 采集步骤/数据段的返回三元组：状态、摘要、下一步提示。
private typealias DebugStepResult = (status: DebugStepStatus, summary: String, guidance: String?)

/// 车上调试 / 数据采集中心：把无感解锁日志（来自 PresenceModel 的只读导出）
/// 和车控需要的云端只读数据（车辆列表、整车信息、驾驶状态、场景列表/详情）与探测记录汇到一个数据包。
/// 只做只读请求；不发送任何车控指令（探测记录只在用户主动使用「车控联调」时产生）。
///
/// 现场采集复审 D01–D04：
/// - 每次采集按「轮次」（DebugRound）隔离，按车辆 key（完整 VIN / unselected）持久化到 RisingKeyDebugState.json；
/// - 成功数据段进入快照历史（A/B），失败只记错误不改写成功文本与车况摘要；
/// - 步骤解锁与完成度交给 DebugWizardPolicy，不再顺序锁云端步骤；
/// - 所有云请求在 await 后校验轮次上下文（roundID + epoch），清空/新轮/切车后的晚到响应一律丢弃。
@MainActor
final class CarDebugCenter: ObservableObject {
    @Published private(set) var sections: [CollectedSection] = []
    @Published private(set) var isCollecting = false
    @Published private(set) var lastCollectedAt: Date?
    @Published private(set) var sessionLine = "尚未读取会话"
    @Published private(set) var cloudLine = "尚未读取云端会话"
    @Published private(set) var snapshotLine = "车况摘要：尚未采集"
    @Published var notice: String?
    @Published private(set) var steps: [DebugStepRecord] = CarDebugCenter.makeDefaultSteps()
    @Published private(set) var runningStepID: String?

    // MARK: 轮次 / 历史 / 标记 / 导出状态（D02/D04）
    @Published private(set) var roundID: String = UUID().uuidString
    @Published private(set) var roundStartedAt: Date = Date()
    @Published private(set) var roundEndedAt: Date?
    @Published private(set) var vehicleContextLabel: String = "未选择车辆"
    @Published private(set) var resumableRound: DebugRound?
    @Published private(set) var snapshots: [DebugSectionSnapshot] = []
    @Published private(set) var latestErrors: [DebugSectionError] = []
    @Published private(set) var markers: [DebugEventMarker] = []
    @Published private(set) var storageWarning: String?
    @Published private(set) var preparedExport: DebugPreparedExport?
    @Published private(set) var localEvidence: DebugLocalEvidence?

    let probeRunner = ProbeRunner()
    let extraProbeRunner = ExtraProbeRunner()
    private let model: PresenceModel
    private var cloud: CarCloudClient?
    private var cloudVin = ""
    private var cloudClientId = ""
    private var noticeTask: Task<Void, Never>?
    private let persistenceURL: URL

    /// 已归档轮次（不含当前 live 轮次）。
    private var archivedRounds: [DebugRound] = []
    /// 任何数据段/步骤/标记/轮次/错误变更时 +1；persist 不加。导出准备用来判断不可变结果是否可复用。
    private var stateRevision = 0
    /// 每次新轮/切换/清空/恢复时更换；用于判定晚到的异步结果是否失效。
    private var roundEpoch = UUID()
    /// 本轮最近一次本机日志采集解析到的最新事件时间。
    private var latestLocalEventAt: Date?
    /// 观察 PresenceModel 的本机日志变化，用于 D06 提示“已准备包后有新记录”。
    private var localLogObserver: AnyCancellable?
    @Published private(set) var localLogsChangedAfterPrepared = false
    /// D08：只有持有当前 token 的任务能清理自己的 runningStepID。
    private var runGate = DebugRunGate()
    /// init 阶段避免 refreshSession 触发轮次切换。
    private var didLoadState = false
    /// 当前 live 轮次归属的车辆隔离键（完整 VIN / "unselected" / "legacy"）。
    private var vehicleKey = "unselected"

    init(model: PresenceModel? = nil, persistenceURL: URL? = nil) {
        self.model = model ?? PresenceModel.shared
        self.persistenceURL = persistenceURL ?? CarDebugCenter.defaultPersistenceURL()
        refreshSession()
        loadState()
        didLoadState = true
        syncProbeStepSummary()
        extraProbeRunner.onChange = { [weak self] in
            Task { @MainActor [weak self] in
                self?.syncExtraProbeSection()
            }
        }
        syncExtraProbeSection()
        localLogObserver = self.model.objectWillChange.sink { [weak self] _ in
            Task { @MainActor [weak self] in self?.refreshLocalLogChangeState() }
        }
        refreshLocalLogChangeState()
    }

    static func makeDefaultSteps() -> [DebugStepRecord] {
        [
            DebugStepRecord(id: DebugStepID.session, title: "检查登录会话与车辆", purpose: "确认本机已有可用的短信登录会话，并且已经选定一辆车（VIN）。这一步不访问网络。", nextHint: "会话正常后，可直接采集车辆列表。", status: .pending, summary: "尚未检查。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.vehicles, title: "车辆列表 currentVehicle", purpose: "调用云端 currentVehicle，确认当前账号能看到车辆，并核对 VIN/车型/车牌脱敏信息。", nextHint: "车辆列表正常后，可采集整车信息。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.entire, title: "整车信息 getEntireCarInfo", purpose: "拉取整车状态原始 JSON，并生成车况字段摘要（SOC/续航/充电/门锁/车窗/空调/座椅/胎压/里程/电压/位置/在线/同步时间）。", nextHint: "整车信息可用后，可采集驾驶状态。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.driver, title: "驾驶状态 getCarStatus", purpose: "拉取 getCarStatus 原始 JSON，补充驾驶/运行状态字段。", nextHint: "驾驶状态完成后，可采集场景列表。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.sceneList, title: "场景列表 list/v2", purpose: "拉取出行场景列表，确认接口是否开通、返回结构和场景数量。", nextHint: "有可用场景时，可采集场景详情。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.sceneDetails, title: "场景详情 detail/v2", purpose: "按场景列表逐个拉取 detail/v2，核对 functionArray/periodList 等字段。", nextHint: "详情完成后，可刷新第 7 步本机日志。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.localLogs, title: "无感与本机日志", purpose: "收集本机环境、无感健康摘要、停车周期、后台报告、现场摘要/系统日志、登录诊断、原始诊断文件。不访问网络。", nextHint: "本机日志始终可单独执行；如需要可做第 8 步车控联调。", status: .pending, summary: "始终可单独执行，不等待云端；建议实测离车后再执行以覆盖最新后台事件。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.probe, title: "车控字段探测（需人在车旁）", purpose: "按安全顺序逐条试发车控候选字段，并人工判定是否真的生效。只在你主动操作时发送。", nextHint: "可选步骤，可跳过；确认完需要的档位后，准备导出。", status: .pending, summary: "可选步骤：只读采集可不做，默认可跳过，不计入只读采集完成条件。", guidance: "只在车辆停稳、周围安全、实体钥匙在手时操作。先做低风险动作（寻车/空调/除雾/座椅），再做车窗/后备箱/锁车。", attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.export, title: "导出数据包", purpose: "把向导记录和所有数据段整理成一个文本包，复制或分享给自己/开发会话。", nextHint: nil, status: .pending, summary: "尚未准备导出；复制/分享前会固化本轮结束时间并刷新第 7 步本机日志，再生成清单与不可变文件。", guidance: nil, attempts: [], updatedAt: nil)
        ]
    }

    // MARK: - 会话

    private func makeCloudClient() -> (client: CarCloudClient, vin: String, clientId: String)? {
        guard let restored = CarSession.restoreCloud(preferredVin: model.normalizedVIN) else { return nil }
        return (restored.client, restored.vin, restored.clientId)
    }

    func refreshSession() {
        if let made = makeCloudClient() {
            cloud = made.client
            cloudVin = made.vin
            cloudClientId = made.clientId
            probeRunner.configure(client: made.client, vin: made.vin, clientId: made.clientId)
            extraProbeRunner.configure(client: made.client, vin: made.vin)
            if made.vin.count == 17 {
                cloudLine = "云端会话已就绪 · VIN 尾号 \(String(made.vin.suffix(4)))"
            } else {
                cloudLine = "云端会话已就绪，但还没有选择车辆（请先登录并选择车辆）"
            }
        } else {
            cloud = nil
            cloudVin = ""
            cloudClientId = ""
            probeRunner.configure(client: nil, vin: "", clientId: "")
            extraProbeRunner.configure(client: nil, vin: "")
            cloudLine = "未读取到登录凭证：请先在「我的 > 短信登录」完成登录，回前台后再采集"
        }
        let stageText: String
        switch model.stage {
        case .ready: stageText = "已登录"
        case .codeSent: stageText = "已发验证码"
        case .awaitingExchange: stageText = "等待凭证交换"
        case .idle: stageText = "未登录"
        }
        let vinText = model.normalizedVIN.count == 17 ? "已选择" : "未选择"
        let keyText = model.currentKeyReady ? "本机钥匙已就绪" : "本机钥匙未就绪"
        sessionLine = "登录：\(stageText) · 车辆：\(vinText) · \(keyText)"

        // 车辆上下文切换：只有在已加载、空闲、非采集时才切，避免打断正在进行的步骤/采集。
        if didLoadState && runningStepID == nil && !isCollecting && currentVehicleKey != vehicleKey {
            switchVehicleContext()
        }
    }

    func currentSnapshotLine() -> String { snapshotLine }

    // MARK: - 车辆上下文 / 轮次（D04）

    /// 当前车辆隔离键：云端会话 VIN（17 位）优先，其次本机模型 VIN，否则 "unselected"。
    private var currentVehicleKey: String {
        if cloudVin.count == 17 { return cloudVin }
        if model.normalizedVIN.count == 17 { return model.normalizedVIN }
        return "unselected"
    }

    private func updateVehicleContextLabel() {
        if vehicleKey.count == 17 {
            vehicleContextLabel = "VIN 尾号 \(vehicleKey.suffix(4))"
        } else if vehicleKey == "legacy" {
            vehicleContextLabel = "旧版记录"
        } else {
            vehicleContextLabel = "未选择车辆"
        }
    }

    private func currentRoundSnapshot() -> DebugRound {
        DebugRound(
            id: roundID,
            vehicleKey: vehicleKey,
            startedAt: roundStartedAt,
            endedAt: roundEndedAt,
            steps: steps,
            sections: sections,
            snapshots: snapshots,
            errors: latestErrors,
            markers: markers,
            snapshotLine: snapshotLine,
            lastCollectedAt: lastCollectedAt,
            localEvidence: localEvidence
        )
    }

    private static func mergedSteps(_ saved: [DebugStepRecord]) -> [DebugStepRecord] {
        // 保留默认步骤定义（防止未来新增步骤缺失），已有状态按 id 覆盖。
        var merged = makeDefaultSteps()
        for index in merged.indices {
            if let existing = saved.first(where: { $0.id == merged[index].id }) {
                merged[index] = existing
            }
        }
        return merged
    }

    /// 把一份轮次载入 live：running 步骤恢复为 pending，其余字段原样恢复。
    private func applyRound(_ round: DebugRound) {
        let restored = DebugWizardPolicy.restoreInterruptedSteps(round.steps, preservedSections: round.sections.count)
        steps = Self.mergedSteps(restored)
        roundID = round.id
        vehicleKey = round.vehicleKey
        roundStartedAt = round.startedAt
        roundEndedAt = round.endedAt
        sections = round.sections.map(DebugPrivacyScrub.scrubSection)
        snapshots = round.snapshots.map(DebugPrivacyScrub.scrubSnapshot)
        latestErrors = round.errors
        markers = round.markers
        snapshotLine = round.snapshotLine.isEmpty ? "车况摘要：尚未采集" : round.snapshotLine
        lastCollectedAt = round.lastCollectedAt
        localEvidence = round.localEvidence
        runningStepID = nil
        runGate.reset()
        isCollecting = false
        preparedExport = nil
        latestLocalEventAt = nil
    }

    /// 当前车辆新建空白轮次（全 pending、不继承任何完成度）。
    private func startFreshRoundState() {
        roundID = UUID().uuidString
        vehicleKey = currentVehicleKey
        roundStartedAt = Date()
        roundEndedAt = nil
        steps = Self.makeDefaultSteps()
        sections = []
        snapshots = []
        latestErrors = []
        markers = []
        snapshotLine = "车况摘要：尚未采集"
        lastCollectedAt = nil
        latestLocalEventAt = nil
        localEvidence = nil
        localLogsChangedAfterPrepared = false
        runningStepID = nil
        runGate.reset()
        isCollecting = false
        preparedExport = nil
    }

    private func newestArchivedRound(for key: String) -> DebugRound? {
        archivedRounds
            .filter { $0.vehicleKey == key && !$0.isLegacy }
            .max { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.id < rhs.id
            }
    }

    private func refreshResumableRound() {
        let key = currentVehicleKey
        resumableRound = archivedRounds
            .filter { $0.vehicleKey == key && !$0.isLegacy && $0.id != roundID }
            .max { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.id < rhs.id
            }
    }

    /// 当前轮有实际内容时才归档，避免空白轮把有内容的旧轮挤出「最近」。
    private func archiveCurrentRoundIfNeeded() {
        guard currentRoundHasContent() else { return }
        archivedRounds = DebugWizardPolicy.archiveRound(currentRoundSnapshot(), into: archivedRounds)
    }

    /// 车辆上下文变化：归档当前轮 -> 按新 key 从归档找最近轮次载入，找不到则新建。
    private func switchVehicleContext() {
        let key = currentVehicleKey
        archiveCurrentRoundIfNeeded()
        if let candidate = newestArchivedRound(for: key) {
            archivedRounds.removeAll { $0.id == candidate.id }
            applyRound(candidate)
        } else {
            startFreshRoundState()
        }
        roundEpoch = UUID()
        runningStepID = nil
        runGate.reset()
        isCollecting = false
        preparedExport = nil
        localLogsChangedAfterPrepared = false
        stateRevision += 1
        updateVehicleContextLabel()
        refreshResumableRound()
        persistJournal()
    }

    private func currentRoundHasContent() -> Bool {
        if !sections.isEmpty || !snapshots.isEmpty || !latestErrors.isEmpty || !markers.isEmpty { return true }
        if lastCollectedAt != nil { return true }
        return steps.contains { step in
            !step.attempts.isEmpty || step.status != .pending
        }
    }

    func startNewRound() {
        archiveCurrentRoundIfNeeded()
        startFreshRoundState()
        roundEpoch = UUID()
        stateRevision += 1
        updateVehicleContextLabel()
        refreshResumableRound()
        persistJournal()
        notice = "已新建本次采集轮次，不继承旧轮完成度。"
    }

    func resumeLastRound() {
        guard let target = resumableRound else { return }
        archiveCurrentRoundIfNeeded()
        archivedRounds.removeAll { $0.id == target.id }
        applyRound(target)
        roundEpoch = UUID()
        runningStepID = nil
        runGate.reset()
        isCollecting = false
        preparedExport = nil
        localLogsChangedAfterPrepared = false
        stateRevision += 1
        updateVehicleContextLabel()
        refreshResumableRound()
        persistJournal()
        notice = "已继续上次采集轮次（开始于 \(Self.timestamp(target.startedAt))）。"
    }

    func addMarker(_ kind: DebugEventMarker.Kind) {
        let now = Date()
        markers.append(DebugEventMarker(kind: kind, at: now, roundStartedAt: roundStartedAt))
        stateRevision += 1
        persistJournal()
    }

    /// D06：本机日志/事件/原始诊断文件变化指纹（不写入状态）。
    private func currentLocalLogFingerprint() -> String {
        let rawURL = model.rawDiagFileURLForExport
        let attrs = try? FileManager.default.attributesOfItem(atPath: rawURL.path)
        let rawMod = (attrs?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? -1
        let rawSize = (attrs?[.size] as? NSNumber)?.intValue ?? -1
        return [
            "br:\(model.backgroundRuntimeRevision)",
            "pr:\(model.parkingRevision)",
            "sr:\(model.shadowRevision)",
            "ev:\(model.backgroundRuntimeEventCount)",
            "raw:\(rawMod):\(rawSize)",
            "logs:\(model.fullLog.count):\(model.fieldSummaryText.count):\(model.smsSummary.count)"
        ].joined(separator: "|")
    }

    func refreshLocalLogChangeState() {
        if let prepared = preparedExport, prepared.roundID == roundID {
            localLogsChangedAfterPrepared = prepared.localFingerprint != currentLocalLogFingerprint()
        } else {
            localLogsChangedAfterPrepared = false
        }
    }

    func isSectionPlaceholder(_ section: CollectedSection) -> Bool {
        DebugExportBuilder.isPlaceholder(sectionID: section.id, text: section.text, evidence: localEvidence)
    }

    var localEventCoverage: DebugEventCoverage? {
        guard let evidence = localEvidence else { return nil }
        let collected = roundEndedAt ?? lastCollectedAt ?? Date()
        return DebugExportBuilder.eventCoverage(evidence: evidence, markers: markers, collectedAt: collected)
    }

    func errorResolution(_ error: DebugSectionError) -> Date? {
        DebugExportBuilder.errorResolution(for: error, in: currentRoundSnapshot())
    }

    func sectionCollectedAt(_ section: CollectedSection) -> Date? {
        snapshots
            .filter { $0.sectionID == section.id }
            .map { $0.collectedAt }
            .max()
    }

    func lastSuccessLabel(for sectionID: String) -> String {
        var latest = DebugHistoryPolicy.latestSnapshot(for: sectionID, in: snapshots)?.collectedAt
        if latest == nil && sectionID == "cloud-scene-" {
            latest = snapshots
                .filter { !$0.isPlaceholder && $0.sectionID.hasPrefix("cloud-scene-") }
                .map { $0.collectedAt }
                .max()
        }
        guard let latest else { return "尚无成功记录" }
        return "上次成功：\(Self.timestamp(latest))"
    }

    // MARK: - 向导（D03：解锁/完成度委托 DebugWizardPolicy）

    var orderedSteps: [DebugStepRecord] { steps }

    func step(_ id: String) -> DebugStepRecord? { steps.first(where: { $0.id == id }) }

    /// 当前 sections 的 cloud-scenes 文本能被 TravelSceneMapper.list 解析出非空场景。
    var hasUsableSceneList: Bool {
        guard let text = sections.first(where: { $0.id == "cloud-scenes" })?.text else { return false }
        let data = CarJSON.parse(text) ?? .null
        return !TravelSceneMapper.list(from: data).isEmpty
    }

    var currentStepID: String? {
        DebugWizardPolicy.currentStepID(round: currentRoundSnapshot(), hasUsableSceneList: hasUsableSceneList)
    }

    var completedCount: Int {
        DebugWizardPolicy.completedCount(round: currentRoundSnapshot(), hasUsableSceneList: hasUsableSceneList)
    }

    var totalActionableCount: Int {
        DebugWizardPolicy.totalActionableCount(hasUsableSceneList: hasUsableSceneList)
    }

    func isStepUnlocked(_ id: String) -> Bool {
        DebugWizardPolicy.isStepUnlocked(id, steps: steps, hasUsableSceneList: hasUsableSceneList)
    }

    var localRawStatus: DebugLocalRawStatus {
        guard let text = sections.first(where: { $0.id == "rawdiag" })?.text else { return .missing }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let failurePrefix = "原始诊断文件读取失败："
        if trimmed.hasPrefix("原始诊断文件读取失败") {
            let rest = trimmed.hasPrefix(failurePrefix) ? String(trimmed.dropFirst(failurePrefix.count)) : ""
            let message = rest.trimmingCharacters(in: .whitespacesAndNewlines)
            return .readFailed(message.isEmpty ? "读取失败" : message)
        }
        if trimmed.isEmpty || DebugSectionQuality.isPlaceholder(sectionID: "rawdiag", text: trimmed) {
            return .missing
        }
        return .ok
    }

    var resultItems: [DebugResultItem] {
        DebugExportBuilder.resultItems(
            round: currentRoundSnapshot(),
            runningStepID: runningStepID,
            hasUsableSceneList: hasUsableSceneList,
            localRawStatus: localRawStatus,
            probeCount: probeRunner.records.count,
            localEvidence: localEvidence,
            markers: markers
        )
    }

    // MARK: - 异步轮次守卫（D04）

    private struct AsyncContext {
        let roundID: String
        let epoch: UUID
    }

    private func captureContext() -> AsyncContext {
        AsyncContext(roundID: roundID, epoch: roundEpoch)
    }

    private func isStale(_ ctx: AsyncContext) -> Bool {
        ctx.roundID != roundID || ctx.epoch != roundEpoch
    }

    private static func discardedResult() -> DebugStepResult {
        let result: DebugStepResult = (.warning, "采集结果已丢弃（轮次已切换或清空）。", nil)
        return result
    }

    // MARK: - 单步执行

    func runStep(_ id: String) async {
        switch id {
        case DebugStepID.session:
            guard runningStepID == nil else { return }
            refreshSession()
            let ctx = captureContext()
            await runCloudStep(id: DebugStepID.session, ctx: ctx) { [self] in
                self.runSessionStepInternal(recordAsStep: false)
            }
        case DebugStepID.vehicles:
            guard runningStepID == nil else { return }
            refreshSession()
            await runVehiclesStep()
        case DebugStepID.entire:
            guard runningStepID == nil else { return }
            refreshSession()
            await runEntireStep()
        case DebugStepID.driver:
            guard runningStepID == nil else { return }
            refreshSession()
            await runDriverStep()
        case DebugStepID.sceneList:
            guard runningStepID == nil else { return }
            refreshSession()
            await runSceneListStep()
        case DebugStepID.sceneDetails:
            guard runningStepID == nil else { return }
            refreshSession()
            await runSceneDetailsStep()
        case DebugStepID.localLogs:
            // 第 7 步不被 runningStepID 阻塞：同步执行，始终可单独运行。
            refreshSession()
            runLocalLogsNow(recordStep: true)
        case DebugStepID.probe:
            markProbeOpened()
        case DebugStepID.export:
            refreshSession()
            _ = prepareExport()
        default:
            break
        }
    }

    func skipProbeStep() {
        updateStep(DebugStepID.probe, status: .skipped,
                   summary: "已跳过车控联调（稍后可回来继续）。",
                   guidance: "需要确认云端字段时，再点“打开车控联调”。")
        persistJournal()
    }

    func markProbeOpened() {
        syncProbeStepSummary(opened: true)
        persistJournal()
    }

    func refreshSnapshotSummaryForProbe() async -> String? {
        refreshSession()
        guard let cloud, cloudVin.count == 17 else { return nil }
        let ctx = captureContext()
        let title = "云端 · 整车信息 getEntireCarInfo"
        do {
            let data = try await cloud.entireCarInfo(vin: cloudVin)
            guard !isStale(ctx) else { return nil }
            let oldLine = snapshotLine
            guard DebugSnapshotQuality.hasMeaningfulContent(jsonObject: jsonObject(data)) else {
                recordFailure(sectionID: "cloud-entire", title: title, message: "车况摘要刷新返回空对象")
                return oldLine == "车况摘要：尚未采集" ? nil : oldLine
            }
            let now = Date()
            let snapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: data)
            snapshotLine = "车况摘要：" + CarSnapshotMapper.summaryLine(snapshot)
            upsertSuccessSection(id: "cloud-entire", title: title, text: Self.prettyJSON(data), collectedAt: now)
            return snapshotLine
        } catch {
            guard !isStale(ctx) else { return nil }
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            recordFailure(sectionID: "cloud-entire", title: title, message: "云车况摘要刷新失败：\(message)")
            return snapshotLine == "车况摘要：尚未采集" ? nil : snapshotLine
        }
    }

    func clearDebugData() {
        // 采集中也允许清空：换 epoch/roundID，让所有在途云请求的晚到结果失效且不回写。
        roundEpoch = UUID()
        roundID = UUID().uuidString
        runningStepID = nil
        runGate.reset()
        isCollecting = false
        archivedRounds = []
        steps = Self.makeDefaultSteps()
        sections = []
        snapshots = []
        latestErrors = []
        markers = []
        snapshotLine = "车况摘要：尚未采集"
        lastCollectedAt = nil
        latestLocalEventAt = nil
        localEvidence = nil
        roundStartedAt = Date()
        roundEndedAt = nil
        vehicleKey = currentVehicleKey
        preparedExport = nil
        localLogsChangedAfterPrepared = false
        stateRevision += 1
        updateVehicleContextLabel()
        refreshResumableRound()
        persistJournal()
        notice = "已新建空白采集轮次并清空本地采集记录（已另存的导出文件、探测记录和登录会话不受影响）。"
    }

    // MARK: - 采集（兼容旧调用）

    func collectAll() async {
        guard !isCollecting && runningStepID == nil else { return }
        notice = nil
        refreshSession()
        guard !isCollecting && runningStepID == nil else { return }
        isCollecting = true
        let ctx = captureContext()
        await runCloudStep(id: DebugStepID.session, ctx: ctx) { [self] in self.runSessionStepInternal(recordAsStep: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.vehicles, ctx: ctx) { [self] in await self.collectVehicles(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.entire, ctx: ctx) { [self] in await self.collectEntire(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.driver, ctx: ctx) { [self] in await self.collectDriver(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.sceneList, ctx: ctx) { [self] in await self.collectSceneList(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.sceneDetails, ctx: ctx) { [self] in await self.collectSceneDetails(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        runLocalLogsNow(recordStep: true)
        guard !isStale(ctx) else { return }
        isCollecting = false
        let now = Date()
        lastCollectedAt = now
        roundEndedAt = now
        stateRevision += 1
        persistJournal()
        flash("采集完成：\(sections.count) 个数据段")
    }

    func collectLocalOnly() {
        notice = nil
        refreshSession()
        _ = runSessionStepInternal(recordAsStep: true)
        runLocalLogsNow(recordStep: true)
        flash("已采集本机无感日志（不访问网络）")
    }

    func collectCloudOnly() async {
        guard !isCollecting && runningStepID == nil else { return }
        notice = nil
        refreshSession()
        guard !isCollecting && runningStepID == nil else { return }
        isCollecting = true
        let ctx = captureContext()
        await runCloudStep(id: DebugStepID.session, ctx: ctx) { [self] in self.runSessionStepInternal(recordAsStep: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.vehicles, ctx: ctx) { [self] in await self.collectVehicles(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.entire, ctx: ctx) { [self] in await self.collectEntire(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.driver, ctx: ctx) { [self] in await self.collectDriver(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.sceneList, ctx: ctx) { [self] in await self.collectSceneList(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        await runCloudStep(id: DebugStepID.sceneDetails, ctx: ctx) { [self] in await self.collectSceneDetails(updateStepRecord: false) }
        guard !isStale(ctx) else { return }
        isCollecting = false
        let now = Date()
        lastCollectedAt = now
        roundEndedAt = now
        stateRevision += 1
        persistJournal()
        flash("云端只读数据已补采（实际采集时间见各数据段）")
    }

    // MARK: - 单步执行（内部）

    @discardableResult
    private func runSessionStepInternal(recordAsStep: Bool) -> DebugStepResult {
        refreshSession()
        let hasCloud = cloud != nil
        let hasVin = cloudVin.count == 17
        let status: DebugStepStatus
        let summary: String
        let guidance: String?
        if hasCloud && hasVin {
            status = .success
            summary = "会话可用，车辆 VIN 尾号 \(String(cloudVin.suffix(4)))。可以开始采集云端数据。"
            guidance = nil
        } else if hasCloud {
            status = .failed
            summary = "已读取到登录会话，但没有选定车辆。"
            guidance = "请返回「我的 > 退出登录/登录」重新登录并选择车辆（只有一辆车会自动选择）；登录后回到本页点重试。若刚登录，先点「重新读取登录会话」。"
        } else {
            status = .failed
            summary = "未读取到可用的登录会话。"
            guidance = "请返回「我的 > 短信登录」完成登录并选择车辆；登录后回到本页点重试。若刚登录，先点「重新读取登录会话」。"
        }
        if recordAsStep {
            updateStep(DebugStepID.session, status: status, summary: summary, guidance: guidance)
        }
        return (status, summary, guidance)
    }

    private func runVehiclesStep() async {
        await runCloudStep(id: DebugStepID.vehicles) { [self] in
            await self.collectVehicles(updateStepRecord: false)
        }
    }

    private func runEntireStep() async {
        await runCloudStep(id: DebugStepID.entire) { [self] in
            await self.collectEntire(updateStepRecord: false)
        }
    }

    private func runDriverStep() async {
        await runCloudStep(id: DebugStepID.driver) { [self] in
            await self.collectDriver(updateStepRecord: false)
        }
    }

    private func runSceneListStep() async {
        await runCloudStep(id: DebugStepID.sceneList) { [self] in
            await self.collectSceneList(updateStepRecord: false)
        }
    }

    private func runSceneDetailsStep() async {
        await runCloudStep(id: DebugStepID.sceneDetails) { [self] in
            await self.collectSceneDetails(updateStepRecord: false)
        }
    }

    private func runCloudStep(id: String, ctx: AsyncContext? = nil, operation: @escaping () async -> DebugStepResult) async {
        guard runningStepID == nil else { return }
        let context = ctx ?? captureContext()
        let taskToken = UUID()
        guard runGate.begin(stepID: id, token: taskToken) else { return }
        runningStepID = runGate.runningStepID
        markStepRunning(id)
        persistJournal()
        let result = await operation()
        // 只允许本次任务清理自己的状态：若新任务已占用 gate（token 不同），finish 返回 false，绝不会清掉新任务的 runningStepID。
        let isCurrentContext = !isStale(context)
        if isCurrentContext {
            updateStep(id, status: result.status, summary: result.summary, guidance: result.guidance)
            let now = Date()
            lastCollectedAt = now
            if !isCollecting && runningStepID == id {
                roundEndedAt = now
            }
        }
        if runGate.finish(token: taskToken) {
            runningStepID = runGate.runningStepID
        }
        guard isCurrentContext else { return }
        stateRevision += 1
        persistJournal()
    }

    /// 第 7 步：同步采集本机日志并更新步骤/时间戳，不被 runningStepID 阻塞。
    private func runLocalLogsNow(recordStep: Bool) {
        let reference = Date()
        let result = collectLocalSectionsDetailed(reference: reference)
        localEvidence = result.evidence
        latestLocalEventAt = result.latestEventAt
        for section in result.sections {
            let placeholder = DebugExportBuilder.isPlaceholder(sectionID: section.id, text: section.text, evidence: result.evidence)
            upsertSuccessSection(id: section.id, title: section.title, text: section.text, collectedAt: reference, isPlaceholder: placeholder, persist: false)
        }
        if recordStep {
            let outcome = localLogsStepOutcome(result, reference: reference, markers: markers)
            updateStep(DebugStepID.localLogs, status: outcome.status, summary: outcome.summary, guidance: outcome.guidance)
        }
        let now = Date()
        lastCollectedAt = now
        if !isCollecting && runningStepID == nil {
            roundEndedAt = now
        }
        stateRevision += 1
        persistJournal()
    }

    private func requireCloudSession(stepName: String) -> (client: CarCloudClient, vin: String)? {
        refreshSession()
        guard let cloud, cloudVin.count == 17 else { return nil }
        return (cloud, cloudVin)
    }

    private func cloudSessionFailure(stepName: String, sectionID: String) -> DebugStepResult {
        let base = "未登录或未选择车辆，无法采集\(stepName)"
        let result: DebugStepResult = (.failed, failureSummary(base, sectionID: sectionID), "请先完成第 1 步：登录并选择车辆后重试。")
        return result
    }

    private func cloudFailureGuidance(_ error: Error) -> String {
        if let cloudError = error as? CarCloudError {
            switch cloudError {
            case .invalidURL:
                return "接口地址无效：请把数据包发回核对客户端配置。"
            case .tokenExpired:
                return "登录已过期：请返回「我的」重新用短信验证码登录后重试；原始错误已记录在数据段里。"
            case .http(let code):
                return "云端返回 HTTP \(code)：请检查网络，稍后重试；若持续出现，把数据包发回。"
            case .transport(_):
                return "网络异常：请确认手机网络可用后重试；必要时切换网络再试。"
            case .business(_, _):
                return "接口返回业务错误：原始错误已记录。可能是车辆离线/休眠、权限不足或接口调整；可先唤醒车辆或重新登录后重试。"
            case .malformed(_):
                return "响应结构与预期不一致：原始数据已保留，请把数据包发回核对字段。"
            }
        }
        return "发生未知错误：原始错误已记录，请重试或把数据包发回。"
    }

    /// 失败/缺失摘要统一附带上次成功信息，便于现场判断旧数据是否还在。
    private func failureSummary(_ base: String, sectionID: String) -> String {
        let label = lastSuccessLabel(for: sectionID)
        if label == "尚无成功记录" { return "\(base)（尚无成功记录）" }
        return "\(base)（当前显示\(label)）"
    }

    private func jsonObject(_ value: CarJSON) -> Any? {
        guard let compact = value.encodedString(), let data = compact.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }

    private func collectVehicles(updateStepRecord: Bool) async -> DebugStepResult {
        let title = "云端 · 车辆列表 currentVehicle"
        let sectionID = "cloud-vehicles"
        guard let session = requireCloudSession(stepName: "车辆列表") else {
            let result = cloudSessionFailure(stepName: "车辆列表", sectionID: sectionID)
            if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let ctx = captureContext()
        do {
            let data = try await session.client.currentVehicles()
            guard !isStale(ctx) else { return Self.discardedResult() }
            let meaningful = DebugSnapshotQuality.hasMeaningfulContent(jsonObject: jsonObject(data))
            let vehicles = CarVehicleListMapper.vehicles(from: data)
            if !meaningful || vehicles.isEmpty {
                recordFailure(sectionID: sectionID, title: title, message: "返回空对象或未解析出车辆（原始：\(DebugPrivacyScrub.scrubJSONText(Self.prettyJSON(data)))）")
                let guidance: String
                if meaningful {
                    guidance = "请求成功但没有解析出车辆，可能字段名不同或账号下暂无车辆；旧的成功车辆数据保持显示，可继续后续步骤并核对接口字段。"
                } else {
                    guidance = "云端返回空对象，可能车辆离线/休眠或接口异常；旧的成功车辆数据保持显示，可稍后重试。"
                }
                let result: DebugStepResult = (.warning, failureSummary("车辆列表未取得有效数据", sectionID: sectionID), guidance)
                if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.status, summary: result.summary, guidance: result.guidance) }
                return result
            }
            let now = Date()
            upsertSuccessSection(id: sectionID, title: title, text: Self.prettyJSON(data), collectedAt: now)
            let names = vehicles.prefix(3).map { vehicle -> String in
                let tail = String((vehicle.vin ?? "").suffix(4))
                return "\(vehicle.modelName ?? "车辆")/\(vehicle.plateMasked ?? "无车牌")/尾号\(tail)"
            }.joined(separator: "；")
            let result: DebugStepResult = (.success, "已获取 \(vehicles.count) 辆车：\(names)", nil)
            if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        } catch {
            guard !isStale(ctx) else { return Self.discardedResult() }
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            recordFailure(sectionID: sectionID, title: title, message: "车辆列表采集失败：\(message)")
            let result: DebugStepResult = (.failed,
                                           failureSummary("车辆列表采集失败：\(message)", sectionID: sectionID),
                                           cloudFailureGuidance(error) + " 若仍失败，请重新登录后重试；旧的成功车辆数据保持显示。")
            if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
    }

    private func collectEntire(updateStepRecord: Bool) async -> DebugStepResult {
        let title = "云端 · 整车信息 getEntireCarInfo"
        let sectionID = "cloud-entire"
        guard let session = requireCloudSession(stepName: "整车信息") else {
            let result = cloudSessionFailure(stepName: "整车信息", sectionID: sectionID)
            if updateStepRecord { updateStep(DebugStepID.entire, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let ctx = captureContext()
        do {
            let data = try await session.client.entireCarInfo(vin: session.vin)
            guard !isStale(ctx) else { return Self.discardedResult() }
            let now = Date()
            guard DebugSnapshotQuality.hasMeaningfulContent(jsonObject: jsonObject(data)) else {
                recordFailure(sectionID: sectionID, title: title, message: "返回空对象或无有效字段，未覆盖上次成功")
                let result: DebugStepResult = (.warning,
                                               failureSummary("整车信息未取得有效数据", sectionID: sectionID),
                                               "云端返回空对象或无有效字段，旧的成功车况保持显示；可先唤醒车辆后重试。")
                if updateStepRecord { updateStep(DebugStepID.entire, status: result.status, summary: result.summary, guidance: result.guidance) }
                return result
            }
            let snapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: data)
            let newLine = "车况摘要：" + CarSnapshotMapper.summaryLine(snapshot)
            snapshotLine = newLine
            upsertSuccessSection(id: sectionID, title: title, text: Self.prettyJSON(data), collectedAt: now)
            let chargeText = DebugChargeSummary.text(fromEntireCarInfo: data, snapshot: snapshot)
            let chargeSectionText = DebugChargeSummary.sectionText(fromEntireCarInfo: data, snapshot: snapshot)
            if !chargeText.isEmpty {
                upsertSuccessSection(id: "cloud-charge", title: "云端 · 充电状态", text: chargeText, collectedAt: now, persist: false)
            } else {
                upsertSection(CollectedSection(id: "cloud-charge", title: "云端 · 充电状态", text: chargeSectionText))
            }
            let missing = DebugSnapshotQuality.missingFields(snapshot)
            let staleInfo = DebugSnapshotQuality.staleness(lastSyncAt: snapshot.vehicle.lastSyncAt, now: now)
            var issues: [String] = []
            if !missing.isEmpty {
                issues.append("缺失：\(missing.joined(separator: "、"))")
            }
            if staleInfo.isStale {
                let minutes = Int(((staleInfo.ageSeconds ?? 0) / 60).rounded())
                let lastText = snapshot.vehicle.lastSyncAt.map { Self.timestamp($0) } ?? "未记录"
                issues.append("车辆上报时间过期（距本次请求约 \(minutes) 分钟，最后上报 \(lastText)）")
            }
            if issues.isEmpty {
                let result: DebugStepResult = (.success, "整车信息已采集。\(newLine)", nil)
                if updateStepRecord { updateStep(DebugStepID.entire, status: result.status, summary: result.summary, guidance: result.guidance) }
                return result
            }
            var hints: [String] = []
            if !missing.isEmpty {
                hints.append("缺失字段可能是车辆离线/休眠或字段名与预期不同，可联网补采或唤醒车辆后重试")
            }
            if staleInfo.isStale {
                hints.append("车辆上报时间过期，可联网补采或唤醒车辆后重试")
            }
            let summary = "整车信息已采集，但有提示：\(issues.joined(separator: "；"))。原始 JSON 已保留。\(newLine)"
            let guidance = hints.joined(separator: "；") + "；旧的成功车况已保留，不会被这次提示覆盖。"
            let result: DebugStepResult = (.warning, summary, guidance)
            if updateStepRecord { updateStep(DebugStepID.entire, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        } catch {
            guard !isStale(ctx) else { return Self.discardedResult() }
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            recordFailure(sectionID: sectionID, title: title, message: "整车信息采集失败：\(message)")
            let result: DebugStepResult = (.failed,
                                           failureSummary("整车信息采集失败：\(message)", sectionID: sectionID),
                                           cloudFailureGuidance(error) + " 若车辆休眠，请上车通电后重试；旧的成功车况保持显示。")
            if updateStepRecord { updateStep(DebugStepID.entire, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
    }

    private func collectDriver(updateStepRecord: Bool) async -> DebugStepResult {
        let title = "云端 · 驾驶状态 getCarStatus"
        let sectionID = "cloud-driver"
        guard let session = requireCloudSession(stepName: "驾驶状态") else {
            let result = cloudSessionFailure(stepName: "驾驶状态", sectionID: sectionID)
            if updateStepRecord { updateStep(DebugStepID.driver, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let ctx = captureContext()
        do {
            let data = try await session.client.carStatus(vin: session.vin)
            guard !isStale(ctx) else { return Self.discardedResult() }
            guard DebugSnapshotQuality.hasMeaningfulContent(jsonObject: jsonObject(data)) else {
                recordFailure(sectionID: sectionID, title: title, message: "返回空对象或无有效字段")
                let result: DebugStepResult = (.warning,
                                               failureSummary("驾驶状态未取得有效数据", sectionID: sectionID),
                                               "云端返回空对象或无有效字段，旧的成功数据保持显示；可稍后重试。")
                if updateStepRecord { updateStep(DebugStepID.driver, status: result.status, summary: result.summary, guidance: result.guidance) }
                return result
            }
            let now = Date()
            upsertSuccessSection(id: sectionID, title: title, text: Self.prettyJSON(data), collectedAt: now)
            let topLevelCount = data.objectValue?.count ?? data.arrayValue?.count ?? 0
            let result: DebugStepResult = (.success, "驾驶状态已采集（顶层字段 \(topLevelCount) 个，原始 JSON 已保留）。", nil)
            if updateStepRecord { updateStep(DebugStepID.driver, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        } catch {
            guard !isStale(ctx) else { return Self.discardedResult() }
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            recordFailure(sectionID: sectionID, title: title, message: "驾驶状态采集失败：\(message)")
            let result: DebugStepResult = (.failed,
                                           failureSummary("驾驶状态采集失败：\(message)", sectionID: sectionID),
                                           cloudFailureGuidance(error) + " 旧的成功驾驶状态数据保持显示。")
            if updateStepRecord { updateStep(DebugStepID.driver, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
    }

    private func collectSceneList(updateStepRecord: Bool) async -> DebugStepResult {
        let title = "云端 · 场景列表 cti/api/travel/scene/list/v2"
        let sectionID = "cloud-scenes"
        guard let session = requireCloudSession(stepName: "场景列表") else {
            let result = cloudSessionFailure(stepName: "场景列表", sectionID: sectionID)
            if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let ctx = captureContext()
        do {
            let data = try await session.client.sceneList(vin: session.vin)
            guard !isStale(ctx) else { return Self.discardedResult() }
            let meaningful = DebugSnapshotQuality.hasMeaningfulContent(jsonObject: jsonObject(data))
            let scenes = TravelSceneMapper.list(from: data)
            if !meaningful || scenes.isEmpty {
                recordFailure(sectionID: sectionID, title: title, message: "返回空对象或未解析出场景")
                let result: DebugStepResult = (.warning,
                                               failureSummary("场景列表未取得有效数据", sectionID: sectionID),
                                               "可能账号未开通场景、返回结构不同或暂无场景；旧的成功场景列表保持显示，可继续后续步骤。如确认有场景请把数据包发回核对。")
                if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.status, summary: result.summary, guidance: result.guidance) }
                return result
            }
            let now = Date()
            upsertSuccessSection(id: sectionID, title: title, text: Self.prettyJSON(data), collectedAt: now)
            let names = scenes.prefix(5).map(\.name).joined(separator: "、")
            let result: DebugStepResult = (.success, "已获取 \(scenes.count) 个场景：\(names)", nil)
            if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        } catch {
            guard !isStale(ctx) else { return Self.discardedResult() }
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            recordFailure(sectionID: sectionID, title: title, message: "场景列表采集失败：\(message)")
            let result: DebugStepResult = (.failed,
                                           failureSummary("场景列表采集失败：\(message)", sectionID: sectionID),
                                           cloudFailureGuidance(error) + " 旧的成功场景列表保持显示。")
            if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
    }

    /// 仅更新 sceneDetails 步骤的进度摘要，不追加 attempt、不改状态。
    private func setSceneDetailsProgress(current: Int, total: Int) {
        guard let index = steps.firstIndex(where: { $0.id == DebugStepID.sceneDetails }) else { return }
        let text = "正在采集场景详情 \(current)/\(total)…"
        if steps[index].summary != text {
            steps[index].summary = text
        }
    }

    private func collectSceneDetails(updateStepRecord: Bool) async -> DebugStepResult {
        guard let session = requireCloudSession(stepName: "场景详情") else {
            let result = cloudSessionFailure(stepName: "场景详情", sectionID: "cloud-scene-")
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let sceneSource = sections.first(where: { $0.id == "cloud-scenes" })?.text ?? ""
        let sceneData = CarJSON.parse(sceneSource) ?? .null
        let scenes = TravelSceneMapper.list(from: sceneData)
        guard !scenes.isEmpty else {
            let result: DebugStepResult = (.warning,
                                           "没有可用的场景列表，暂时无法拉取详情。",
                                           "请先完成第 5 步并确认账号下有场景；如果第 5 步原始 JSON 里其实有场景，请把数据包发回核对。")
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let ctx = captureContext()
        let total = scenes.count
        var successCount = 0
        var failed: [String] = []
        var warningNotes: [String] = []
        for (offset, scene) in scenes.enumerated() {
            guard !isStale(ctx) else { return Self.discardedResult() }
            let title = "云端 · 场景详情 \(scene.name)（sceneId=\(scene.sceneId)）"
            let sectionID = "cloud-scene-\(scene.sceneId)"
            setSceneDetailsProgress(current: offset + 1, total: total)
            do {
                let detailData = try await session.client.sceneDetail(sceneId: scene.sceneId)
                guard !isStale(ctx) else { return Self.discardedResult() }
                guard DebugSnapshotQuality.hasMeaningfulContent(jsonObject: jsonObject(detailData)) else {
                    recordFailure(sectionID: sectionID, title: title, message: "返回空对象或无有效字段")
                    failed.append("\(scene.name)（返回空对象或无有效字段；\(lastSuccessLabel(for: sectionID))）")
                    continue
                }
                let now = Date()
                upsertSuccessSection(id: sectionID, title: title, text: Self.prettyJSON(detailData), collectedAt: now, isPlaceholder: false)
                if let detail = TravelSceneMapper.detail(from: detailData, merging: scene) {
                    successCount += 1
                    if !detail.detailLoaded || (detail.functions.isEmpty && detail.periods.isEmpty) {
                        warningNotes.append("\(scene.name)：详情已拉取但 functionArray/periodList 为空")
                    }
                } else {
                    successCount += 1
                    warningNotes.append("\(scene.name)：原始 JSON 已保留，但详情字段解析不完整")
                }
            } catch {
                guard !isStale(ctx) else { return Self.discardedResult() }
                let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
                recordFailure(sectionID: sectionID, title: title, message: "场景详情采集失败：\(message)")
                failed.append("\(scene.name)（\(message)；\(lastSuccessLabel(for: sectionID))）")
            }
        }
        if failed.isEmpty && warningNotes.isEmpty {
            let result: DebugStepResult = (.success, "已采集 \(successCount)/\(total) 个场景详情。", nil)
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        if failed.isEmpty {
            let result: DebugStepResult = (.warning,
                                           "已采集 \(successCount)/\(total) 个场景详情，但有提示：\(warningNotes.joined(separator: "；"))",
                                           "原始 JSON 已保留。若字段缺失，请把数据包发回核对。")
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.status, summary: result.summary, guidance: result.guidance) }
            return result
        }
        let status: DebugStepStatus = successCount > 0 ? .warning : .failed
        let keptNote = successCount > 0 ? "已成功的 \(successCount) 个详情已保留" : "尚无成功的详情记录"
        let guidance = "可重试本步；\(keptNote)，旧的成功详情不会被覆盖（\(lastSuccessLabel(for: "cloud-scene-"))）。若失败持续，检查登录/网络或接口变更。"
        let result: DebugStepResult = (status,
                                       "场景详情完成 \(successCount)/\(total)，失败 \(failed.count) 个：\(failed.joined(separator: "；"))",
                                       guidance)
        if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.status, summary: result.summary, guidance: result.guidance) }
        return result
    }

    // MARK: - 本机日志/云端辅助

    /// 采集本机日志文本（不写状态）。rawdiag 读不到时区分「缺失」与「读取失败」。
    private func collectLocalSectionsDetailed(reference: Date) -> (sections: [CollectedSection], rawStatus: DebugLocalRawStatus, latestEventAt: Date?, evidence: DebugLocalEvidence) {
        let stageText: String
        switch model.stage {
        case .ready: stageText = "已登录"
        case .codeSent: stageText = "已发验证码"
        case .awaitingExchange: stageText = "等待凭证交换"
        case .idle: stageText = "未登录"
        }
        let env = [
            model.diagnosticHeaderText,
            "采集时间：\(Self.timestamp(reference))",
            "登录：\(stageText)；\(cloudLine)",
            "无感常驻：\(model.passiveEnabled ? "开" : "关") · \(model.passiveStatus) · 健康：\(model.passiveHealthLabel)",
            "连接：linkUp=\(model.linkUp ? 1 : 0) authDone=\(model.authDone ? 1 : 0) connecting=\(model.connecting ? 1 : 0) 目标广播新鲜=\(model.targetFresh ? 1 : 0) 钥匙就绪=\(model.currentKeyReady ? 1 : 0)",
            "RKE：\(model.rkeStatus)"
        ].joined(separator: "\n")

        let sms = model.smsSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let loginText: String
        if !sms.isEmpty {
            loginText = model.smsSummary
        } else if model.stage == .ready {
            loginText = "\(model.diagnosticHeaderText)\n会话状态：已登录（本机保存的会话已恢复；当前进程尚无登录流程事件，未记录本次登录步骤）"
        } else {
            loginText = "暂无登录诊断"
        }

        var out: [CollectedSection] = [
            CollectedSection(id: "env", title: "环境与状态", text: env),
            CollectedSection(id: "health", title: "无感常驻健康摘要", text: model.passiveHealthSummary),
            CollectedSection(id: "parking", title: "停车周期与只读影子", text: Self.nonEmpty(model.parkingCyclesText, "暂无停车周期记录")),
            CollectedSection(id: "background", title: "后台运行报告",
                             text: model.backgroundRuntimeReportText + "\n\n---- 后台事件明细 ----\n" + Self.nonEmpty(model.backgroundRuntimeEventsText, "暂无后台事件")),
            CollectedSection(id: "field", title: "现场摘要与系统日志",
                             text: "---- 现场摘要 ----\n" + Self.nonEmpty(model.fieldSummaryText, "暂无现场摘要") + "\n\n---- 系统日志（脱敏）----\n" + Self.nonEmpty(model.fullLog, "暂无系统日志")),
            CollectedSection(id: "login", title: "登录诊断", text: loginText)
        ]

        let rawURL = model.rawDiagFileURLForExport
        let missingRawText = "暂无原始诊断文件（先在无感里运行一轮后回来采集）"
        let rawOutcome: (rawStatus: DebugLocalRawStatus, rawText: String) = {
            if !FileManager.default.fileExists(atPath: rawURL.path) {
                return (DebugLocalRawStatus.missing, missingRawText)
            }
            do {
                let raw = try String(contentsOf: rawURL, encoding: .utf8)
                if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return (DebugLocalRawStatus.missing, missingRawText)
                }
                return (DebugLocalRawStatus.ok, raw)
            } catch {
                return (DebugLocalRawStatus.readFailed(error.localizedDescription), "原始诊断文件读取失败：\(error.localizedDescription)")
            }
        }()
        let rawStatus = rawOutcome.rawStatus
        out.append(CollectedSection(id: "rawdiag", title: "原始诊断 RisingKeyRawDiag.log", text: rawOutcome.rawText))

        let evidence = DebugLocalEvidence(
            eventCount: model.backgroundRuntimeEventCount,
            lastEventAt: model.backgroundRuntimeLastEventAt,
            retryPlanCount: model.backgroundRuntimeRetryPlanCount,
            parkingCycleCount: model.parkingCycleCount,
            eventTimes: model.backgroundRuntimeEventTimes
        )
        return (out, rawStatus, evidence.lastEventAt, evidence)
    }

    private func localLogsStepOutcome(_ result: (sections: [CollectedSection], rawStatus: DebugLocalRawStatus, latestEventAt: Date?, evidence: DebugLocalEvidence), reference: Date, markers: [DebugEventMarker]) -> DebugStepResult {
        let count = result.sections.count
        let coverage = DebugExportBuilder.eventCoverage(evidence: result.evidence, markers: markers, collectedAt: reference)
        let coverageText = coverage.verified ? "事件覆盖已核实：\(coverage.detail)" : "事件覆盖未核实：\(coverage.detail)"
        let coverageGuidance: String? = coverage.verified ? nil : "可事后手动标记接近/到门/离车/折返/实际结果，或离车后稍候重新执行第 7 步以覆盖最新后台事件；未核实时仍可导出部分包。"
        switch result.rawStatus {
        case .ok:
            if coverage.verified {
                return (.success, "本机日志已刷新（\(count) 段），原始诊断文件正常；\(coverageText)", nil)
            }
            return (.warning, "本机日志已刷新（\(count) 段），原始诊断文件正常；\(coverageText)。未核实不影响导出部分包。", coverageGuidance)
        case .missing:
            let summary = "本机日志已刷新（\(count) 段）。未发现原始诊断文件，已保留可用摘要；\(coverageText)。"
            let baseGuidance = "先运行一轮无感后再执行第 7 步，可补齐原始诊断文件；缺失时仍可导出部分包。"
            return (.warning, summary, coverageGuidance.map { baseGuidance + " " + $0 } ?? baseGuidance)
        case .readFailed(let message):
            let summary = "本机日志已刷新（\(count) 段）。原始诊断文件读取失败：\(message)；已保留可用摘要；\(coverageText)。"
            let baseGuidance = "可稍后重试第 7 步重新读取原始诊断文件；导出会标记该缺项，不影响导出其余本机摘要。"
            return (.warning, summary, coverageGuidance.map { baseGuidance + " " + $0 } ?? baseGuidance)
        }
    }

    private func probeSection() -> CollectedSection {
        let records = probeRunner.records
        let text: String
        if records.isEmpty {
            text = "暂无探测记录。需要确认云端车控字段时，点「车控联调」逐条试发；探测前先勾选安全确认。"
        } else {
            text = records.map { record in
                var lines = ["[\(Self.timestamp(record.at))] \(record.title) · \(record.commandType) · 判定：\(record.verdict.label)",
                             "application: \(record.applicationText)"]
                if let http = record.httpStatus { lines.append("HTTP \(http)") }
                if let code = record.businessCode { lines.append("业务码：\(code)") }
                if let message = record.businessMessage, !message.isEmpty { lines.append("消息：\(message)") }
                if let summary = record.resultSummary, !summary.isEmpty { lines.append("回执：\(summary)") }
                if let before = record.stateBefore { lines.append("发送前：\(before)") }
                if let after = record.stateAfter { lines.append("发送后：\(after)") }
                if let submit = record.submitResponse, !submit.isEmpty { lines.append("受理响应：\(submit)") }
                if let polls = record.pollSnapshots, !polls.isEmpty { lines.append("轮询记录：\n" + polls.joined(separator: "\n---\n")) }
                if !record.note.isEmpty { lines.append("备注：\(record.note)") }
                return lines.joined(separator: "\n")
            }.joined(separator: "\n\n")
        }
        return CollectedSection(id: "probe", title: "车控联调探测记录（\(records.count) 条）", text: text)
    }

    func syncExtraProbeSection() {
        let records = extraProbeRunner.records
        if records.isEmpty {
            if sections.contains(where: { $0.id == "extra-probe" }) {
                sections.removeAll { $0.id == "extra-probe" }
                stateRevision += 1
            }
            return
        }
        upsertSection(CollectedSection(id: "extra-probe",
                                       title: "充电与唤醒联调探测记录（\(records.count) 条）",
                                       text: extraProbeSection()))
    }

    private func extraProbeSection() -> String {
        extraProbeRunner.records.map { record in
            var lines = ["[\(Self.timestamp(record.at))] \(record.title)",
                         "请求：\(record.requestSummary)",
                         "HTTP \(record.httpStatus.map(String.init) ?? "-") · 业务码 \(record.businessCode.map(String.init) ?? "-") · \(record.businessMessage ?? "")",
                         "回执/结果：\(record.resultSummary ?? "无")"]
            if !record.note.isEmpty {
                lines.append("备注：\(record.note)")
            }
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n")
    }

    func syncProbeStepSummary(opened: Bool = false) {
        let records = probeRunner.records
        let confirmedCount = ProbeCatalog.plans.filter { probeRunner.confirmedProfile(for: $0.command.contractType) != nil }.count
        let summary: String
        let status: DebugStepStatus
        if records.isEmpty {
            status = opened ? .warning : (step(DebugStepID.probe)?.status == .skipped ? .skipped : .pending)
            summary = opened
                ? "可选步骤：已打开车控联调，尚未产生探测记录。"
                : "可选步骤：尚未进行车控联调。已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
        } else {
            let pending = records.filter { $0.verdict == .pending }.count
            let failed = records.filter { $0.verdict == .failed }.count
            let confirmed = records.filter { $0.verdict == .confirmed }.count
            if pending == 0 && !records.isEmpty && confirmed == 0 && failed == records.count {
                status = .warning
                summary = "可选步骤：已记录 \(records.count) 条，全部明确失败，待判定 0 条，已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
            } else {
                status = pending == 0 ? .success : .warning
                summary = "可选步骤：已记录 \(records.count) 条，待判定 \(pending) 条，已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
            }
        }
        if step(DebugStepID.probe)?.status != .skipped || opened {
            // 探测步骤的同步不追加 attempts（真实每次探测记录由 ProbeRunner.records 保存，避免页面刷新刷屏历史）。
            if let index = steps.firstIndex(where: { $0.id == DebugStepID.probe }) {
                let guidance = "只在车辆停稳、周围安全、实体钥匙在手时操作。按顺序先做低风险动作；每条发送后回车旁核实，再点“确认有效/无变化/失败/不确定”。"
                if steps[index].status != status || steps[index].summary != summary || steps[index].guidance != guidance {
                    steps[index].status = status
                    steps[index].summary = summary
                    steps[index].guidance = guidance
                    steps[index].updatedAt = Date()
                    stateRevision += 1
                }
            }
        }
        // 探测段直接 upsertSection（不写快照历史，避免刷新历史）；无记录时不保留占位 probe 段。
        if records.isEmpty {
            if sections.contains(where: { $0.id == "probe" }) {
                sections.removeAll { $0.id == "probe" }
                stateRevision += 1
            }
        } else {
            upsertSection(probeSection())
        }
    }

    // MARK: - 导出准备（D01/D04）

    @discardableResult
    func prepareExport() -> DebugPreparedExport {
        let fingerprintBefore = currentLocalLogFingerprint()
        // 1. 同一快照（轮次/向导修订/本机日志指纹都未变）时复制/分享共用同一份不可变结果；
        //    若后台新增了事件/日志或原始文件变化，指纹不同会重新采集本机段生成新包。
        if let existing = preparedExport,
           DebugExportCachePolicy.canReuse(prepared: existing, roundID: roundID, revision: stateRevision, localFingerprint: fingerprintBefore) {
            return existing
        }
        // 2. 先固化本次导出的截止时间；只有空闲（无云端步骤执行/批量采集）时才把它记为本轮结束时间。
        // 运行中导出仍标明尚未完成，待采集真正结束后由完成路径写入最终 roundEndedAt，下次导出再刷新。
        let endedAt = Date()
        if runningStepID == nil && !isCollecting {
            roundEndedAt = endedAt
        }

        // 3. 同步刷新第 7 步本机日志（不写盘，最后统一 persist）。
        let local = collectLocalSectionsDetailed(reference: endedAt)
        localEvidence = local.evidence
        latestLocalEventAt = local.latestEventAt
        for section in local.sections {
            let placeholder = DebugExportBuilder.isPlaceholder(sectionID: section.id, text: section.text, evidence: local.evidence)
            upsertSuccessSection(id: section.id, title: section.title, text: section.text, collectedAt: endedAt, isPlaceholder: placeholder, persist: false)
        }
        let localOutcome = localLogsStepOutcome(local, reference: endedAt, markers: markers)
        updateStep(DebugStepID.localLogs, status: localOutcome.status, summary: localOutcome.summary, guidance: localOutcome.guidance)
        let localFingerprint = currentLocalLogFingerprint()

        // 4. 先做一份 provisional，得到缺项清单与完整性。
        let provisionalInput = DebugExportInput(
            round: currentRoundSnapshot(),
            archivedRounds: archivedRounds,
            preparedAt: Date(),
            endedAt: endedAt,
            runningStepID: runningStepID,
            hasUsableSceneList: hasUsableSceneList,
            localRawStatus: localRawStatus,
            latestEventAt: latestLocalEventAt,
            storageWarning: storageWarning,
            liveProbeSection: probeRunner.records.isEmpty ? nil : probeSection(),
            probeCount: probeRunner.records.count,
            revision: stateRevision,
            localEvidence: localEvidence,
            localFingerprint: localFingerprint
        )
        let provisional = DebugExportBuilder.makePrepared(provisionalInput)

        // 5. 用 provisional 的 complete/missing 更新导出步骤（append attempt）。
        let exportGuidance: String? = provisional.complete ? nil : (provisional.missingNotes.first ?? "存在缺项；补齐后可重新准备导出。")
        updateStep(DebugStepID.export,
                   status: provisional.complete ? .success : .warning,
                   summary: provisional.complete
                       ? "数据包已准备且完整；可复制或分享。"
                       : "已准备部分数据包（缺项 \(provisional.missingNotes.count) 项，不显示为完整）；可复制或分享。",
                   guidance: exportGuidance)

        // 6. 选定唯一的不可变文件 URL 并写入；写失败时在 prepared 里体现 fileError，不静默。
        let preparedAt = Date()
        let exportDir = persistenceURL.deletingLastPathComponent().appendingPathComponent("RisingKeyExports", isDirectory: true)
        let fileName = "RisingKey-采集包-\(Self.compactTimestamp(preparedAt))-\(roundID.prefix(8))-\(UUID().uuidString.prefix(4)).txt"
        let url = exportDir.appendingPathComponent(fileName)
        let finalInput = DebugExportInput(
            round: currentRoundSnapshot(),
            archivedRounds: archivedRounds,
            preparedAt: preparedAt,
            endedAt: endedAt,
            runningStepID: runningStepID,
            hasUsableSceneList: hasUsableSceneList,
            localRawStatus: localRawStatus,
            latestEventAt: latestLocalEventAt,
            storageWarning: storageWarning,
            liveProbeSection: probeRunner.records.isEmpty ? nil : probeSection(),
            probeCount: probeRunner.records.count,
            revision: stateRevision,
            fileURL: url,
            fileSaved: true,
            localEvidence: localEvidence,
            localFingerprint: localFingerprint
        )
        let finalPrepared = DebugExportBuilder.makePrepared(finalInput)
        let prepared: DebugPreparedExport
        do {
            try FileManager.default.createDirectory(at: exportDir, withIntermediateDirectories: true)
            try Data(finalPrepared.text.utf8).write(to: url, options: .atomic)
            prepared = finalPrepared
        } catch {
            var failedInput = finalInput
            failedInput.fileURL = nil
            failedInput.fileSaved = false
            failedInput.fileError = error.localizedDescription
            prepared = DebugExportBuilder.makePrepared(failedInput)
        }

        // 7. 固化结果并落盘；persist 不改变 stateRevision，保证后续复制/分享复用。
        preparedExport = prepared
        localLogsChangedAfterPrepared = false
        persistJournal()
        return prepared
    }

    func resetPreparedExport() {
        preparedExport = nil
        localLogsChangedAfterPrepared = false
    }

    /// 兼容旧名：不修改状态、不在 SwiftUI body 触发采集。
    func bundleText() -> String {
        if let prepared = preparedExport { return prepared.text }
        let input = DebugExportInput(
            round: currentRoundSnapshot(),
            archivedRounds: archivedRounds,
            preparedAt: Date(),
            endedAt: roundEndedAt ?? Date(),
            runningStepID: runningStepID,
            hasUsableSceneList: hasUsableSceneList,
            localRawStatus: localRawStatus,
            latestEventAt: latestLocalEventAt,
            storageWarning: storageWarning,
            liveProbeSection: probeRunner.records.isEmpty ? nil : probeSection(),
            probeCount: probeRunner.records.count,
            revision: stateRevision,
            localEvidence: localEvidence,
            localFingerprint: currentLocalLogFingerprint()
        )
        return DebugExportBuilder.makePrepared(input).text
    }

    // MARK: - 状态/持久化

    private func markStepRunning(_ id: String) {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return }
        steps[index].status = .running
        steps[index].summary = "正在执行…"
        steps[index].guidance = nil
        stateRevision += 1
    }

    private func updateStep(_ id: String, status: DebugStepStatus, summary: String, guidance: String?) {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return }
        let now = Date()
        steps[index].status = status
        steps[index].summary = summary
        steps[index].guidance = guidance
        steps[index].updatedAt = now
        steps[index].attempts.append(DebugStepAttempt(at: now, status: status, summary: summary, guidance: guidance))
        stateRevision += 1
    }

    /// 旧方法：只更新 sections，不写快照历史（probe 等非成功数据段用途）。
    private func upsertSection(_ section: CollectedSection) {
        if let index = sections.firstIndex(where: { $0.id == section.id }) {
            if sections[index] != section {
                sections[index] = section
                stateRevision += 1
            }
        } else {
            sections.append(section)
            stateRevision += 1
        }
    }

    /// 成功数据只写这里：更新 sections 并把快照追加到历史（每段保留最近 N 次）。
    private func upsertSuccessSection(id: String, title: String, text: String, collectedAt: Date, isPlaceholder: Bool = false, persist: Bool = true) {
        let safeText = DebugPrivacyScrub.scrubText(sectionID: id, text: text)
        let section = CollectedSection(id: id, title: title, text: safeText)
        if let index = sections.firstIndex(where: { $0.id == id }) {
            sections[index] = section
        } else {
            sections.append(section)
        }
        let snapshot = DebugSectionSnapshot(
            sectionID: id,
            title: title,
            text: safeText,
            collectedAt: collectedAt,
            roundID: roundID,
            isPlaceholder: isPlaceholder
        )
        snapshots = DebugHistoryPolicy.appendSnapshot(snapshot, to: snapshots)
        stateRevision += 1
        if persist { persistJournal() }
    }

    /// 失败只记错误：绝不覆盖 sections 里的成功文本，也不改 snapshotLine。
    private func recordFailure(sectionID: String, title: String, message: String, persist: Bool = true) {
        let error = DebugSectionError(sectionID: sectionID, title: title, message: message, at: Date(), roundID: roundID)
        latestErrors = DebugHistoryPolicy.appendError(error, to: latestErrors)
        stateRevision += 1
        if persist { persistJournal() }
    }

    private func persistJournal() {
        let current = currentRoundSnapshot()
        let rounds = DebugWizardPolicy.archiveRound(current, into: archivedRounds)
        let state = DebugPersistedState(
            version: DebugPersistedState.currentVersion,
            rounds: rounds,
            activeRoundIDByVehicle: [vehicleKey: roundID]
        )
        do {
            let data = try JSONEncoder().encode(state)
            let url = persistenceURL
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            if storageWarning != nil { storageWarning = nil }
        } catch {
            storageWarning = "本地保存失败：\(error.localizedDescription)；请立即准备导出并另存文件，避免记录丢失。"
        }
        refreshLocalLogChangeState()
    }

    private var legacyPersistenceURL: URL {
        persistenceURL.deletingLastPathComponent().appendingPathComponent("RisingKeyDebugSession.json")
    }

    private func loadState() {
        // 1) 新格式状态文件。
        if let data = try? Data(contentsOf: persistenceURL),
           let state = try? JSONDecoder().decode(DebugPersistedState.self, from: data) {
            archivedRounds = state.rounds.map(DebugPrivacyScrub.scrubRound)
            let key = currentVehicleKey
            if let activeID = state.activeRoundIDByVehicle[key],
               let index = archivedRounds.firstIndex(where: { $0.id == activeID }) {
                let round = archivedRounds.remove(at: index)
                applyRound(round)
            } else {
                startFreshRoundState()
            }
            refreshResumableRound()
            updateVehicleContextLabel()
            return
        }
        // 2) 兼容旧 RisingKeyDebugSession.json：只读迁移到 legacy 轮次，保留在归档中；旧文件永不删除。
        if let legacyData = try? Data(contentsOf: legacyPersistenceURL),
           let legacy = try? JSONDecoder().decode(DebugLegacyJournal.self, from: legacyData) {
            let migrated = DebugWizardPolicy.migrateLegacy(legacy, stepsIfEmpty: Self.makeDefaultSteps())
            archivedRounds = DebugWizardPolicy.archiveRound(DebugPrivacyScrub.scrubRound(migrated), into: archivedRounds)
        }
        // 3) 当前车辆新建 fresh round。
        startFreshRoundState()
        refreshResumableRound()
        updateVehicleContextLabel()
    }

    private static func defaultPersistenceURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return docs.appendingPathComponent("RisingKeyDebugState.json")
    }

    // MARK: - 工具

    private func flash(_ text: String) {
        notice = text
        noticeTask?.cancel()
        noticeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if !Task.isCancelled { self?.notice = nil }
        }
    }

    private static func nonEmpty(_ text: String, _ fallback: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : text
    }

    private static func compactTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: date)
    }

    static func timestamp(_ date: Date) -> String {
        DebugTimeFormat.timestamp(date)
    }

    static func prettyJSON(_ value: CarJSON) -> String {
        guard let compact = value.encodedString(), let data = compact.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: pretty, encoding: .utf8) else {
            return value.encodedString() ?? "null"
        }
        return text
    }
}
