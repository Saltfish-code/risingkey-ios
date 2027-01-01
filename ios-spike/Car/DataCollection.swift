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
        return RestoredCloud(client: CarCloudClient(api: api), vin: useVin,
                             clientId: api.session.deviceHex, saved: saved)
    }

    static func maskedVinTail(_ vin: String) -> String {
        vin.count == 17 ? "VIN 尾号 \(vin.suffix(4))" : "未选择车辆"
    }
}

/// 一次采集里的单个数据段。文本只在本机生成和展示，不上传。
struct CollectedSection: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    var text: String

    var charCount: Int { text.count }
}

enum DebugStepStatus: String, Codable, Equatable {
    case pending
    case running
    case success
    case warning
    case failed
    case skipped

    var label: String {
        switch self {
        case .pending: return "未开始"
        case .running: return "进行中"
        case .success: return "成功"
        case .warning: return "有提示"
        case .failed: return "失败"
        case .skipped: return "已跳过"
        }
    }
}

struct DebugStepAttempt: Identifiable, Equatable, Codable {
    let id: UUID
    let at: Date
    let status: DebugStepStatus
    let summary: String
    let guidance: String?

    init(id: UUID = UUID(), at: Date, status: DebugStepStatus, summary: String, guidance: String?) {
        self.id = id
        self.at = at
        self.status = status
        self.summary = summary
        self.guidance = guidance
    }
}

struct DebugStepRecord: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    let purpose: String
    let nextHint: String?
    var status: DebugStepStatus
    var summary: String
    var guidance: String?
    var attempts: [DebugStepAttempt]
    var updatedAt: Date?
}

private struct DebugJournalSnapshot: Codable {
    var steps: [DebugStepRecord]
    var sections: [CollectedSection]
    var snapshotLine: String
    var lastCollectedAt: Date?
}

enum DebugStepID {
    static let session = "session"
    static let vehicles = "vehicles"
    static let entire = "entire"
    static let driver = "driver"
    static let sceneList = "sceneList"
    static let sceneDetails = "sceneDetails"
    static let localLogs = "localLogs"
    static let probe = "probe"
    static let export = "export"
    static let ordered: [String] = [session, vehicles, entire, driver, sceneList, sceneDetails, localLogs, probe, export]
}

/// 车上调试 / 数据采集中心：把无感解锁日志（来自 PresenceModel 的只读导出）
/// 和车控需要的云端只读数据（车辆列表、整车信息、驾驶状态、场景列表/详情）与探测记录汇到一个数据包。
/// 只做只读请求；不发送任何车控指令（探测记录只在用户主动使用「车控联调」时产生）。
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

    let probeRunner = ProbeRunner()
    private let model: PresenceModel
    private var cloud: CarCloudClient?
    private var cloudVin = ""
    private var cloudClientId = ""
    private var noticeTask: Task<Void, Never>?
    private let persistenceURL: URL

    init(model: PresenceModel? = nil, persistenceURL: URL? = nil) {
        self.model = model ?? PresenceModel.shared
        self.persistenceURL = persistenceURL ?? CarDebugCenter.defaultPersistenceURL()
        refreshSession()
        loadPersistedJournal()
        syncProbeStepSummary()
    }

    static func makeDefaultSteps() -> [DebugStepRecord] {
        [
            DebugStepRecord(id: DebugStepID.session, title: "检查登录会话与车辆", purpose: "确认本机已有可用的短信登录会话，并且已经选定一辆车（VIN）。这一步不访问网络。", nextHint: "会话正常后，进入第 2 步拉取车辆列表。", status: .pending, summary: "尚未检查。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.vehicles, title: "车辆列表 currentVehicle", purpose: "调用云端 currentVehicle，确认当前账号能看到车辆，并核对 VIN/车型/车牌脱敏信息。", nextHint: "车辆列表正常后，进入第 3 步采集整车信息。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.entire, title: "整车信息 getEntireCarInfo", purpose: "拉取整车状态原始 JSON，并生成车况字段摘要（SOC/续航/充电/门锁/车窗/空调/座椅/胎压/里程/电压/位置/在线/同步时间）。", nextHint: "整车信息可用后，进入第 4 步采集驾驶状态。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.driver, title: "驾驶状态 getCarStatus", purpose: "拉取 getCarStatus 原始 JSON，补充驾驶/运行状态字段。", nextHint: "驾驶状态完成后，进入第 5 步采集场景列表。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.sceneList, title: "场景列表 list/v2", purpose: "拉取出行场景列表，确认接口是否开通、返回结构和场景数量。", nextHint: "如果有场景，进入第 6 步逐个拉取场景详情。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.sceneDetails, title: "场景详情 detail/v2", purpose: "按场景列表逐个拉取 detail/v2，核对 functionArray/periodList 等字段。", nextHint: "详情完成后，进入第 7 步刷新本机无感日志。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.localLogs, title: "无感与本机日志", purpose: "收集本机环境、无感健康摘要、停车周期、后台报告、现场摘要/系统日志、登录诊断、原始诊断文件。不访问网络。", nextHint: "本机日志就绪后，如需要可进入第 8 步做车控联调。", status: .pending, summary: "尚未采集。", guidance: nil, attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.probe, title: "车控字段探测（需人在车旁）", purpose: "按安全顺序逐条试发车控候选字段，并人工判定是否真的生效。只在你主动操作时发送。", nextHint: "确认完需要的档位后，进入最后一步导出数据包。", status: .pending, summary: "可选步骤：需要确认云端车控字段时再做。", guidance: "只在车辆停稳、周围安全、实体钥匙在手时操作。先做低风险动作（寻车/空调/除雾/座椅），再做车窗/后备箱/锁车。", attempts: [], updatedAt: nil),
            DebugStepRecord(id: DebugStepID.export, title: "导出数据包", purpose: "把向导记录和所有数据段整理成一个文本包，复制或分享给自己/开发会话。", nextHint: nil, status: .pending, summary: "完成前面步骤后，可随时复制或分享。", guidance: nil, attempts: [], updatedAt: nil)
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
    }

    func currentSnapshotLine() -> String { snapshotLine }

    // MARK: - 向导

    var orderedSteps: [DebugStepRecord] { steps }

    func step(_ id: String) -> DebugStepRecord? { steps.first(where: { $0.id == id }) }

    var currentStepID: String? {
        steps.first(where: { $0.id != DebugStepID.export && ($0.status == .pending || $0.status == .running || $0.status == .failed) })?.id
    }

    var completedCount: Int {
        steps.filter { $0.id != DebugStepID.export && ($0.status == .success || $0.status == .warning || $0.status == .skipped) }.count
    }

    var totalActionableCount: Int { steps.filter { $0.id != DebugStepID.export }.count }

    func isStepUnlocked(_ id: String) -> Bool {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return false }
        if id == DebugStepID.probe || id == DebugStepID.export || id == DebugStepID.localLogs { return true }
        if index == 0 { return true }
        // allow current/past, and allow next if all previous required steps are done/warned/skipped
        let previous = steps[..<index]
        return previous.allSatisfy { step in
            step.id == DebugStepID.probe || step.id == DebugStepID.export || step.status == .success || step.status == .warning || step.status == .skipped
        }
    }

    func runStep(_ id: String) async {
        guard runningStepID == nil else { return }
        switch id {
        case DebugStepID.session:
            runSessionStep()
        case DebugStepID.vehicles:
            await runVehiclesStep()
        case DebugStepID.entire:
            await runEntireStep()
        case DebugStepID.driver:
            await runDriverStep()
        case DebugStepID.sceneList:
            await runSceneListStep()
        case DebugStepID.sceneDetails:
            await runSceneDetailsStep()
        case DebugStepID.localLogs:
            runLocalLogsStep()
        case DebugStepID.probe:
            markProbeOpened()
        case DebugStepID.export:
            markExportReady()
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

    func markExportReady() {
        let ready = !sections.isEmpty || steps.contains(where: { !$0.attempts.isEmpty })
        updateStep(DebugStepID.export,
                   status: ready ? .success : .warning,
                   summary: ready ? "数据包已就绪，可复制或分享。" : "还没有采集数据，但你仍可复制当前记录。",
                   guidance: ready ? "点“复制全部”或“分享全部”，把整包发给开发/集成会话。数据只在本机生成，不上传。" : "建议先至少完成第 1 步和需要的云端步骤。")
        persistJournal()
    }

    func refreshSnapshotSummaryForProbe() async -> String? {
        refreshSession()
        guard let cloud, cloudVin.count == 17 else { return nil }
        do {
            let data = try await cloud.entireCarInfo(vin: cloudVin)
            let snapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: data)
            snapshotLine = "车况摘要：" + CarSnapshotMapper.summaryLine(snapshot)
            upsertSection(CollectedSection(id: "cloud-entire", title: "云端 · 整车信息 getEntireCarInfo", text: Self.prettyJSON(data)))
            persistJournal()
            return snapshotLine
        } catch {
            return snapshotLine == "车况摘要：尚未采集" ? nil : snapshotLine
        }
    }

    func clearDebugData() {
        sections = []
        steps = Self.makeDefaultSteps()
        lastCollectedAt = nil
        snapshotLine = "车况摘要：尚未采集"
        notice = "已清空本地采集记录（不影响已保存的探测记录和登录会话）。"
        try? FileManager.default.removeItem(at: persistenceURL)
        persistJournal()
    }
    // MARK: - 采集（兼容旧调用）

    func collectAll() async {
        guard !isCollecting else { return }
        isCollecting = true
        notice = nil
        refreshSession()
        _ = runSessionStepInternal(recordAsStep: false)
        _ = await collectVehicles(updateStepRecord: false)
        _ = await collectEntire(updateStepRecord: false)
        _ = await collectDriver(updateStepRecord: false)
        _ = await collectSceneList(updateStepRecord: false)
        _ = await collectSceneDetails(updateStepRecord: false)
        _ = collectLocalLogs(updateStepRecord: false)
        syncProbeStepSummary()
        markExportReady()
        lastCollectedAt = Date()
        isCollecting = false
        persistJournal()
        flash("采集完成：\(sections.count) 个数据段")
    }

    func collectLocalOnly() {
        notice = nil
        refreshSession()
        _ = runSessionStepInternal(recordAsStep: false)
        _ = collectLocalLogs(updateStepRecord: false)
        syncProbeStepSummary()
        markExportReady()
        lastCollectedAt = Date()
        persistJournal()
        flash("已刷新本机日志")
    }

    func collectCloudOnly() async {
        guard !isCollecting else { return }
        isCollecting = true
        notice = nil
        refreshSession()
        _ = runSessionStepInternal(recordAsStep: false)
        _ = await collectVehicles(updateStepRecord: false)
        _ = await collectEntire(updateStepRecord: false)
        _ = await collectDriver(updateStepRecord: false)
        _ = await collectSceneList(updateStepRecord: false)
        _ = await collectSceneDetails(updateStepRecord: false)
        syncProbeStepSummary()
        markExportReady()
        lastCollectedAt = Date()
        isCollecting = false
        persistJournal()
        flash("云端只读数据已刷新")
    }

    // MARK: - 单步执行

    private func runSessionStep() {
        runningStepID = DebugStepID.session
        runSessionStepInternal(recordAsStep: true)
        runningStepID = nil
        persistJournal()
    }

    @discardableResult
    private func runSessionStepInternal(recordAsStep: Bool) -> (status: DebugStepStatus, summary: String, guidance: String?) {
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

    private func runLocalLogsStep() {
        runningStepID = DebugStepID.localLogs
        let result = collectLocalLogs(updateStepRecord: true)
        _ = result
        runningStepID = nil
        lastCollectedAt = Date()
        markExportReady()
        persistJournal()
    }

    private func runCloudStep(id: String, operation: @escaping () async -> (status: DebugStepStatus, summary: String, guidance: String?)) async {
        guard runningStepID == nil else { return }
        runningStepID = id
        markStepRunning(id)
        let result = await operation()
        updateStep(id, status: result.status, summary: result.summary, guidance: result.guidance)
        runningStepID = nil
        lastCollectedAt = Date()
        markExportReady()
        persistJournal()
    }

    private func requireCloudSession(stepName: String) -> (client: CarCloudClient, vin: String)? {
        refreshSession()
        guard let cloud else {
            let message = "未读取到登录会话，无法执行“\(stepName)”。"
            upsertSection(CollectedSection(id: "cloud-missing", title: "云端只读采集", text: cloudLine))
            _ = message
            return nil
        }
        guard cloudVin.count == 17 else {
            upsertSection(CollectedSection(id: "cloud-missing", title: "云端只读采集", text: cloudLine))
            return nil
        }
        return (cloud, cloudVin)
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

    private func collectVehicles(updateStepRecord: Bool) async -> (status: DebugStepStatus, summary: String, guidance: String?) {
        guard let session = requireCloudSession(stepName: "车辆列表") else {
            let result: (DebugStepStatus, String, String?) = (.failed, "未登录或未选择车辆，无法采集车辆列表。", "请先完成第 1 步：登录并选择车辆后重试。")
            if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        do {
            let data = try await session.client.currentVehicles()
            upsertSection(CollectedSection(id: "cloud-vehicles", title: "云端 · 车辆列表 currentVehicle", text: Self.prettyJSON(data)))
            let vehicles = CarVehicleListMapper.vehicles(from: data)
            if vehicles.isEmpty {
                let result: (DebugStepStatus, String, String?) = (.warning, "请求成功，但没有解析出车辆（原始 JSON 已保留）。", "可能字段名不同或账号下暂无车辆。可继续后续步骤；请把数据包发回核对。")
                if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.0, summary: result.1, guidance: result.2) }
                return result
            }
            let names = vehicles.prefix(3).map { "\($0.modelName ?? "车辆")/\($0.plateMasked ?? "无车牌")/尾号\((($0.vin ?? "").suffix(4)))" }.joined(separator: "；")
            let result: (DebugStepStatus, String, String?) = (.success, "已获取 \(vehicles.count) 辆车：\(names)", nil)
            if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.0, summary: result.1, guidance: result.2) }
            return result
        } catch {
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            upsertSection(CollectedSection(id: "cloud-vehicles", title: "云端 · 车辆列表 currentVehicle", text: "采集失败：\(message)"))
            let result: (DebugStepStatus, String, String?) = (.failed, "车辆列表采集失败：\(message)", cloudFailureGuidance(error) + " 若仍失败，请重新登录后重试。")
            if updateStepRecord { updateStep(DebugStepID.vehicles, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
    }

    private func collectEntire(updateStepRecord: Bool) async -> (status: DebugStepStatus, summary: String, guidance: String?) {
        guard let session = requireCloudSession(stepName: "整车信息") else {
            let result: (DebugStepStatus, String, String?) = (.failed, "未登录或未选择车辆，无法采集整车信息。", "请先完成第 1 步：登录并选择车辆后重试。")
            if updateStepRecord { updateStep(DebugStepID.entire, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        do {
            let data = try await session.client.entireCarInfo(vin: session.vin)
            upsertSection(CollectedSection(id: "cloud-entire", title: "云端 · 整车信息 getEntireCarInfo", text: Self.prettyJSON(data)))
            let snapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: data)
            snapshotLine = "车况摘要：" + CarSnapshotMapper.summaryLine(snapshot)
            let missing = Self.missingSnapshotFields(snapshot)
            if missing.isEmpty {
                let result: (DebugStepStatus, String, String?) = (.success, "整车信息已采集。\(snapshotLine)", nil)
                if updateStepRecord { updateStep(DebugStepID.entire, status: result.0, summary: result.1, guidance: result.2) }
                return result
            } else {
                let result: (DebugStepStatus, String, String?) = (.warning, "整车信息已采集，但部分关键字段缺失：\(missing.joined(separator: "、"))。原始 JSON 已保留。", "车辆可能离线/休眠，或字段名与预期不同。可先上车通电/唤醒车辆后重试；如果仍缺失，请把数据包发回核对字段。")
                if updateStepRecord { updateStep(DebugStepID.entire, status: result.0, summary: result.1, guidance: result.2) }
                return result
            }
        } catch {
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            upsertSection(CollectedSection(id: "cloud-entire", title: "云端 · 整车信息 getEntireCarInfo", text: "采集失败：\(message)"))
            let result: (DebugStepStatus, String, String?) = (.failed, "整车信息采集失败：\(message)", cloudFailureGuidance(error) + " 若车辆休眠，请上车通电后重试。")
            if updateStepRecord { updateStep(DebugStepID.entire, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
    }

    private func collectDriver(updateStepRecord: Bool) async -> (status: DebugStepStatus, summary: String, guidance: String?) {
        guard let session = requireCloudSession(stepName: "驾驶状态") else {
            let result: (DebugStepStatus, String, String?) = (.failed, "未登录或未选择车辆，无法采集驾驶状态。", "请先完成第 1 步：登录并选择车辆后重试。")
            if updateStepRecord { updateStep(DebugStepID.driver, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        do {
            let data = try await session.client.carStatus(vin: session.vin)
            upsertSection(CollectedSection(id: "cloud-driver", title: "云端 · 驾驶状态 getCarStatus", text: Self.prettyJSON(data)))
            let result: (DebugStepStatus, String, String?) = (.success, "驾驶状态已采集（原始 JSON 已保留）。", nil)
            if updateStepRecord { updateStep(DebugStepID.driver, status: result.0, summary: result.1, guidance: result.2) }
            return result
        } catch {
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            upsertSection(CollectedSection(id: "cloud-driver", title: "云端 · 驾驶状态 getCarStatus", text: "采集失败：\(message)"))
            let result: (DebugStepStatus, String, String?) = (.failed, "驾驶状态采集失败：\(message)", cloudFailureGuidance(error))
            if updateStepRecord { updateStep(DebugStepID.driver, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
    }

    private func collectSceneList(updateStepRecord: Bool) async -> (status: DebugStepStatus, summary: String, guidance: String?) {
        guard let session = requireCloudSession(stepName: "场景列表") else {
            let result: (DebugStepStatus, String, String?) = (.failed, "未登录或未选择车辆，无法采集场景列表。", "请先完成第 1 步：登录并选择车辆后重试。")
            if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        do {
            let data = try await session.client.sceneList(vin: session.vin)
            upsertSection(CollectedSection(id: "cloud-scenes", title: "云端 · 场景列表 cti/api/travel/scene/list/v2", text: Self.prettyJSON(data)))
            let scenes = TravelSceneMapper.list(from: data)
            if scenes.isEmpty {
                let result: (DebugStepStatus, String, String?) = (.warning, "请求成功，但没有解析出场景（原始 JSON 已保留）。", "可能账号未开通场景、返回结构不同或暂无场景。可继续下一步；如确认有场景请把数据包发回。")
                if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.0, summary: result.1, guidance: result.2) }
                return result
            }
            let names = scenes.prefix(5).map(\.name).joined(separator: "、")
            let result: (DebugStepStatus, String, String?) = (.success, "已获取 \(scenes.count) 个场景：\(names)", nil)
            if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.0, summary: result.1, guidance: result.2) }
            return result
        } catch {
            let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
            upsertSection(CollectedSection(id: "cloud-scenes", title: "云端 · 场景列表 cti/api/travel/scene/list/v2", text: "采集失败：\(message)"))
            let result: (DebugStepStatus, String, String?) = (.failed, "场景列表采集失败：\(message)", cloudFailureGuidance(error))
            if updateStepRecord { updateStep(DebugStepID.sceneList, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
    }
    private func collectSceneDetails(updateStepRecord: Bool) async -> (status: DebugStepStatus, summary: String, guidance: String?) {
        guard let session = requireCloudSession(stepName: "场景详情") else {
            let result: (DebugStepStatus, String, String?) = (.failed, "未登录或未选择车辆，无法采集场景详情。", "请先完成第 1 步：登录并选择车辆后重试。")
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        let sceneSource = sections.first(where: { $0.id == "cloud-scenes" })?.text ?? ""
        let sceneData = CarJSON.parse(sceneSource) ?? .null
        let scenes = TravelSceneMapper.list(from: sceneData)
        if scenes.isEmpty {
            let result: (DebugStepStatus, String, String?) = (.warning, "没有可用的场景列表，暂时无法拉取详情。", "请先完成第 5 步并确认账号下有场景；如果第 5 步原始 JSON 里其实有场景，请把数据包发回。")
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        var successCount = 0
        var failed: [String] = []
        var warningNotes: [String] = []
        for scene in scenes {
            let title = "云端 · 场景详情 \(scene.name)（sceneId=\(scene.sceneId)）"
            do {
                let detailData = try await session.client.sceneDetail(sceneId: scene.sceneId)
                upsertSection(CollectedSection(id: "cloud-scene-\(scene.sceneId)", title: title, text: Self.prettyJSON(detailData)))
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
                let message = (error as? CarCloudError)?.userMessage ?? "未知错误"
                upsertSection(CollectedSection(id: "cloud-scene-\(scene.sceneId)", title: title, text: "采集失败：\(message)"))
                failed.append("\(scene.name)（\(message)）")
            }
        }
        if failed.isEmpty && warningNotes.isEmpty {
            let result: (DebugStepStatus, String, String?) = (.success, "已采集 \(successCount)/\(scenes.count) 个场景详情。", nil)
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        if failed.isEmpty {
            let result: (DebugStepStatus, String, String?) = (.warning, "已采集 \(successCount)/\(scenes.count) 个场景详情，但有提示：\(warningNotes.joined(separator: "；"))", "原始 JSON 已保留。若字段缺失，请把数据包发回核对。")
            if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.0, summary: result.1, guidance: result.2) }
            return result
        }
        let status: DebugStepStatus = successCount > 0 ? .warning : .failed
        let result = (status, "场景详情完成 \(successCount)/\(scenes.count)，失败 \(failed.count) 个：\(failed.joined(separator: "；"))", "可重试本步；已成功的详情已保留。若失败持续，检查登录/网络或接口变更。")
        if updateStepRecord { updateStep(DebugStepID.sceneDetails, status: result.0, summary: result.1, guidance: result.2) }
        return result
    }

    private func collectLocalLogs(updateStepRecord: Bool) -> (status: DebugStepStatus, summary: String, guidance: String?) {
        let local = localSections()
        for section in local { upsertSection(section) }
        let raw = local.first(where: { $0.id == "rawdiag" })?.text ?? ""
        let hasRaw = !raw.contains("暂无原始诊断文件")
        let result: (DebugStepStatus, String, String?) = hasRaw
            ? (.success, "本机日志已刷新（\(local.count) 段）。", nil)
            : (.success, "本机日志已刷新（\(local.count) 段）。未发现原始诊断文件。", "如果你要排查无感问题，可先运行一轮无感后再回来刷新本机日志。")
        if updateStepRecord { updateStep(DebugStepID.localLogs, status: result.0, summary: result.1, guidance: result.2) }
        return result
    }

    // MARK: - 本机日志/云端辅助

    private func localSections() -> [CollectedSection] {
        let stageText: String
        switch model.stage {
        case .ready: stageText = "已登录"
        case .codeSent: stageText = "已发验证码"
        case .awaitingExchange: stageText = "等待凭证交换"
        case .idle: stageText = "未登录"
        }
        let env = [
            model.diagnosticHeaderText,
            "采集时间：\(Self.timestamp(Date()))",
            "登录：\(stageText)；\(cloudLine)",
            "无感常驻：\(model.passiveEnabled ? "开" : "关") · \(model.passiveStatus) · 健康：\(model.passiveHealthLabel)",
            "连接：linkUp=\(model.linkUp ? 1 : 0) authDone=\(model.authDone ? 1 : 0) connecting=\(model.connecting ? 1 : 0) 目标广播新鲜=\(model.targetFresh ? 1 : 0) 钥匙就绪=\(model.currentKeyReady ? 1 : 0)",
            "RKE：\(model.rkeStatus)"
        ].joined(separator: "\n")

        var out: [CollectedSection] = [
            CollectedSection(id: "env", title: "环境与状态", text: env),
            CollectedSection(id: "health", title: "无感常驻健康摘要", text: model.passiveHealthSummary),
            CollectedSection(id: "parking", title: "停车周期与只读影子", text: Self.nonEmpty(model.parkingCyclesText, "暂无停车周期记录")),
            CollectedSection(id: "background", title: "后台运行报告",
                             text: model.backgroundRuntimeReportText + "\n\n---- 后台事件明细 ----\n" + Self.nonEmpty(model.backgroundRuntimeEventsText, "暂无后台事件")),
            CollectedSection(id: "field", title: "现场摘要与系统日志",
                             text: "---- 现场摘要 ----\n" + Self.nonEmpty(model.fieldSummaryText, "暂无现场摘要") + "\n\n---- 系统日志（脱敏）----\n" + Self.nonEmpty(model.fullLog, "暂无系统日志")),
            CollectedSection(id: "login", title: "登录诊断", text: Self.nonEmpty(model.smsSummary, "暂无登录诊断"))
        ]
        let raw = (try? String(contentsOf: model.rawDiagFileURLForExport, encoding: .utf8)) ?? ""
        out.append(CollectedSection(id: "rawdiag", title: "原始诊断 RisingKeyRawDiag.log",
                                    text: Self.nonEmpty(raw, "暂无原始诊断文件（先在无感里运行一轮后回来采集）")))
        return out
    }

    private func cloudSections() async -> [CollectedSection] {
        _ = await collectVehicles(updateStepRecord: false)
        _ = await collectEntire(updateStepRecord: false)
        _ = await collectDriver(updateStepRecord: false)
        _ = await collectSceneList(updateStepRecord: false)
        _ = await collectSceneDetails(updateStepRecord: false)
        return sections.filter { $0.id.hasPrefix("cloud-") }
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

    private func probeSections() -> [CollectedSection] {
        [probeSection()]
    }

    func syncProbeStepSummary(opened: Bool = false) {
        let records = probeRunner.records
        let confirmedCount = ProbeCatalog.plans.filter { probeRunner.confirmedProfile(for: $0.command.contractType) != nil }.count
        let summary: String
        let status: DebugStepStatus
        if records.isEmpty {
            status = opened ? .warning : (step(DebugStepID.probe)?.status == .skipped ? .skipped : .pending)
            summary = opened ? "已打开车控联调，尚未产生探测记录。" : "尚未进行车控联调。已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
        } else {
            let pending = records.filter { $0.verdict == .pending }.count
            status = pending == 0 ? .success : .warning
            summary = "已记录 \(records.count) 条，待判定 \(pending) 条，已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
        }
        if step(DebugStepID.probe)?.status != .skipped || opened {
            // 探测步骤的同步不追加 attempts（真实每次探测记录由 ProbeRunner.records 保存，避免页面刷新刷屏历史）。
            if let index = steps.firstIndex(where: { $0.id == DebugStepID.probe }) {
                steps[index].status = status
                steps[index].summary = summary
                steps[index].guidance = "只在车辆停稳、周围安全、实体钥匙在手时操作。按顺序先做低风险动作；每条发送后回车旁核实，再点“确认有效/无变化/失败/不确定”。"
                steps[index].updatedAt = Date()
            }
        }
        upsertSection(probeSection())
    }

    // MARK: - 数据包

    func bundleText() -> String {
        // 注意：bundleText 可能在 SwiftUI body 里被求值（ShareLink item），这里不能修改 @Published 状态。
        var lines: [String] = [
            "RisingKey 数据采集包",
            "生成时间：\(Self.timestamp(Date()))",
            "设备：\(model.diagnosticHeaderText)",
            "会话：\(sessionLine)",
            "云端：\(cloudLine)",
            "车况：\(snapshotLine)",
            ""
        ]

        lines.append("==================== 采集向导记录 ====================")
        for (index, step) in steps.enumerated() {
            let stepSummary = step.id == DebugStepID.probe ? probeStepLiveSummary() : step.summary
            lines.append("[\(index + 1)] \(step.title) · 状态=\(step.status.label)")
            lines.append("说明：\(step.purpose)")
            lines.append("结果：\(stepSummary)")
            if let guidance = step.guidance, !guidance.isEmpty {
                lines.append("怎么办：\(guidance)")
            }
            if let updatedAt = step.updatedAt {
                lines.append("更新时间：\(Self.timestamp(updatedAt))")
            }
            if step.attempts.isEmpty {
                lines.append("尝试记录：无")
            } else {
                lines.append("尝试记录：")
                for attempt in step.attempts {
                    let guidanceText = attempt.guidance?.isEmpty == false ? "；怎么办：\(attempt.guidance ?? "")" : ""
                    lines.append("- \(Self.timestamp(attempt.at)) [\(attempt.status.label)] \(attempt.summary)\(guidanceText)")
                }
            }
            lines.append("")
        }

        // 探测记录始终按最新 ProbeRunner.records 输出；不改动 sections。
        let liveProbe = probeSection()
        let baseSections = sections.filter { $0.id != "probe" }
        if baseSections.isEmpty {
            lines.append("尚未采集到数据段。请按向导步骤执行采集。")
        } else {
            for section in baseSections {
                lines.append("==================== \(section.title) ====================")
                lines.append(section.text)
                lines.append("")
            }
        }
        lines.append("==================== \(liveProbe.title) ====================")
        lines.append(liveProbe.text)
        lines.append("")
        return lines.joined(separator: "\n")
    }

    private func probeStepLiveSummary() -> String {
        let records = probeRunner.records
        let confirmedCount = ProbeCatalog.plans.filter { probeRunner.confirmedProfile(for: $0.command.contractType) != nil }.count
        if records.isEmpty {
            return "尚未进行车控联调。已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
        }
        let pending = records.filter { $0.verdict == .pending }.count
        return "已记录 \(records.count) 条，待判定 \(pending) 条，已确认档位 \(confirmedCount)/\(ProbeCatalog.plans.count)。"
    }

    // MARK: - 状态/持久化

    private func markStepRunning(_ id: String) {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return }
        steps[index].status = .running
        steps[index].summary = "正在执行…"
        steps[index].guidance = nil
    }

    private func updateStep(_ id: String, status: DebugStepStatus, summary: String, guidance: String?) {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return }
        let now = Date()
        steps[index].status = status
        steps[index].summary = summary
        steps[index].guidance = guidance
        steps[index].updatedAt = now
        steps[index].attempts.append(DebugStepAttempt(at: now, status: status, summary: summary, guidance: guidance))
    }

    private func upsertSection(_ section: CollectedSection) {
        if let index = sections.firstIndex(where: { $0.id == section.id }) {
            sections[index] = section
        } else {
            sections.append(section)
        }
    }

    private func persistJournal() {
        let snapshot = DebugJournalSnapshot(steps: steps, sections: sections, snapshotLine: snapshotLine, lastCollectedAt: lastCollectedAt)
        do {
            let data = try JSONEncoder().encode(snapshot)
            let url = persistenceURL
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            // 本地持久化失败不阻塞采集；用户仍可复制当前页面内容。
        }
    }

    private func loadPersistedJournal() {
        guard let data = try? Data(contentsOf: persistenceURL),
              let snapshot = try? JSONDecoder().decode(DebugJournalSnapshot.self, from: data) else { return }
        if !snapshot.sections.isEmpty { sections = snapshot.sections }
        if !snapshot.steps.isEmpty {
            // 合并：保留默认步骤定义（防止未来新增步骤），恢复已有状态。
            var merged = Self.makeDefaultSteps()
            for index in merged.indices {
                if let saved = snapshot.steps.first(where: { $0.id == merged[index].id }) {
                    // 上次执行中途被杀时可能残留 running，恢复成 pending 让用户可重试。
                    merged[index].status = saved.status == .running ? .pending : saved.status
                    merged[index].summary = saved.status == .running ? "上次执行中断，请重试本步。" : saved.summary
                    merged[index].guidance = saved.guidance
                    merged[index].attempts = saved.attempts
                    merged[index].updatedAt = saved.updatedAt
                }
            }
            steps = merged
        }
        if !snapshot.snapshotLine.isEmpty { snapshotLine = snapshot.snapshotLine }
        lastCollectedAt = snapshot.lastCollectedAt
    }

    private static func defaultPersistenceURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return docs.appendingPathComponent("RisingKeyDebugSession.json")
    }

    private static func missingSnapshotFields(_ snapshot: CarSnapshot) -> [String] {
        var missing: [String] = []
        if snapshot.battery?.soc == nil { missing.append("SOC") }
        if snapshot.battery?.rangeKm == nil { missing.append("续航") }
        if snapshot.security?.locked == nil { missing.append("门锁") }
        if snapshot.climate?.power == nil && snapshot.climate?.targetC == nil { missing.append("空调") }
        if snapshot.telemetry?.odometerKm == nil { missing.append("里程") }
        if snapshot.vehicle.online == nil { missing.append("在线状态") }
        if snapshot.vehicle.lastSyncAt == nil { missing.append("同步时间") }
        let tireValues = [snapshot.tires?.fl?.bar, snapshot.tires?.fr?.bar, snapshot.tires?.rl?.bar, snapshot.tires?.rr?.bar].compactMap { $0 }
        if tireValues.isEmpty { missing.append("胎压") }
        return missing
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

    static func timestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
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
