import Foundation

enum ProbeVerdict: String, Codable {
    case pending
    case confirmed
    case noEffect
    case failed
    case unknown

    var label: String {
        switch self {
        case .pending: return "待判定"
        case .confirmed: return "已确认有效"
        case .noEffect: return "无变化"
        case .failed: return "明确失败"
        case .unknown: return "不确定"
        }
    }
}

/// 一条真机探测记录。不保存 clientId、eventId、账号、VIN、令牌或原始响应全文。
struct ProbeRecord: Codable, Equatable, Identifiable {
    let id: UUID
    let at: Date
    let title: String
    let contractType: String
    let commandType: String
    let candidateIndex: Int
    let application: CarJSON
    var httpStatus: Int?
    var businessCode: Int?
    var businessMessage: String?
    var resultSummary: String?
    var stateBefore: String?
    var stateAfter: String?
    var verdict: ProbeVerdict
    var note: String
    var submitResponse: String? = nil
    var pollSnapshots: [String]? = nil

    var applicationText: String { application.encodedString() ?? "" }
}

protocol ProbeLogStoring: AnyObject {
    func load() -> [ProbeRecord]
    func save(_ records: [ProbeRecord])
}

final class UserDefaultsProbeLogStore: ProbeLogStoring {
    private let defaults: UserDefaults
    private let key = "car.probeLog.v1"
    private let limit = 40

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> [ProbeRecord] {
        guard let data = defaults.data(forKey: key),
              let list = try? JSONDecoder().decode([ProbeRecord].self, from: data) else { return [] }
        return list
    }

    func save(_ records: [ProbeRecord]) {
        let trimmed = Array(records.suffix(limit))
        if let data = try? JSONEncoder().encode(trimmed) {
            defaults.set(data, forKey: key)
        }
    }
}

/// 探测发送的安全门禁：必须显式勾选安全确认、同一时刻只有一条在途、最小间隔、每轮上限。
struct ProbeSafetyGate: Equatable {
    var minimumInterval: Double = 8
    var maxSendsPerSession: Int = 12
    private(set) var lastSentAt: Double?
    private(set) var sentCount: Int = 0

    enum Decision: Equatable {
        case allow
        case needsConfirmation
        case busy
        case cooldown(retryAfter: Double)
        case limitReached
    }

    func check(now: Double, safetyConfirmed: Bool, inFlight: Bool) -> Decision {
        guard safetyConfirmed else { return .needsConfirmation }
        guard !inFlight else { return .busy }
        guard now.isFinite, now >= 0 else { return .needsConfirmation }
        guard sentCount < maxSendsPerSession else { return .limitReached }
        if let lastSentAt {
            let elapsed = now - lastSentAt
            if elapsed >= 0, elapsed < minimumInterval {
                return .cooldown(retryAfter: minimumInterval - elapsed)
            }
        }
        return .allow
    }

    mutating func recordSend(now: Double) {
        sentCount += 1
        lastSentAt = now
    }

    mutating func resetSession() {
        sentCount = 0
        lastSentAt = nil
    }
}

/// 一条可选的探测步骤。按风险从低到高排列，界面一次只发一条。
struct ProbePlan: Identifiable, Equatable {
    let id: String
    let title: String
    let command: CarCommand
    let safetyNote: String
}

enum ProbeCatalog {
    static let plans: [ProbePlan] = [
        ProbePlan(id: "seekStart", title: "寻车 30 秒", command: .seek(start: true, seconds: 30),
                  safetyNote: "车辆会闪灯或鸣笛，确认周围无人受惊。"),
        ProbePlan(id: "seekStop", title: "停止寻车", command: .seek(start: false, seconds: 0),
                  safetyNote: "停止寻车，一般无副作用。"),
        ProbePlan(id: "acOn", title: "空调开启", command: .climatePower(on: true),
                  safetyNote: "车辆会启动空调压缩机或鼓风机，确认车内无人、电量充足。"),
        ProbePlan(id: "acOff", title: "空调关闭", command: .climatePower(on: false),
                  safetyNote: "关闭空调。"),
        ProbePlan(id: "acTarget", title: "空调温度 24°C", command: .climateTarget(celsius: 24),
                  safetyNote: "调整目标温度。"),
        ProbePlan(id: "rearDefrostOn", title: "后窗除雾开启", command: .rearDefrost(on: true),
                  safetyNote: "后窗加热会耗电，注意玻璃上无异物。"),
        ProbePlan(id: "rearDefrostOff", title: "后窗除雾关闭", command: .rearDefrost(on: false),
                  safetyNote: "关闭后窗加热。"),
        ProbePlan(id: "seatHeatDriver1", title: "主驾座椅加热 1 档", command: .seatHeat(seat: .driver, level: 1),
                  safetyNote: "座椅加热开启，确认座椅上无人或可安全加热。"),
        ProbePlan(id: "seatHeatOff", title: "主驾座椅加热关闭", command: .seatHeat(seat: .driver, level: 0),
                  safetyNote: "关闭主驾座椅加热。"),
        ProbePlan(id: "windowVent", title: "全部车窗透气", command: .windows(action: .vent, targets: Set(CarWindow.allCases)),
                  safetyNote: "车窗会移动，确认周围无人、无夹挡物。"),
        ProbePlan(id: "windowClose", title: "全部车窗关闭", command: .windows(action: .close, targets: Set(CarWindow.allCases)),
                  safetyNote: "车窗会移动，确认周围无人、无夹挡物。"),
        ProbePlan(id: "trunk", title: "打开后备箱", command: .trunkOpen,
                  safetyNote: "后备箱会打开，确认后方无人和障碍物。"),
        ProbePlan(id: "lock", title: "上锁", command: .lock(locked: true),
                  safetyNote: "车辆会上锁，确认车内无人、钥匙在手。"),
        ProbePlan(id: "unlock", title: "解锁", command: .lock(locked: false),
                  safetyNote: "车辆会解锁，确认周围安全。")
    ]
}

/// 探测记录与「确认档位」之间的纯逻辑。
enum ProbeEvaluation {
    /// 只有用户判定「已确认有效」才写入已确认档位；其他判定不写，也不删除已有档位。
    static func confirm(record: ProbeRecord, store: CommandProfileStoring, now: Date = Date()) -> ConfirmedCommandProfile? {
        guard record.verdict == .confirmed, !record.contractType.isEmpty, !record.commandType.isEmpty else { return nil }
        let profile = ConfirmedCommandProfile(contractType: record.contractType,
                                              commandType: record.commandType,
                                              candidateIndex: record.candidateIndex,
                                              confirmedAt: now,
                                              note: record.title)
        store.save(profile)
        return profile
    }

    /// 给探测记录生成一行摘要（用于列表）。
    static func summaryLine(_ record: ProbeRecord) -> String {
        var parts = ["HTTP \(record.httpStatus.map(String.init) ?? "-")"]
        if let code = record.businessCode { parts.append("code=\(code)") }
        if let result = record.resultSummary, !result.isEmpty { parts.append(result) }
        parts.append(record.verdict.label)
        return parts.joined(separator: " · ")
    }
}

/// 额外探测（充电/唤醒/绑定/权限）记录。不保存 VIN、账号、令牌或原始响应全文。
struct ExtraProbeRecord: Codable, Equatable, Identifiable {
    let id: UUID
    let at: Date
    let title: String
    let kind: String
    let requestSummary: String
    var httpStatus: Int?
    var businessCode: Int?
    var businessMessage: String?
    var resultSummary: String?
    var note: String
}

final class UserDefaultsExtraProbeLogStore {
    private let defaults: UserDefaults
    private let key = "car.extraProbeLog.v1"
    private let limit = 40

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> [ExtraProbeRecord] {
        guard let data = defaults.data(forKey: key),
              let list = try? JSONDecoder().decode([ExtraProbeRecord].self, from: data) else { return [] }
        return Array(list.prefix(limit))
    }

    func save(_ records: [ExtraProbeRecord]) {
        let trimmed = Array(records.prefix(limit))
        if let data = try? JSONEncoder().encode(trimmed) {
            defaults.set(data, forKey: key)
        }
    }
}
