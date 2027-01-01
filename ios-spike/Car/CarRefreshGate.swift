import Foundation

/// 车况刷新代次门：每次刷新生成一个新 token，只有最新 token 可以写入快照/错误/loading。
/// 按车辆标识 + 请求序号区分，旧请求的成功、失败和取消结果都必须丢弃。
struct CarRefreshGate: Equatable {
    struct Token: Equatable {
        let vehicleKey: String
        let sequence: Int
    }

    private(set) var active: Token?
    private(set) var isLoading = false
    private var sequence = 0

    mutating func begin(vehicleKey: String, showSpinner: Bool) -> Token {
        sequence += 1
        let token = Token(vehicleKey: vehicleKey, sequence: sequence)
        active = token
        isLoading = showSpinner
        return token
    }

    func isCurrent(_ token: Token) -> Bool { active == token }

    /// 返回 true 表示该 token 仍是当前最新请求，且本次已结束（loading 归零）。
    @discardableResult
    mutating func finish(_ token: Token) -> Bool {
        guard active == token else { return false }
        active = nil
        isLoading = false
        return true
    }

    mutating func reset() {
        active = nil
        isLoading = false
    }
}
