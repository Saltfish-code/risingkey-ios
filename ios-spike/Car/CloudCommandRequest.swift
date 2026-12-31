import Foundation

/// 云端指令提交体：`CommandRequest{application, clientId, needSendMsg, timestamp}`，
/// 字段来自 `reverse/extra/models/CommandRequest.java`。纯 Foundation，供离线测试与网络层共用。
struct CloudCommandRequest: Equatable {
    let commandType: String
    let application: [String: CarJSON]
    let clientId: String
    let needSendMsg: Int
    let timestampMs: Int64

    func body() -> CarJSON? {
        guard !commandType.isEmpty,
              !application.isEmpty,
              !clientId.isEmpty,
              clientId.rangeOfCharacter(from: .whitespacesAndNewlines.union(.controlCharacters)) == nil,
              timestampMs > 0 else { return nil }
        return .object([
            "application": .object(application),
            "clientId": .string(clientId),
            "needSendMsg": .int(Int64(needSendMsg)),
            "timestamp": .int(timestampMs)
        ])
    }

    /// 只用于日志和探测记录的摘要，不含 clientId。
    var summary: String {
        "\(commandType) \(CarJSON.object(application).scalarSummary)"
    }
}
