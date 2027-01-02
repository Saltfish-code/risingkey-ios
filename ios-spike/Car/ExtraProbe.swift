import Foundation
import Combine

enum ExtraProbeKind: String, Codable {
    case charge
    case wakeup
    case bindingCheck
    case privilegeFull
    case privilege
}

struct ExtraProbeAction: Identifiable, Equatable {
    let id: String
    let title: String
    let detail: String
    let safetyNote: String
    let kind: ExtraProbeKind
    let path: String?
    let application: [String: CarJSON]
    let requiresSafetyConfirm: Bool
}

enum ExtraProbeCatalog {
    private static let chargeSafety = "仅在车辆停稳、周围安全、实体钥匙在手时发送；确认插枪/充电口状态符合预期。该操作会实际改变充电状态或充电口。"
    private static let reserveSafety = "预约充电会在设定时段自动开始充电。仅在车辆停稳、充电枪连接正常、周围安全时发送。"
    private static let dischargeSafety = "放电会实际改变动力电池状态（对外放电/放电截止电量）。仅在车辆停稳、周围安全、你确认需要联调时发送。"
    private static let wakeupSafety = "会唤醒车辆并消耗电量。仅在车辆停稳、周围安全、实体钥匙在手时发送。"
    private static let readSafety = "只读查询，但仍会访问云端接口。仅在车辆安全、你确认要联调时发送。"

    static let readOnlyActions: [ExtraProbeAction] = [
        ExtraProbeAction(id: "bindingCheck", title: "查询充电绑定/OTA 检查",
                         detail: "POST car/charge/bindingAndOtaCheck（body: clientId=VIN）。用于确认充电/OTA 绑定状态。",
                         safetyNote: readSafety, kind: .bindingCheck, path: "car/charge/bindingAndOtaCheck",
                         application: [:], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "privilegeFull", title: "查询功能权限 getFullPrivilege",
                         detail: "POST cca/api/getFullPrivilege（body 暂按 {vin: VIN} 试探）。用于核对账号/车辆权限。",
                         safetyNote: readSafety, kind: .privilegeFull, path: "cca/api/getFullPrivilege",
                         application: [:], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "privilege", title: "查询功能权限 getPrivilege",
                         detail: "POST cca/api/getPrivilege（body 暂按 {vin: VIN} 试探）。用于核对账号/车辆权限。",
                         safetyNote: readSafety, kind: .privilege, path: "cca/api/getPrivilege",
                         application: [:], requiresSafetyConfirm: true)
    ]

    static let wakeupActions: [ExtraProbeAction] = [
        ExtraProbeAction(id: "wakeup", title: "唤醒车辆",
                         detail: "POST car/mno/wakeup（body: {vin: VIN}）。用于验证唤醒链路。",
                         safetyNote: wakeupSafety, kind: .wakeup, path: "car/mno/wakeup",
                         application: [:], requiresSafetyConfirm: true)
    ]

    static let chargingActions: [ExtraProbeAction] = [
        ExtraProbeAction(id: "chargeStart", title: "开始充电",
                         detail: "POST car/charge/chrgng application.chargeStatus=1",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/chrgng",
                         application: ["chargeStatus": .int(1)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeStop", title: "停止充电",
                         detail: "POST car/charge/chrgng application.chargeStatus=2",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/chrgng",
                         application: ["chargeStatus": .int(2)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeCapOpen", title: "打开充电口盖",
                         detail: "POST car/charge/chargeCap application.chargeCapStatus=1",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/chargeCap",
                         application: ["chargeCapStatus": .int(1)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeCapClose", title: "关闭充电口盖",
                         detail: "POST car/charge/chargeCap application.chargeCapStatus=2",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/chargeCap",
                         application: ["chargeCapStatus": .int(2)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeLimit80", title: "充电上限 80%",
                         detail: "POST car/charge/onChargeEndElectric application.chargeEndElectric=5（80%）",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/onChargeEndElectric",
                         application: ["chargeEndElectric": .int(5)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeLimit90", title: "充电上限 90%",
                         detail: "POST car/charge/onChargeEndElectric application.chargeEndElectric=6（90%）",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/onChargeEndElectric",
                         application: ["chargeEndElectric": .int(6)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeLimit100", title: "充电上限 100%",
                         detail: "POST car/charge/onChargeEndElectric application.chargeEndElectric=7（100%）",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/onChargeEndElectric",
                         application: ["chargeEndElectric": .int(7)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeCurrent16A", title: "充电电流 16A",
                         detail: "POST car/charge/chargeElectricCurrent application.electricCurrent=3（16A）",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/chargeElectricCurrent",
                         application: ["electricCurrent": .int(3)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeCurrentMax", title: "充电电流 MAX",
                         detail: "POST car/charge/chargeElectricCurrent application.electricCurrent=4（MAX）",
                         safetyNote: chargeSafety, kind: .charge, path: "car/charge/chargeElectricCurrent",
                         application: ["electricCurrent": .int(4)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeReserveOn", title: "预约充电 00:00–07:59 开启",
                         detail: "POST car/charge/pepareChargeSetting application {startTime:00:00,endTime:07:59,prepareStatus:1,isEndCharge:0,actionType:1}",
                         safetyNote: reserveSafety, kind: .charge, path: "car/charge/pepareChargeSetting",
                         application: ["startTime": .string("00:00"), "endTime": .string("07:59"),
                                       "prepareStatus": .int(1), "isEndCharge": .int(0), "actionType": .int(1)],
                         requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeReserveSet", title: "预约充电 00:00–07:59 设置",
                         detail: "POST car/charge/pepareChargeSetting application {startTime:00:00,endTime:07:59,prepareStatus:1,isEndCharge:0,actionType:2}",
                         safetyNote: reserveSafety, kind: .charge, path: "car/charge/pepareChargeSetting",
                         application: ["startTime": .string("00:00"), "endTime": .string("07:59"),
                                       "prepareStatus": .int(1), "isEndCharge": .int(0), "actionType": .int(2)],
                         requiresSafetyConfirm: true),
        ExtraProbeAction(id: "chargeReserveOff", title: "预约充电关闭",
                         detail: "POST car/charge/pepareChargeSetting application {startTime:00:00,endTime:07:59,prepareStatus:0,isEndCharge:0,actionType:1}",
                         safetyNote: reserveSafety, kind: .charge, path: "car/charge/pepareChargeSetting",
                         application: ["startTime": .string("00:00"), "endTime": .string("07:59"),
                                       "prepareStatus": .int(0), "isEndCharge": .int(0), "actionType": .int(1)],
                         requiresSafetyConfirm: true),
        ExtraProbeAction(id: "dischargeStart", title: "开始放电",
                         detail: "POST car/charge/discharge application.dischargeStatus=1",
                         safetyNote: dischargeSafety, kind: .charge, path: "car/charge/discharge",
                         application: ["dischargeStatus": .int(1)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "dischargeStop", title: "停止放电",
                         detail: "POST car/charge/discharge application.dischargeStatus=2",
                         safetyNote: dischargeSafety, kind: .charge, path: "car/charge/discharge",
                         application: ["dischargeStatus": .int(2)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "dischargeCutoff20", title: "放电截止 20%",
                         detail: "POST car/charge/cutoffQuantitySetting application.dischargeEndElectric=1（20%）",
                         safetyNote: dischargeSafety, kind: .charge, path: "car/charge/cutoffQuantitySetting",
                         application: ["dischargeEndElectric": .int(1)], requiresSafetyConfirm: true),
        ExtraProbeAction(id: "dischargeCutoff80", title: "放电截止 80%",
                         detail: "POST car/charge/cutoffQuantitySetting application.dischargeEndElectric=7（80%）",
                         safetyNote: dischargeSafety, kind: .charge, path: "car/charge/cutoffQuantitySetting",
                         application: ["dischargeEndElectric": .int(7)], requiresSafetyConfirm: true)
    ]

    static let all: [ExtraProbeAction] = readOnlyActions + wakeupActions + chargingActions
}

// ExtraProbeRecord / UserDefaultsExtraProbeLogStore 已移到 ProbeHarness.swift（供离线测试复用）。

@MainActor
final class ExtraProbeRunner: ObservableObject {
    @Published private(set) var records: [ExtraProbeRecord] = []
    @Published private(set) var running = false
    @Published var lastMessage: String?

    var onChange: (() -> Void)?

    private var client: CarCloudClient?
    private var vin = ""
    private var gate: ProbeSafetyGate = {
        var g = ProbeSafetyGate()
        g.minimumInterval = 8
        g.maxSendsPerSession = 16
        return g
    }()
    private let logStore: UserDefaultsExtraProbeLogStore

    init(logStore: UserDefaultsExtraProbeLogStore = UserDefaultsExtraProbeLogStore()) {
        self.logStore = logStore
        self.records = logStore.load()
    }

    var isConfigured: Bool {
        client != nil && vin.count == 17
    }

    func configure(client: CarCloudClient?, vin: String) {
        self.client = client
        self.vin = vin
    }

    func send(action: ExtraProbeAction, safetyConfirmed: Bool, snapshotBefore: String) async -> ExtraProbeRecord? {
        guard let client, isConfigured else {
            lastMessage = "未配置云端会话，无法发送探测"
            return nil
        }
        let confirmed = safetyConfirmed || !action.requiresSafetyConfirm
        let decision = gate.check(now: ProcessInfo.processInfo.systemUptime,
                                  safetyConfirmed: confirmed, inFlight: running)
        switch decision {
        case .allow:
            break
        case .needsConfirmation:
            lastMessage = "请先勾选安全确认"
            return nil
        case .busy:
            return nil
        case .cooldown(let retryAfter):
            lastMessage = String(format: "请等待 %.0f 秒再发送", retryAfter)
            return nil
        case .limitReached:
            lastMessage = "本次会话已达探测上限，请重启应用后再试"
            return nil
        }

        running = true
        defer { running = false }
        gate.recordSend(now: ProcessInfo.processInfo.systemUptime)
        lastMessage = nil

        let requestSummary = makeRequestSummary(action: action)
        _ = snapshotBefore // 不落盘快照文本，避免误带敏感信息
        var record = ExtraProbeRecord(id: UUID(), at: Date(), title: action.title,
                                      kind: action.kind.rawValue, requestSummary: requestSummary,
                                      httpStatus: nil, businessCode: nil, businessMessage: nil,
                                      resultSummary: nil, note: "")

        do {
            switch action.kind {
            case .charge:
                let request = ChargeCommandRequest(path: action.path ?? "",
                                                   application: action.application,
                                                   clientId: vin,
                                                   timestampMs: Int64(Date().timeIntervalSince1970 * 1000))
                guard request.body() != nil else {
                    record.note = appendNote(record.note, "请求体构造失败")
                    lastMessage = "请求体构造失败"
                    return append(record)
                }
                let data = try await client.submitChargeCommand(path: request.path,
                                                                application: request.application,
                                                                vin: vin,
                                                                timestampMs: request.timestampMs)
                record.httpStatus = 200
                let object = data.objectValue
                record.businessCode = object?["code"]?.intValue.map { Int($0) }
                record.businessMessage = scrubbed(object?["message"]?.stringValue ?? object?["msg"]?.stringValue)
                let eventId = object?["eventId"]?.receiptEventIdText ?? ""
                if eventId.isEmpty {
                    record.note = appendNote(record.note, "受理响应缺少 eventId")
                    lastMessage = "受理响应缺少 eventId"
                    return append(record)
                }
                // state=-1 准备执行 / state=1 执行中属于处理中，要继续轮询到终态。
                var lastSummary: CommandResultSummary?
                for _ in 0..<10 {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    do {
                        let resultData = try await client.chargeCommandResult(vin: vin, eventId: eventId)
                        if let summary = CommandResultParser.summarize(data: resultData, clientId: vin, eventId: eventId) {
                            record.resultSummary = summary.displaySummary
                            lastSummary = summary
                            if summary.hasControlResult && !summary.isPendingControlResult { break }
                        }
                    } catch {
                        record.note = appendNote(record.note, "回执查询失败，结果未知")
                        break
                    }
                }
                if let summary = lastSummary {
                    if summary.hasControlResult && !summary.isPendingControlResult {
                        if summary.controlState != 0 {
                            let message = summary.failureMessage.map { "车辆未执行：\($0)" } ?? "车辆未执行该指令"
                            record.note = appendNote(record.note, message)
                        }
                    } else if summary.isPendingControlResult {
                        record.note = appendNote(record.note, "仍在执行中")
                    }
                }
                if record.resultSummary == nil {
                    record.note = appendNote(record.note, "未取得 controlResult 回执")
                }
            case .wakeup:
                let data = try await client.wakeup(vin: vin)
                record.httpStatus = 200
                record.resultSummary = compactJSONSummary(data, limit: 400)
            case .bindingCheck:
                let data = try await client.chargeBindingAndOtaCheck(vin: vin)
                record.httpStatus = 200
                record.resultSummary = bindingSummary(data)
            case .privilegeFull:
                let data = try await client.fullPrivilege(vin: vin)
                record.httpStatus = 200
                record.resultSummary = compactJSONSummary(data, limit: 600)
            case .privilege:
                let data = try await client.privilege(vin: vin)
                record.httpStatus = 200
                record.resultSummary = compactJSONSummary(data, limit: 600)
            }
        } catch let error as CarCloudError {
            switch error {
            case .business(let code, let message):
                record.businessCode = code
                record.businessMessage = message
            case .http(let code):
                record.httpStatus = code
            case .transport:
                record.note = appendNote(record.note, "网络异常，结果未知")
            default:
                record.businessMessage = error.userMessage
            }
        } catch {
            record.note = appendNote(record.note, "发送失败，结果未知")
        }

        return append(record)
    }

    func clearRecords() {
        records = []
        logStore.save(records)
        onChange?()
    }

    private func append(_ record: ExtraProbeRecord) -> ExtraProbeRecord {
        records.insert(record, at: 0)
        if records.count > 40 {
            records = Array(records.prefix(40))
        }
        logStore.save(records)
        onChange?()
        return record
    }

    private func makeRequestSummary(action: ExtraProbeAction) -> String {
        switch action.kind {
        case .charge:
            let app = CarJSON.object(action.application).scalarSummary
            return "\(action.path ?? "charge") \(app)"
        case .wakeup:
            return "car/mno/wakeup"
        case .bindingCheck:
            return "car/charge/bindingAndOtaCheck"
        case .privilegeFull:
            return "cca/api/getFullPrivilege (body: {vin})"
        case .privilege:
            return "cca/api/getPrivilege (body: {vin})"
        }
    }

    private func snapshotNote(snapshotBefore: String) -> String {
        let trimmed = snapshotBefore.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return "发送前快照：\(String(trimmed.prefix(160)))"
    }

    private func appendNote(_ existing: String, _ addition: String) -> String {
        if existing.isEmpty { return addition }
        if existing.contains(addition) { return existing }
        return existing + "；" + addition
    }

    private func scrubbed(_ message: String?) -> String? {
        guard let message, !message.isEmpty else { return nil }
        let text = CarTextScrub.scrubbed(message)
        return text.isEmpty ? nil : text
    }

    /// 充电绑定检查里的充电桩编号属于个人设备标识，只保留后 4 位。
    private func bindingSummary(_ value: CarJSON) -> String {
        guard var object = value.objectValue else { return compactJSONSummary(value, limit: 600) }
        if let key = object.keys.first(where: { $0.lowercased() == "pilecode" }),
           let code = object[key]?.stringValue, !code.isEmpty, code != "---" {
            let suffix = String(code.suffix(4))
            object[key] = .string(String(repeating: "*", count: max(0, code.count - suffix.count)) + suffix)
        }
        return compactJSONSummary(.object(object), limit: 600)
    }

    private func compactJSONSummary(_ value: CarJSON, limit: Int) -> String {
        let text = ProbeRunner.prettyJSON(value)
        if text.count <= limit { return text }
        return String(text.prefix(limit)) + "\n...(truncated)"
    }
}
