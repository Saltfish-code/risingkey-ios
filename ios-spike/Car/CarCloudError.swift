import Foundation

enum CarCloudError: Error, Equatable {
    case invalidURL
    case transport(String)
    case http(Int)
    case tokenExpired
    case business(code: Int, message: String)
    case malformed(String)

    /// 界面直接显示的安全短句，不含服务端原始长文本或标识。
    var userMessage: String {
        switch self {
        case .invalidURL: return "接口地址无效"
        case .transport: return "网络连接失败"
        case .http(let code): return "服务暂时不可用（HTTP \(code)）"
        case .tokenExpired: return "登录已过期，请重新登录"
        case .business(_, let message): return message.isEmpty ? "服务返回失败" : message
        case .malformed: return "服务返回格式异常"
        }
    }

    var isTokenExpired: Bool { self == .tokenExpired }
}
