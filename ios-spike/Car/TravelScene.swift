import Foundation

/// 一条预约时间，对应 `PeriodVO{appointmentSwitch, travelHour, travelMinutes, travelPeriod}`。
struct TravelScenePeriod: Equatable, Codable {
    /// 1 = 启用，0 = 停用（字段默认值为 1，见 `PeriodVO.java`）。
    var appointmentSwitch: Int
    var hour: Int
    var minutes: Int
    /// 1…7，对应周一…周日。
    var days: [Int]

    var enabled: Bool { appointmentSwitch == 1 }
    var timeText: String { String(format: "%02d:%02d", hour, minutes) }

    /// 「每天 / 工作日 / 周末 / 周一、周三」摘要。
    var repeatText: String {
        let unique = Array(Set(days)).sorted()
        if unique.isEmpty { return "仅一次" }
        if unique == Array(1...7) { return "每天" }
        if unique == [1, 2, 3, 4, 5] { return "工作日" }
        if unique == [6, 7] { return "周末" }
        let names = ["一", "二", "三", "四", "五", "六", "日"]
        return unique.map { day -> String in
            guard (1...7).contains(day) else { return "" }
            return "周" + names[day - 1]
        }.filter { !$0.isEmpty }.joined(separator: "、")
    }
}

struct TravelSceneParam: Equatable {
    var name: String?
    var paramCode: String?
    var paramType: String?
    var paramValue: String?
    var unit: String?
}

struct TravelSceneFunction: Equatable, Identifiable {
    var functionId: Int64?
    var functionCode: String?
    var name: String
    var enabled: Bool
    var params: [TravelSceneParam]

    var id: String { functionCode ?? functionId.map(String.init) ?? name }
}

/// 场景运行状态：1/2 明确执行中；0 明确已停止；缺字段或未识别状态码保持未知（语义待真车核对）。
enum TravelSceneRunState: Equatable {
    case stopped
    case running
    case unknown
}

/// 界面用的场景模型。`rawDetail` 保存官方 detail 原文，更新预约时原样回传并只改需要改的字段，
/// 避免丢掉未识别的参数或字段。
struct TravelScene: Equatable, Identifiable {
    let sceneId: Int64
    var name: String
    var sceneCode: String?
    /// 列表项的 scene-level appointmentSwitch；语义待真机核对，nil 表示未知。
    var appointmentSwitch: Bool?
    var periodCount: Int?
    var executeDuration: Int?
    var startTime: Int64?
    /// 列表 status 原值：0 已停止、1/2 执行中，其余或缺失未知（语义待核对）。
    var statusCode: Int?
    var functions: [TravelSceneFunction]
    var periods: [TravelScenePeriod]
    var detailLoaded: Bool
    var rawDetail: CarJSON?

    var id: Int64 { sceneId }
    /// 运行状态三态：0 已停止、1/2 执行中，其余或缺失未知。
    var runState: TravelSceneRunState {
        guard let statusCode else { return .unknown }
        switch statusCode {
        case 0: return .stopped
        case 1, 2: return .running
        default: return .unknown
        }
    }
    /// 兼容界面既有调用：仅明确执行中。
    var isRunning: Bool { runState == .running }
    /// 仅明确已停止（statusCode == 0）。
    var isConfirmedStopped: Bool { runState == .stopped }
    var enabledPeriods: [TravelScenePeriod] { periods.filter { $0.enabled } }
    var enabledPeriodCount: Int { periods.isEmpty ? (periodCount ?? 0) : enabledPeriods.count }

    /// 首页胶囊和卡片文案：是否预约、已预约几条。
    var summaryText: String {
        let count = enabledPeriodCount
        if count > 0 { return "已预约 \(count) 个行程" }
        if appointmentSwitch == true { return "已预约" }
        return "暂无预约行程"
    }

    var isAppointmentOn: Bool {
        if appointmentSwitch == true { return true }
        return enabledPeriodCount > 0
    }

    /// 首条启用的时间（首页小字用）。
    var firstEnabledTimeText: String? {
        enabledPeriods.sorted { ($0.hour, $0.minutes) < ($1.hour, $1.minutes) }.first?.timeText
    }
}

enum TravelSceneMapper {
    static func list(from data: CarJSON) -> [TravelScene] {
        let items: [CarJSON]
        if let list = data.objectValue?["list"]?.arrayValue {
            items = list
        } else if let array = data.arrayValue {
            items = array
        } else {
            items = []
        }
        return items.compactMap { item in
            guard let object = item.objectValue, let id = object["sceneId"]?.intValue else { return nil }
            var scene = TravelScene(sceneId: id,
                                    name: object["sceneName"]?.stringValue ?? "场景",
                                    sceneCode: object["sceneCode"]?.stringValue,
                                    appointmentSwitch: switchValue(object["appointmentSwitch"]),
                                    periodCount: object["periodCount"]?.intValue.map { Int($0) },
                                    executeDuration: object["executeDuration"]?.intValue.map { Int($0) },
                                    startTime: object["startTime"]?.intValue,
                                    statusCode: object["status"]?.intValue.map { Int($0) },
                                    functions: [], periods: [], detailLoaded: false, rawDetail: nil)
            if scene.name.isEmpty { scene.name = "场景" }
            return scene
        }
    }

    static func detail(from data: CarJSON, merging summary: TravelScene?) -> TravelScene? {
        guard let object = data.objectValue, let id = object["sceneId"]?.intValue else { return nil }
        let functions = (object["functionArray"]?.arrayValue ?? []).compactMap { item -> TravelSceneFunction? in
            guard let fn = item.objectValue else { return nil }
            let params = (fn["paramArray"]?.arrayValue ?? []).compactMap { p -> TravelSceneParam? in
                guard let po = p.objectValue else { return nil }
                return TravelSceneParam(name: po["name"]?.stringValue,
                                        paramCode: po["paramCode"]?.stringValue,
                                        paramType: po["paramType"]?.stringValue,
                                        paramValue: po["paramVal"]?.stringValue,
                                        unit: po["unit"]?.stringValue)
            }
            return TravelSceneFunction(functionId: fn["functionId"]?.intValue,
                                       functionCode: fn["functionCode"]?.stringValue,
                                       name: fn["functionName"]?.stringValue ?? fn["functionCode"]?.stringValue ?? "功能",
                                       enabled: fn["openStatus"]?.intValue == 1,
                                       params: params)
        }
        let periods = (object["periodList"]?.arrayValue ?? []).compactMap { item -> TravelScenePeriod? in
            guard let p = item.objectValue else { return nil }
            let hour = p["travelHour"]?.intValue.map { Int($0) } ?? 8
            let minutes = p["travelMinutes"]?.intValue.map { Int($0) } ?? 0
            let days = (p["travelPeriod"]?.arrayValue ?? []).compactMap { $0.intValue.map { Int($0) } }
            let sw = p["appointmentSwitch"]?.intValue.map { Int($0) } ?? 1
            return TravelScenePeriod(appointmentSwitch: sw, hour: hour, minutes: minutes, days: days)
        }
        var scene = summary ?? TravelScene(sceneId: id, name: object["sceneName"]?.stringValue ?? "场景",
                                           sceneCode: nil, appointmentSwitch: nil, periodCount: nil,
                                           executeDuration: nil, startTime: nil, statusCode: nil,
                                           functions: [], periods: [], detailLoaded: false, rawDetail: nil)
        scene.name = object["sceneName"]?.stringValue ?? scene.name
        scene.executeDuration = object["executeDuration"]?.intValue.map { Int($0) } ?? scene.executeDuration
        scene.functions = functions
        scene.periods = periods
        scene.periodCount = periods.count
        scene.detailLoaded = true
        scene.rawDetail = data
        return scene
    }

    static func switchValue(_ value: CarJSON?) -> Bool? {
        guard let value else { return nil }
        if let flag = value.boolValue { return flag }
        if let text = value.stringValue {
            switch text.lowercased() {
            case "true", "1", "on", "open": return true
            case "false", "0", "off", "close": return false
            default: return nil
            }
        }
        return nil
    }
}

/// 对官方 detail 原文做最小修改，返回可回传给 `update/v2` 的 JSON。
enum TravelSceneEditor {
    static let maxPeriods = 3

    static func periodJSON(_ period: TravelScenePeriod) -> CarJSON {
        let days: CarJSON = period.days.isEmpty ? .null : .array(period.days.sorted().map { .int(Int64($0)) })
        return .object([
            "appointmentSwitch": .int(Int64(period.appointmentSwitch)),
            "travelHour": .int(Int64(period.hour)),
            "travelMinutes": .int(Int64(period.minutes)),
            "travelPeriod": days
        ])
    }

    static func setPeriods(_ raw: CarJSON, periods: [TravelScenePeriod]) -> CarJSON? {
        guard var object = raw.objectValue, periods.count <= maxPeriods else { return nil }
        object["periodList"] = .array(periods.map { periodJSON($0) })
        return .object(object)
    }

    static func setFunctionEnabled(_ raw: CarJSON, functionId: String, enabled: Bool) -> CarJSON? {
        guard var object = raw.objectValue,
              var functions = object["functionArray"]?.arrayValue else { return nil }
        var found = false
        for index in functions.indices {
            guard var fn = functions[index].objectValue else { continue }
            let id = fn["functionCode"]?.stringValue ?? fn["functionId"]?.intValue.map(String.init)
            if id == functionId {
                fn["openStatus"] = .int(enabled ? 1 : 0)
                functions[index] = .object(fn)
                found = true
            }
        }
        guard found else { return nil }
        object["functionArray"] = .array(functions)
        return .object(object)
    }
}
