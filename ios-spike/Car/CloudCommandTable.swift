import Foundation

/// 云端 `application` 字段候选。加固层把 `buildApplication()` 的键名抹掉了，
/// 这里按官方 4.3.2 反编译证据与既有线索排序；真机探测确认后用 `CommandProfileStore` 固定档位。
/// 0.98 起按官方飞凡 App 4.3.2 反编译 A 证据把已证实字段提升为首选；未证实候选保留在后作探测兜底。
/// 已确认档位存储用户如存在旧索引需清除；本机当前 0/14 无已确认档位。
struct CloudCommandCandidate: Equatable {
    let application: [String: CarJSON]
    let note: String
    let evidence: String

    var summary: String { CarJSON.object(application).scalarSummary }
}

enum CloudCommandTable {
    /// 候选集版本：候选含义/次序变化时递增。已确认档位按版本持久化，版本不匹配时必须失效，避免旧索引映射到错误动作。
    static let candidateSetVersion = 2

    /// 已知的 10 个 `command_type`（`reverse/extra/models/VehicleCommand.java`）。
    static let knownCommandTypes: Set<String> = [
        "lock", "acSwitch", "acTarget", "acHtdRrWnd", "seatHeating",
        "seatVent", "window", "silentUnlck", "seek", "sunShade"
    ]

    /// 领域指令 → 云端 command_type；未知返回 nil（界面保持禁用）。
    static func commandType(for command: CarCommand) -> String? {
        switch command {
        case .lock: return "lock"
        case .climatePower: return "acSwitch"
        case .climateTarget: return "acTarget"
        case .rearDefrost: return "acHtdRrWnd"
        case .seatHeat: return "seatHeating"
        case .seatVent: return "seatVent"
        case .windows: return "window"
        case .trunkOpen: return "silentUnlck"
        case .seek: return "seek"
        case .sunShade: return "sunShade"
        case .frontDefrost: return nil
        }
    }
    /// 0.102：没有真机确认档位时默认可用的候选索引。仅列出字段/候选已实车或官方确认的指令；
    /// 未启用的指令（前风挡除雾、遮阳帘）返回 nil。返回 0 表示 `candidates(for:)` 的首选。
    static func builtInVerifiedCandidateIndex(for command: CarCommand) -> Int? {
        guard let valid = command.validated() else { return nil }
        switch valid {
        case .lock, .climatePower, .climateTarget, .rearDefrost, .seatHeat, .seatVent, .windows, .trunkOpen, .seek:
            return 0
        case .frontDefrost, .sunShade:
            return nil
        }
    }

    /// 候选列表顺序是「已确认的槽位优先，其余备选在后」。0.98 起按官方 4.3.2 反编译 A 证据
    /// 把已证实字段提升为首选；未证实候选仍保留在后（只能追加，不能删除）。
    static func candidates(for command: CarCommand) -> [CloudCommandCandidate] {
        guard let valid = command.validated() else { return [] }
        switch valid {
        case .lock(let locked):
            // 官方 S39P: {"vehLockSwitchState": <int 1|2>}；VehicleCommandStateUpdate: 车锁状态 2/3/4=已锁→command.state=1, 0/1=未锁→state=2; k.b: state==1 ? 2 : 1。
            // 按“当前已锁时点击发送 2（解锁）/当前未锁时发送 1（上锁）”推断：目标 locked=true(上锁)→1；locked=false(解锁)→2。保留反向兜底。
            return [
                CloudCommandCandidate(application: ["vehLockSwitchState": .int(locked ? 1 : 2)],
                                      note: locked ? "1=上锁（官方状态机推断）" : "2=解锁（官方状态机推断）",
                                      evidence: "A 官方 4.3.2 S39P/VehicleCommandStateUpdate；B 字段名"),
                CloudCommandCandidate(application: ["vehLockSwitchState": .int(locked ? 2 : 1)],
                                      note: locked ? "2=上锁（反向兜底）" : "1=解锁（反向兜底）",
                                      evidence: "C 反向兜底"),
                CloudCommandCandidate(application: ["vehLockSwitchState": .bool(locked)],
                                      note: locked ? "true=上锁" : "false=解锁",
                                      evidence: "C 类型兜底")
            ]
        case .climatePower(let on):
            // 官方 VehicleCommand.AcSwitch: turnOn ? 2 : 0（A 数值）。
            // rmtACSwitchState 在凡凡/官方字符串中都出现且是 rmt* 远程字段（B），列为第一候选。
            return [
                CloudCommandCandidate(application: ["rmtACSwitchState": .int(on ? 2 : 0)],
                                      note: on ? "开=2" : "关=0", evidence: "A 数值；B rmt* 字段"),
                CloudCommandCandidate(application: ["ACOnOffDspCmd": .int(on ? 2 : 0)],
                                      note: on ? "开=2" : "关=0", evidence: "A 数值；B 状态同名字段"),
                CloudCommandCandidate(application: ["acOnOffDspCmd": .int(on ? 2 : 0)],
                                      note: on ? "开=2" : "关=0", evidence: "A 数值；C 小写变体")
            ]
        case .climateTarget(let celsius):
            // 官方 VehicleCommand.AcTargetTemp: {"rmtACTargetTemp": <int>}（A 取值/范围）；rmtACTargetTemp 来自官方字符串（B）。
            // 官方只发整数；0.5 度是否被云端接受未确认，探测时先尝试整数。
            let intValue = Int64(celsius.rounded())
            return [
                CloudCommandCandidate(application: ["rmtACTargetTemp": .int(intValue)],
                                      note: "整数（官方 A：四舍五入）", evidence: "A 官方 4.3.2 AcTargetTemp；B 字段名"),
                CloudCommandCandidate(application: ["rmtACTargetTemp": .double(celsius)],
                                      note: "小数原值（兜底）", evidence: "A 范围；B 字段名"),
                CloudCommandCandidate(application: ["rmtACTargetTemp": .string(Self.formatTemp(celsius))],
                                      note: "字符串温度（兜底）", evidence: "C 类型兜底")
            ]
        case .rearDefrost(let on):
            // 官方 VehicleCommand.RearWindowHeat: turnOn ? 1 : 0（A 数值）；htdRrWndState 来自官方字符串（B）。
            return [
                CloudCommandCandidate(application: ["htdRrWndState": .int(on ? 1 : 0)],
                                      note: on ? "开=1" : "关=0", evidence: "A 数值；B 键名"),
                CloudCommandCandidate(application: ["HtdRrWndState": .int(on ? 1 : 0)],
                                      note: on ? "开=1" : "关=0", evidence: "A 数值；C 键名大小写变体")
            ]
        case .seatHeat(let seat, let level):
            return seatCandidates(seat: seat, level: level, heating: true)
        case .seatVent(let seat, let level):
            return seatCandidates(seat: seat, level: level, heating: false)
        case .windows(let action, _):
            return windowCandidates(action: action)
        case .trunkOpen:
            // 官方 VehicleCommand.SilentUnlockTrunk: clamp(value, 1, 15)（A）；ldspcSilentUnlckReq（B）；
            // 凡凡调研给出默认 15，列为第一候选。
            return [
                CloudCommandCandidate(application: ["ldspcSilentUnlckReq": .int(15)],
                                      note: "值 15", evidence: "A 范围；B 键名与默认值"),
                CloudCommandCandidate(application: ["ldspcSilentUnlckReq": .int(1)],
                                      note: "值 1", evidence: "A 范围；B 键名"),
                CloudCommandCandidate(application: ["ldspcSilentUnlckReq": .string("15")],
                                      note: "字符串 15", evidence: "C 类型变体")
            ]
        case .seek(let start, let seconds):
            // 官方 U10MFH/Seek: {"flashLightAndWhistle": <int 1=启动/0=停止>, "duration": <int 秒>}（A）。
            // 官方启动 duration=30；停止也发 flashLightAndWhistle=0, duration=30。探测/手动时 start 保留用户秒数。
            let flag = start ? 1 : 0
            let duration = start ? max(1, seconds) : 30
            var out: [CloudCommandCandidate] = [
                CloudCommandCandidate(application: ["flashLightAndWhistle": .int(Int64(flag)), "duration": .int(Int64(duration))],
                                      note: start ? "flashLightAndWhistle=1 + duration" : "flashLightAndWhistle=0 + duration=30",
                                      evidence: "A 官方 4.3.2 Seek/U10MFH"),
                CloudCommandCandidate(application: ["start": .int(Int64(flag)), "durationSeconds": .int(Int64(start ? seconds : 0))],
                                      note: "start + durationSeconds", evidence: "A 逻辑；C 字段名"),
                CloudCommandCandidate(application: ["startFlag": .int(Int64(flag)), "durationSeconds": .int(Int64(start ? seconds : 0))],
                                      note: "startFlag + durationSeconds", evidence: "C 字段名"),
                CloudCommandCandidate(application: ["start": .int(Int64(flag)), "duration": .int(Int64(start ? seconds : 0))],
                                      note: "start + duration", evidence: "C 字段名"),
                CloudCommandCandidate(application: ["seekStart": .int(Int64(flag)), "seekTime": .int(Int64(start ? seconds : 0))],
                                      note: "seekStart + seekTime", evidence: "C 字段名")
            ]
            if !start {
                out.append(CloudCommandCandidate(application: ["start": .int(0)], note: "只发 start=0", evidence: "C 兜底"))
            }
            return out
        case .sunShade(let open):
            // 官方 VehicleCommand.SunShade: open ? 100 : 0（A 数值）；sunshadeOpen / sunshadeWindowAction（B/C 键名）。
            let value: Int64 = open ? 100 : 0
            return [
                CloudCommandCandidate(application: ["rmtSsdCtrlReq": .int(value)],
                                      note: open ? "开=100" : "关=0", evidence: "A 数值；B rmt* 字段（强候选）"),
                CloudCommandCandidate(application: ["sunshadeOpen": .int(value)],
                                      note: open ? "开=100" : "关=0", evidence: "A 数值；C 键名"),
                CloudCommandCandidate(application: ["setSunshadeWindowAction": .int(value)],
                                      note: open ? "开=100" : "关=0", evidence: "A 数值；B setter 名原样")
            ]
        case .frontDefrost:
            return []
        }
    }

    private static func formatTemp(_ celsius: Double) -> String {
        String(format: "%.1f", celsius)
    }

    private static func seatCandidates(seat: CarSeat, level: Int, heating: Bool) -> [CloudCommandCandidate] {
        // 官方 VehicleCommand.SeatHeating/SeatVent（A）：档位 1–3，关闭 4；座位 ID 1/2/4/8。
        // 官方字段：seatHeatingLevel + seatHeatingTypes([]) / seatVentLevel + seatVentTypes([])。
        let wireLevel = level == 0 ? 4 : level
        let prefix = heating ? "SeatHeat" : "SeatVent"
        let officialLevelKey = heating ? "seatHeatingLevel" : "seatVentLevel"
        let officialTypesKey = heating ? "seatHeatingTypes" : "seatVentTypes"
        let stateField: String
        switch (seat, heating) {
        case (.driver, true): stateField = "FLSeatHeatLvl"
        case (.passenger, true): stateField = "FRSeatHeatLvl"
        case (.rearLeft, true): stateField = "SLSeatHeatLvl"
        case (.rearRight, true): stateField = "SRSeatHeatLvl"
        case (.driver, false): stateField = "FLSeatVentLvl"
        case (.passenger, false): stateField = "FRSeatVentLvl"
        case (.rearLeft, false): stateField = "SLSeatVentLvl"
        case (.rearRight, false): stateField = "SRSeatVentLvl"
        }
        return [
            CloudCommandCandidate(application: [
                officialLevelKey: .int(Int64(wireLevel)),
                officialTypesKey: .array([.int(Int64(seat.rawValue))])
            ], note: "\(officialLevelKey) + \(officialTypesKey)（官方）", evidence: "A 官方 4.3.2 SeatHeating/SeatVent；B 字段名"),
            CloudCommandCandidate(application: [
                "level": .int(Int64(wireLevel)),
                "seats": .array([.int(Int64(seat.rawValue))])
            ], note: "档位 + 座位 ID 数组", evidence: "A 逻辑；C 结构"),
            CloudCommandCandidate(application: [
                "level": .int(Int64(wireLevel)),
                "seats": .int(Int64(seat.rawValue))
            ], note: "档位 + 单座位标量", evidence: "A 逻辑；C 结构"),
            CloudCommandCandidate(application: [
                "\(prefix)Level": .int(Int64(wireLevel)),
                "\(prefix)Types": .array([.int(Int64(seat.rawValue))])
            ], note: "\(prefix)Level + \(prefix)Types", evidence: "B 字段名/大小写变体；C 结构"),
            CloudCommandCandidate(application: [
                "\(prefix)Lvl": .int(Int64(wireLevel)),
                "seat": .int(Int64(seat.rawValue))
            ], note: "\(prefix)Lvl + seat", evidence: "C 兜底"),
            CloudCommandCandidate(application: [stateField: .int(Int64(wireLevel))],
                                  note: "单车位字段（兜底）", evidence: "C 兜底（近似状态字段）")
        ]
    }

    private static func windowCandidates(action: CarWindowAction) -> [CloudCommandCandidate] {
        // 官方 4.3.2 U10MFH/Window：全车车窗一次性下发 {"vehWindowSwitchState": <int 1=关 3=通风 2=开>}（A）。
        // 没有分车窗字段；部分车窗在 CarCommand.validated() 已拦截，这里只返回全车候选。
        let wholeVehicle = CloudCommandCandidate(application: ["vehWindowSwitchState": .int(Int64(action.rawValue))],
                                                 note: "全车车窗 1关/3通风/2开",
                                                 evidence: "A 官方 4.3.2 Window；B 状态同名字段")
        let legacy = CloudCommandCandidate(application: ["windowAction": .int(Int64(action.rawValue))],
                                           note: "全车 windowAction（兜底）", evidence: "A 数值；C 兜底")
        return [wholeVehicle, legacy]
    }
}

/// 真机探测确认后的字段档位。按 `API-CONTRACT` 的 contractType 存储候选索引。
struct ConfirmedCommandProfile: Codable, Equatable {
    let contractType: String
    let commandType: String
    let candidateIndex: Int
    let confirmedAt: Date
    let note: String
}

protocol CommandProfileStoring: AnyObject {
    func profile(forContractType type: String) -> ConfirmedCommandProfile?
    func save(_ profile: ConfirmedCommandProfile)
    func removeAll()
}

/// 字段名不是敏感数据，存 UserDefaults 即可；不存任何账号、VIN 或令牌。
/// v2：候选集版本写入存储，版本不匹配/解码失败一律视为无档位，防止旧索引映射到错误动作。
final class UserDefaultsCommandProfileStore: CommandProfileStoring {
    private struct StoredProfiles: Codable {
        let version: Int
        let profiles: [ConfirmedCommandProfile]
    }

    private let defaults: UserDefaults
    private let key = "car.commandProfiles.v2"
    private let legacyV1Key = "car.commandProfiles.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.removeObject(forKey: legacyV1Key)
    }

    private func load() -> [String: ConfirmedCommandProfile] {
        defaults.removeObject(forKey: legacyV1Key)
        guard let data = defaults.data(forKey: key),
              let stored = try? JSONDecoder().decode(StoredProfiles.self, from: data),
              stored.version == CloudCommandTable.candidateSetVersion else { return [:] }
        return Dictionary(uniqueKeysWithValues: stored.profiles.map { ($0.contractType, $0) })
    }

    private func persist(_ map: [String: ConfirmedCommandProfile]) {
        let list = map.values.sorted { $0.contractType < $1.contractType }
        let stored = StoredProfiles(version: CloudCommandTable.candidateSetVersion, profiles: list)
        if let data = try? JSONEncoder().encode(stored) {
            defaults.set(data, forKey: key)
        }
    }

    func profile(forContractType type: String) -> ConfirmedCommandProfile? {
        load()[type]
    }

    func save(_ profile: ConfirmedCommandProfile) {
        var map = load()
        map[profile.contractType] = profile
        persist(map)
    }

    func removeAll() {
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: legacyV1Key)
    }
}

/// 已确认档位解析出的云端指令内容（外层 clientId / timestamp 由调用方补齐）。
struct ResolvedCloudCommand: Equatable {
    let contractType: String
    let commandType: String
    let label: String
    let application: [String: CarJSON]
}

/// 把已确认档位解析成云端请求。默认未确认时返回 nil，界面据此禁用真实发送；
/// `allowsBuiltInDefaults` 为 true 时，没有档位（或档位不匹配）的已确认指令回退到内置首选候选。
struct CloudCommandResolver {
    private let store: CommandProfileStoring
    private let allowsBuiltInDefaults: Bool

    init(store: CommandProfileStoring, allowsBuiltInDefaults: Bool = false) {
        self.store = store
        self.allowsBuiltInDefaults = allowsBuiltInDefaults
    }

    /// 返回可用的云端指令；探测确认的档位优先，其次按配置回退内置候选，否则返回 nil。
    func resolve(_ command: CarCommand) -> ResolvedCloudCommand? {
        guard let valid = command.validated(),
              let commandType = CloudCommandTable.commandType(for: valid) else { return nil }
        let candidates = CloudCommandTable.candidates(for: valid)
        if let profile = store.profile(forContractType: valid.contractType),
           profile.commandType == commandType,
           profile.candidateIndex >= 0, profile.candidateIndex < candidates.count {
            return ResolvedCloudCommand(contractType: valid.contractType, commandType: commandType,
                                        label: valid.label, application: candidates[profile.candidateIndex].application)
        }
        guard allowsBuiltInDefaults,
              let index = CloudCommandTable.builtInVerifiedCandidateIndex(for: valid),
              candidates.indices.contains(index) else { return nil }
        return ResolvedCloudCommand(contractType: valid.contractType, commandType: commandType,
                                    label: valid.label, application: candidates[index].application)
    }

    /// 探测页面使用：不受已确认档位限制，返回指定候选。
    static func probe(_ command: CarCommand, candidateIndex: Int) -> (type: String, candidate: CloudCommandCandidate)? {
        guard let valid = command.validated(),
              let commandType = CloudCommandTable.commandType(for: valid) else { return nil }
        let candidates = CloudCommandTable.candidates(for: valid)
        guard candidates.indices.contains(candidateIndex) else { return nil }
        return (commandType, candidates[candidateIndex])
    }
}
