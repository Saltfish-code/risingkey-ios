import Foundation

/// 0.83：按原厂 UAES SDK（DigitalKeyService.b.onSensorChanged）的 03/01 移动终端状态上报规则：
/// 原厂 Android SDK 在服务内注册线性加速度传感器（已去重力，m/s²），每 5 秒最多发送一次：
/// 三轴绝对值向下取整都为 0（均 < 1 m/s²）→ APP_STOP_MOVE(04)，否则 → APP_MOVE(05)。
/// 仅在车端认证成功且已连接时由上层发送；这里只做纯状态判定，不接触传感器或蓝牙。
struct AppStatusPolicy {
    enum Status: String, Equatable {
        case stopMove = "04"
        case move = "05"
    }

    static let reportInterval: TimeInterval = 5
    static let gravity: Double = 9.80665

    /// 输入为 CoreMotion 的 userAcceleration（单位 g，已去重力），换算为 m/s² 后按原厂取整规则判断。
    static func status(userAccelerationX x: Double, y: Double, z: Double) -> Status {
        guard x.isFinite, y.isFinite, z.isFinite else { return .stopMove }
        let ax = abs(x) * gravity
        let ay = abs(y) * gravity
        let az = abs(z) * gravity
        if floor(ax) == 0 && floor(ay) == 0 && floor(az) == 0 { return .stopMove }
        return .move
    }

    /// 距离上次上报是否已满 5 秒；last 为 nil 表示可以立即上报。
    static func due(now: TimeInterval, last: TimeInterval?) -> Bool {
        guard let last else { return true }
        return now - last >= reportInterval
    }
}
