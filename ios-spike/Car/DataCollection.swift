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
struct CollectedSection: Identifiable, Equatable {
    let id: String
    let title: String
    let text: String

    var charCount: Int { text.count }
}

/// 车上调试 / 数据采集中心：把无感解锁日志（来自 PresenceModel 的只读导出）与
/// 车控需要的云端只读数据（车辆列表、整车信息、驾驶状态、场景列表/详情）与探测记录汇到一个数据包。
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

    let probeRunner = ProbeRunner()
    private let model: PresenceModel
    private var cloud: CarCloudClient?
    private var cloudVin = ""
    private var cloudClientId = ""
    private var noticeTask: Task<Void, Never>?

    init(model: PresenceModel? = nil) {
        self.model = model ?? PresenceModel.shared
        refreshSession()
    }

    // MARK: - 会话

    /// 从 Keychain 会话（SessionVault）构造独立的云端客户端，不读取也不修改 PresenceModel 的私有会话。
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
                cloudLine = "云端会话已就绪，但还没有选择车辆（请先在旧界面选择车辆）"
            }
        } else {
            cloud = nil
            cloudVin = ""
            cloudClientId = ""
            probeRunner.configure(client: nil, vin: "", clientId: "")
            cloudLine = "未读取到登录凭证：请先在「我的 → 短信登录」完成登录，回前台后再采集"
        }
        let stageText: String
        switch model.stage {
        case .ready: stageText = "已登录"
        case .codeSent: stageText = "已发验证码"
        case .awaitingExchange: stageText = "等待凭证交换"
        case .idle: stageText = "未登录"
        }
        let vinText = model.normalizedVIN.count == 17 ? "已选择" : "未选择"
        let keyText = model.currentKeyReady ? "本机钥匙已载入" : "本机钥匙未就绪"
        sessionLine = "登录：\(stageText) · 车辆：\(vinText) · \(keyText)"
    }

    /// 给探测记录用的当前车况摘要；还没采集过时返回提示文字。
    func currentSnapshotLine() -> String {
        snapshotLine
    }

    // MARK: - 采集

    /// 一键采集：无感日志 + 云端只读数据 + 探测记录。只读，不发送控制指令。
    func collectAll() async {
        guard !isCollecting else { return }
        isCollecting = true
        notice = nil
        refreshSession()
        var result = localSections()
        result.append(contentsOf: await cloudSections())
        result.append(contentsOf: probeSections())
        sections = result
        lastCollectedAt = Date()
        isCollecting = false
        flash("采集完成：\(result.count) 个数据段")
    }

    /// 只刷新本机无感日志（不访问网络）。
    func collectLocalOnly() {
        notice = nil
        refreshSession()
        let cloudKept = sections.filter { $0.id.hasPrefix("cloud-") }
        sections = localSections() + cloudKept + probeSections()
        lastCollectedAt = Date()
        flash("已刷新本机日志")
    }

    /// 只采集云端只读数据 + 探测记录，保留已有本机日志段。
    func collectCloudOnly() async {
        guard !isCollecting else { return }
        isCollecting = true
        notice = nil
        refreshSession()
        let localKept = localSections()
        sections = localKept + probeSections() + (await cloudSections())
        lastCollectedAt = Date()
        isCollecting = false
        flash("云端只读数据已刷新")
    }

    // MARK: - 数据段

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
        guard let cloud, !cloudVin.isEmpty else {
            return [CollectedSection(id: "cloud-missing", title: "云端只读采集", text: cloudLine)]
        }
        var out: [CollectedSection] = []
        let vehicles = await fetchSection(id: "cloud-vehicles", title: "云端 · 车辆列表 currentVehicle") {
            try await cloud.currentVehicles()
        }
        out.append(vehicles.section)

        let entire = await fetchSection(id: "cloud-entire", title: "云端 · 整车信息 getEntireCarInfo") {
            try await cloud.entireCarInfo(vin: cloudVin)
        }
        out.append(entire.section)
        if let data = entire.data {
            let snapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: data)
            snapshotLine = "车况摘要：" + CarSnapshotMapper.summaryLine(snapshot)
        }

        let driver = await fetchSection(id: "cloud-driver", title: "云端 · 驾驶状态 getCarStatus") {
            try await cloud.carStatus(vin: cloudVin)
        }
        out.append(driver.section)

        let sceneList = await fetchSection(id: "cloud-scenes", title: "云端 · 场景列表 cti/api/travel/scene/list/v2") {
            try await cloud.sceneList(vin: cloudVin)
        }
        out.append(sceneList.section)
        if let data = sceneList.data {
            let scenes = TravelSceneMapper.list(from: data)
            for scene in scenes {
                let title = "云端 · 场景详情 \(scene.name)（sceneId=\(scene.sceneId)）"
                let detail = await fetchSection(id: "cloud-scene-\(scene.sceneId)", title: title) {
                    try await cloud.sceneDetail(sceneId: scene.sceneId)
                }
                out.append(detail.section)
            }
        }
        return out
    }

    private func fetchSection(id: String, title: String,
                              _ operation: () async throws -> CarJSON) async -> (section: CollectedSection, data: CarJSON?) {
        do {
            let data = try await operation()
            return (CollectedSection(id: id, title: title, text: Self.prettyJSON(data)), data)
        } catch let error as CarCloudError {
            return (CollectedSection(id: id, title: title, text: "采集失败：\(error.userMessage)"), nil)
        } catch {
            return (CollectedSection(id: id, title: title, text: "采集失败：未知错误"), nil)
        }
    }

    private func probeSections() -> [CollectedSection] {
        let records = probeRunner.records
        let text: String
        if records.isEmpty {
            text = "暂无探测记录。需要确认云端车控字段时，点「车控联调」逐条试发；探测前先勾选安全确认。"
        } else {
            text = records.map { record in
                var lines = ["[\(Self.timestamp(record.at))] \(record.title) · \(record.commandType) · 判定：\(record.verdict.label)",
                             "application: \(record.applicationText)"]
                if let http = record.httpStatus { lines.append("HTTP \(http)") }
                if let code = record.businessCode { lines.append("业务码 \(code)") }
                if let message = record.businessMessage, !message.isEmpty { lines.append("消息：\(message)") }
                if let summary = record.resultSummary, !summary.isEmpty { lines.append("回执：\(summary)") }
                if let before = record.stateBefore { lines.append("发送前：\(before)") }
                if let after = record.stateAfter { lines.append("发送后：\(after)") }
                if !record.note.isEmpty { lines.append("备注：\(record.note)") }
                return lines.joined(separator: "\n")
            }.joined(separator: "\n\n")
        }
        return [CollectedSection(id: "probe", title: "车控联调探测记录（\(records.count) 条）", text: text)]
    }

    // MARK: - 导出文本

    /// 汇总全部数据段为一个文本包，直接用于复制或分享。
    func bundleText() -> String {
        var lines: [String] = [
            "RisingKey 数据采集包",
            "生成时间：\(Self.timestamp(Date()))",
            "设备：\(model.diagnosticHeaderText)",
            ""
        ]
        if sections.isEmpty {
            lines.append("尚未采集。请回到页面点「一键采集（无感 + 云端只读）」。")
        } else {
            for section in sections {
                lines.append("==================== \(section.title) ====================")
                lines.append(section.text)
                lines.append("")
            }
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - 辅助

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
