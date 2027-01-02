import Foundation

/// 从 `cvcc/controlDetail/vcResult` 的 `data` 中提取的可核对摘要。
/// 字段对应 `CommandResultResponse / CommandState / CState`（`reverse/extra/models`）。
struct CommandResultSummary: Equatable {
    let clientIdMatches: Bool
    let eventIdMatches: Bool
    let controlState: Int?
    let controlMessage: String?
    let controlExtendMessage: String?
    let identify: String?
    let identifyCode: Int?
    let isOnlineState: Int?
    let constraintState: Int?
    let unionStates: [Int]

    /// 是否有可用的 `controlResult` 对象（空对象不算）。
    var hasControlResult: Bool {
        controlState != nil || controlMessage != nil || controlExtendMessage != nil
    }

    /// 给界面和探测记录用的脱敏短句。
    var displaySummary: String {
        var parts: [String] = []
        if let controlState { parts.append("controlResult.state=\(controlState)") }
        if let identifyCode { parts.append("identifyCode=\(identifyCode)") }
        if let isOnlineState { parts.append("isOnline.state=\(isOnlineState)") }
        if let constraintState { parts.append("constraint.state=\(constraintState)") }
        if !unionStates.isEmpty { parts.append("unionStates=\(unionStates.map(String.init).joined(separator: ","))") }
        if let controlMessage, !controlMessage.isEmpty { parts.append("消息=\(controlMessage)") }
        return parts.isEmpty ? "回执无状态字段" : parts.joined(separator: " · ")
    }
}

enum CommandResultParser {
    /// 解析 `data`（或已解包的 data 对象）。`clientId` / `eventId` 必须与请求一致才算对应回执。
    static func summarize(data: CarJSON, clientId: String, eventId: String) -> CommandResultSummary? {
        guard let object = data.objectValue else { return nil }
        let returnedClient = object["clientId"]?.stringValue
        let returnedEvent = object["eventId"]?.receiptEventIdText
        let status = object["status"]?.objectValue
        let control = status?["controlResult"]?.objectValue
        let isOnline = status?["isOnline"]?.objectValue
        let constraint = status?["constraint"]?.objectValue
        let unionStates = (object["unionStates"]?.arrayValue ?? []).compactMap { $0.intValue.map { Int($0) } }
        return CommandResultSummary(
            clientIdMatches: returnedClient == clientId,
            eventIdMatches: returnedEvent == eventId,
            controlState: control?["state"]?.intValue.map { Int($0) },
            controlMessage: control?["message"]?.stringValue.map { CarTextScrub.scrubbed($0) },
            controlExtendMessage: control?["extendMessage"]?.stringValue.map { CarTextScrub.scrubbed($0) },
            identify: status?["identify"]?.stringValue,
            identifyCode: status?["identifyCode"]?.intValue.map { Int($0) },
            isOnlineState: isOnline?["state"]?.intValue.map { Int($0) },
            constraintState: constraint?["state"]?.intValue.map { Int($0) },
            unionStates: unionStates)
    }
}

/// 结果码到指令结果的保守分类。成功/失败码表在真机确认前为空：
/// 任何有 `controlResult` 的未知码一律归为 `unknown`，由界面转人工复核；不猜成功。
struct CommandResultClassifier: Equatable {
    /// `controlResult.state` 中表示执行成功的码。
    var successStates: Set<Int> = []
    /// `controlResult.state` 中表示明确失败的码（附带失败文案）。
    var failureStates: Set<Int> = []
    /// `identifyCode` 表示「指令仍在处理中/等待中」的码。
    var pendingIdentifyCodes: Set<Int> = []

    func classify(_ summary: CommandResultSummary) -> CommandRunPolicy.Outcome {
        guard summary.clientIdMatches, summary.eventIdMatches else {
            return .unknown(detail: "回执与请求不匹配")
        }
        if let identifyCode = summary.identifyCode, pendingIdentifyCodes.contains(identifyCode) {
            return .pending
        }
        guard let state = summary.controlState else {
            // 没有 controlResult 时可能是车辆还没响应；由调用方继续轮询直到超时。
            return summary.identifyCode == nil ? .pending : .unknown(detail: summary.displaySummary)
        }
        if successStates.contains(state) {
            return .confirmed(detail: summary.displaySummary)
        }
        if failureStates.contains(state) {
            return .failed(CarCommandError(code: "COMMAND_REJECTED",
                                           message: summary.controlMessage?.isEmpty == false ? summary.controlMessage! : "车辆未执行该指令",
                                           retryable: false))
        }
        return .unknown(detail: summary.displaySummary)
    }
}
