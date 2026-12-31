import Foundation

/// 云端 `application` 字段的候选。加固层把 `buildApplication()` 的键名抹掉了，
/// 这里只列有字符串/模型证据的候选，按「最可能」排序。真机探测确认后用 `CommandProfileStore` 固定档位。
struct CloudCommandCandidate: Equatable {
    let application: [String: CarJSON]
    let note: String
    let evidence: String

    var summary: String { CarJSON.object(application).scalarSummary }
}

enum CloudCommandTable {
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

    /// 候选列表顺序是「已确认档位」的索引依据，只能追加，不能重排。
    static func candidates(for command: CarCommand) -> [CloudCommandCandidate] {
        guard let valid = command.validated() else { return [] }
        switch valid {
        case .lock(let locked):
            // vehLockSwitchState 字段名来自官方字符串（B）；取值无证据，列两种常见约定。
            return [
                CloudCommandCandidate(application: ["vehLockSwitchState": .int(locked ? 1 : 0)],
                                      note: locked ? "1=上锁，0=解锁" : "0=解锁（与上锁共用字段）",
                                      evidence: "B 字段名；C 取值"),
                CloudCommandCandidate(application: ["vehLockSwitchState": .int(locked ? 2 : 1)],
                                      note: locked ? "2=上锁，1=解锁" : "1=解锁",
                                      evidence: "C 取值"),
                CloudCommandCandidate(application: ["vehLockSwitchState": .bool(locked)],
                                      note: locked ? "true=上锁" : "false=解锁",
                                      evidence: "C 取值")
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
            // 官方 VehicleCommand.AcTargetTemp: clamp(18...32)（A 取值）；rmtACTargetTemp 来自官方字符串（B）。
            // 官方构造器是 Int；0.5 档是否被云端接受未确认，探测时先测整数温度。
            return [
                CloudCommandCandidate(application: ["rmtACTargetTemp": .double(celsius)],
                                      note: "小数原样", evidence: "A 范围；B 键名"),
                CloudCommandCandidate(application: ["rmtACTargetTemp": .int(Int64(celsius))],
                                      note: "取整", evidence: "A 范围；B 键名"),
                CloudCommandCandidate(application: ["rmtACTargetTemp": .string(Self.formatTemp(celsius))],
                                      note: "字符串温度", evidence: "C 类型变体")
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
        case .windows(let action, let targets):
            return windowCandidates(action: action, targets: targets)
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
            // 官方 VehicleCommand.Seek: 启动/停止标志 + 持续秒数（A 逻辑）；键名无直接证据（C）。
            let flag = start ? 1 : 0
            let duration = start ? seconds : 0
            var out: [CloudCommandCandidate] = [
                CloudCommandCandidate(application: ["start": .int(Int64(flag)), "durationSeconds": .int(Int64(duration))],
                                      note: "start + durationSeconds", evidence: "A 逻辑；C 键名"),
                CloudCommandCandidate(application: ["startFlag": .int(Int64(flag)), "durationSeconds": .int(Int64(duration))],
                                      note: "startFlag + durationSeconds", evidence: "C 键名"),
                CloudCommandCandidate(application: ["start": .int(Int64(flag)), "duration": .int(Int64(duration))],
                                      note: "start + duration", evidence: "C 键名"),
                CloudCommandCandidate(application: ["seekStart": .int(Int64(flag)), "seekTime": .int(Int64(duration))],
                                      note: "seekStart + seekTime", evidence: "C 键名")
            ]
            if !start {
                out.append(CloudCommandCandidate(application: ["start": .int(0)], note: "只发 start=0", evidence: "C 键名"))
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
        // 官方 VehicleCommand.SeatHeating/SeatVent：档位 1–3、关闭 4；座位 ID 1/2/4/8（A 逻辑）。
        // 键名无证据，列三种结构：对象数组、位掩码、按座位状态字段名。
        let wireLevel = level == 0 ? 4 : level
        let prefix = heating ? "SeatHeat" : "SeatVent"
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
                "level": .int(Int64(wireLevel)),
                "seats": .array([.int(Int64(seat.rawValue))])
            ], note: "档位 + 座位 ID 数组", evidence: "A 逻辑；C 结构"),
            CloudCommandCandidate(application: [
                "level": .int(Int64(wireLevel)),
                "seats": .int(Int64(seat.rawValue))
            ], note: "档位 + 座位位掩码", evidence: "A 逻辑；C 结构"),
            CloudCommandCandidate(application: [
                "\(prefix)Level": .int(Int64(wireLevel)),
                "\(prefix)Types": .array([.int(Int64(seat.rawValue))])
            ], note: "\(prefix)Level + \(prefix)Types", evidence: "B 字符串字段簇；C 结构"),
            CloudCommandCandidate(application: [
                "\(prefix)Lvl": .int(Int64(wireLevel)),
                "seat": .int(Int64(seat.rawValue))
            ], note: "\(prefix)Lvl + seat", evidence: "C 键名"),
            CloudCommandCandidate(application: [stateField: .int(Int64(wireLevel))],
                                  note: "按车况字段名单座", evidence: "C 键名（借用状态字段）")
        ]
    }

    private static func windowCandidates(action: CarWindowAction, targets: Set<CarWindow>) -> [CloudCommandCandidate] {
        // WindowAction: close=1/open=2/vent=3（A 数值）。官方字符串有 setter 名：
        // setFrontLeftWindowAction / setFrontRightWindowAction / setBackLeftWindowAction / setBackRightWindowAction（B）。
        // 属性名风格：frontLeftWindowAction / frontRightWindowAction / backLeftWindowAction / backRightWindowAction；
        // set 原样风格：setFrontLeftWindowAction ...
        func keys(propertyStyle: Bool) -> [String: CarJSON] {
            var out: [String: CarJSON] = [:]
            for target in targets {
                let suffix: String
                switch target {
                case .frontLeft: suffix = "FrontLeftWindowAction"
                case .frontRight: suffix = "FrontRightWindowAction"
                case .rearLeft: suffix = "BackLeftWindowAction"
                case .rearRight: suffix = "BackRightWindowAction"
                }
                let key: String
                if propertyStyle {
                    key = suffix.prefix(1).lowercased() + suffix.dropFirst()
                } else {
                    key = "set" + suffix
                }
                out[key] = .int(Int64(action.rawValue))
            }
            return out
        }
        return [
            CloudCommandCandidate(application: keys(propertyStyle: true), note: "每个目标窗一个字段（属性名小写）", evidence: "A 数值；B setter 推断"),
            CloudCommandCandidate(application: keys(propertyStyle: false), note: "每个目标窗一个字段（set 前缀原样）", evidence: "A 数值；B 字符串原样"),
            CloudCommandCandidate(application: ["vehWindowSwitchState": .int(Int64(action.rawValue))],
                                  note: "单个 vehWindowSwitchState", evidence: "A 数值；B 状态同名字段"),
            CloudCommandCandidate(application: ["windowAction": .int(Int64(action.rawValue))],
                                  note: "单个 windowAction", evidence: "A 数值；C 键名")
        ]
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
final class UserDefaultsCommandProfileStore: CommandProfileStoring {
    private let defaults: UserDefaults
    private let key = "car.commandProfiles.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private func load() -> [String: ConfirmedCommandProfile] {
        guard let data = defaults.data(forKey: key),
              let list = try? JSONDecoder().decode([ConfirmedCommandProfile].self, from: data) else { return [:] }
        return Dictionary(uniqueKeysWithValues: list.map { ($0.contractType, $0) })
    }

    private func persist(_ map: [String: ConfirmedCommandProfile]) {
        let list = map.values.sorted { $0.contractType < $1.contractType }
        if let data = try? JSONEncoder().encode(list) {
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
    }
}

/// 已确认档位解析出的云端指令内容（外层 clientId / timestamp 由调用方补齐）。
struct ResolvedCloudCommand: Equatable {
    let contractType: String
    let commandType: String
    let label: String
    let application: [String: CarJSON]
}

/// 把已确认档位解析成云端请求。未确认时返回 nil，界面据此禁用真实发送。
struct CloudCommandResolver {
    private let store: CommandProfileStoring

    init(store: CommandProfileStoring) {
        self.store = store
    }

    /// 返回已确认的云端指令；没有确认档位返回 nil。
    func resolve(_ command: CarCommand) -> ResolvedCloudCommand? {
        guard let valid = command.validated(),
              let commandType = CloudCommandTable.commandType(for: valid),
              let profile = store.profile(forContractType: valid.contractType),
              profile.commandType == commandType else { return nil }
        let candidates = CloudCommandTable.candidates(for: valid)
        guard profile.candidateIndex >= 0, profile.candidateIndex < candidates.count else { return nil }
        return ResolvedCloudCommand(contractType: valid.contractType, commandType: commandType,
                                    label: valid.label, application: candidates[profile.candidateIndex].application)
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
