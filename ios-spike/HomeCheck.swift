import SwiftUI
import CoreBluetooth
import CoreMotion
import CoreLocation
import ActivityKit

struct HomeCheck: View {
    let owner: Bool
    let provider: Bool
    @Environment(\.openURL) private var openURL
    @State private var report = ""
    @State private var showing = false

    var body: some View {
        Section(content: {
            Button {
                report = inspect()
                showing = true
            } label: {
                Label("检查本机与钥匙接入", systemImage: "checkmark.circle")
                    .frame(maxWidth: .infinity, minHeight: Design.target, alignment: .leading)
                    .contentShape(Rectangle())
            }.sheet(isPresented: $showing) {
                NavigationStack {
                    List {
                        Section("本机检查 · 不扫描、不登录") {
                            Text(report).font(Design.body).lineSpacing(Design.compact)
                            Button("打开系统设置") {
                                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                            }
                            Button("重新检查") { report = inspect() }
                            ShareLink(item: report) { Text("分享检查摘要") }
                        }

                    }.navigationTitle("接入检查")
                    .toolbar { Button("完成") { showing = false } }
                }
            }
        }, header: {
            Text("在家检查")
        }, footer: {
            Text("无需提供手机号、验证码、车架号或车辆位置。")
        })
    }

    private func inspect() -> String {
        let ble: String
        switch CBManager.authorization {
        case .allowedAlways: ble = "已授权（不代表蓝牙已开启）"
        case .notDetermined: ble = "尚未询问"
        default: ble = "未获授权"
        }
        let steps: String
        switch CMPedometer.authorizationStatus() {
        case .authorized: steps = "已授权"
        case .notDetermined: steps = "尚未询问"
        default: steps = "未获授权"
        }
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "未知"
        return ["无感验证 \(version) · iOS " + UIDevice.current.systemVersion,
                "蓝牙权限 · " + ble,
                "蓝牙后台声明 · " + (modes.contains("bluetooth-central") ? "有" : "缺失"),
                "计步 · " + (CMPedometer.isStepCountingAvailable() ? steps : "本机不可用"),
                "实时活动 · " + (ActivityAuthorizationInfo().areActivitiesEnabled ? "允许" : "关闭"),
                "低电量模式 · " + (ProcessInfo.processInfo.isLowPowerModeEnabled ? "开启" : "关闭"),
                "车主授权服务 · " + (owner ? "已配置，待验证" : "缺服务"),
                "数字钥匙 · " + (provider ? "已配置，待验证" : "缺服务"),
                "没有读取车锁状态，不能据此确认落锁。"].joined(separator: "\n")
    }
}
