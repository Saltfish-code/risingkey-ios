import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// 0.83 原厂 03/01 状态判定回归：合成加速度，不接触传感器或车辆。
var checks = 0
func check(_ ok: Bool, _ message: String) {
    checks += 1
    if !ok {
        print("APPSTATUS CHECK FAILED: \(message)")
        exit(1)
    }
}

let g = AppStatusPolicy.gravity
// 静止（去重力后接近 0）→ APP_STOP_MOVE(04)
check(AppStatusPolicy.status(userAccelerationX: 0, y: 0, z: 0) == .stopMove, "zero acceleration is stop")
check(AppStatusPolicy.status(userAccelerationX: 0.05 / g, y: -0.08 / g, z: 0.02 / g) == .stopMove, "below 1 m/s^2 is stop")
check(AppStatusPolicy.status(userAccelerationX: 0, y: 0.99 / g, z: -0.99 / g) == .stopMove, "all axes under 1 m/s^2 is stop")
// 任一轴绝对值 >= 1 m/s² → APP_MOVE(05)（原厂 floor(abs(axis)) != 0）
check(AppStatusPolicy.status(userAccelerationX: 1.0 / g, y: 0, z: 0) == .move, "1 m/s^2 on x is move")
check(AppStatusPolicy.status(userAccelerationX: 0, y: -1.2 / g, z: 0) == .move, "1.2 m/s^2 on y is move")
check(AppStatusPolicy.status(userAccelerationX: 0, y: 0, z: 0.5 / g) == .stopMove, "0.5 m/s^2 on z is stop")
check(AppStatusPolicy.status(userAccelerationX: .nan, y: 0, z: 0) == .stopMove, "non-finite is stop")
// 协议状态码与原厂 Constants.CMD_NOTIFY_APP_STATUS 一致
check(AppStatusPolicy.Status.move.rawValue == "05", "move status is 05")
check(AppStatusPolicy.Status.stopMove.rawValue == "04", "stop status is 04")
// 5 秒节流
check(AppStatusPolicy.due(now: 100, last: nil), "first report is due")
check(!AppStatusPolicy.due(now: 100, last: 99.9), "not due within 5s")
check(AppStatusPolicy.due(now: 105, last: 100), "due at 5s")
check(!AppStatusPolicy.due(now: 104.99, last: 100), "not due before 5s")
check(AppStatusPolicy.reportInterval == 5, "report interval matches SDK default")

print("AppStatusChecks OK: \(checks) checks")
