import Foundation
import LocalAuthentication

/// D5-14：高风险车控动作前的本机身份验证（Face ID / Touch ID，失败可回退设备密码）。
enum BiometricGuard {
    static func authorize(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        let policy = LAPolicy.deviceOwnerAuthentication
        guard context.canEvaluatePolicy(policy, error: &error) else { return false }
        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(policy, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
