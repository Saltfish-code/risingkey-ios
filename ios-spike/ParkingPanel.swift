import SwiftUI

struct ParkingPanel: View {
    @ObservedObject var session: R7Session
    @ObservedObject var parking: ParkingLocation
    @State private var erase = false
    @State private var walk = false
    @State private var replace = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section("定位与蓝牙 · 可选") {
            Text("定位权限 · " + parking.permission).font(Design.body)
            Text(parking.detail).font(Design.caption).foregroundStyle(Design.secondaryText)
            if !parking.authorized {
                Button("申请使用期间定位") { parking.requestAccess() }
                Text("不开定位也能按原流程测蓝牙。坐标不进入报告。").font(Design.caption).foregroundStyle(Design.secondaryText)
            }
            if session.running && session.active == nil && !session.suspended {
                if parking.authorized && !parking.enabled && session.watch == nil {
                    Button("步行联测 · 无需停车点") { walk = true }
                        .disabled(!session.ready || parking.locating)
                        .confirmationDialog("开始本次步行定位与蓝牙对照？", isPresented: $walk) {
                            Button("开始联测") { session.startPaired() }
                        } message: {
                            Text("记录定位质量和蓝牙次数。保持亮屏 6 秒再锁屏步行，解锁返回或满 5 分钟停止本次定位。")
                        }
                }
                if parking.authorized && !parking.enabled {
                    Button(parking.hasPoint ? "更新停车点" : "保存当前位置为停车点") {
                        if parking.hasPoint { replace = true } else { parking.capture() }
                    }
                    .disabled(parking.locating || !parking.precise)
                    .confirmationDialog("覆盖本机停车点？", isPresented: $replace) {
                        Button("更新停车点") { parking.capture() }
                    }
                    if parking.hasPoint && !parking.always {
                        Button("申请始终定位以使用围栏") { parking.requestAccess() }
                    }
                }
                if parking.hasPoint && parking.always && parking.precise {
                    Button(parking.enabled ? "关闭停车围栏" : "启用停车围栏 · 150 米") {
                        session.toggleFence()
                    }.disabled(parking.locating)
                    Text("同时监听显著位置变化。区外合并广播，进入时重新请求扫描。停止观察会关闭围栏。").font(Design.caption).foregroundStyle(Design.secondaryText)
                }
            } else if !session.running {
                Text("点开始观察后可联测或记录停车点。").font(Design.caption).foregroundStyle(Design.secondaryText)
            }
            if parking.walking {
                Text(session.lockHint).font(Design.headline)
                Button("停止步行联测") { session.finish(interrupted: true) }
            }
            if !session.geoEvent.isEmpty { Text(session.geoEvent).font(Design.caption).foregroundStyle(Design.secondaryText) }
            if !parking.always || !parking.precise {
                Button("打开系统设置查看定位") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }.disabled(session.active != nil)
                Text("停车点需要精确位置。若系统未再询问，可在本 App 的设置中查看授权。").font(Design.caption).foregroundStyle(Design.secondaryText)
            }
            if parking.hasPoint {
                Button("删除本机停车点", role: .destructive) { erase = true }
                    .disabled(session.active != nil || parking.locating || session.suspended)
                    .confirmationDialog("关闭围栏并删除停车点？", isPresented: $erase) {
                        Button("删除", role: .destructive) {
                            if parking.enabled { session.toggleFence() }
                            parking.erase()
                        }
                    }
            }
        }
    }
}
