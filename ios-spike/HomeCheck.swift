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
        Section("在家检查") {
            Button {
                report = inspect()
                showing = true
            } label: {
                Label("检查本机与钥匙接入", systemImage: "checklist")
            }.sheet(isPresented: $showing) {
                NavigationStack {
                    List {
                        Section("本机检查 · 不扫描、不登录") {
                            Text(report).font(.callout).lineSpacing(5)
                            Button("打开系统设置") {
                                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                            }
                            Button("重新检查") { report = inspect() }
                            ShareLink(item: report) { Label("分享检查摘要", systemImage: "square.and.arrow.up") }
                        }
                        Section("厂商支持") {
                            Text("请确认 2024 款飞凡 R7 进阶版在 iPhone 17 上的蓝牙近车解锁和离车上锁兼容性。车机两项已开，触碰可解锁，靠近未弹出。请核对当前版本的启用条件、手机钥匙配置与可用的车主授权接入方式。")
                                .textSelection(.enabled)
                            Link("上汽车主手册入口", destination: URL(string: "https://www.roewe.com.cn/manual/")!)
                        }
                    }.navigationTitle("接入检查")
                    .toolbar { Button("完成") { showing = false } }
                }
            }
        } footer: {
            Text("无需提供手机号、验证码、车架号或车辆位置。")
        }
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
                "授权登录与短信 · " + (owner ? "已配置，待验证" : "缺服务"),
                "数字钥匙 · " + (provider ? "已配置，待验证" : "缺服务"),
                "没有读取车锁状态，不能据此确认落锁。"].joined(separator: "\n")
    }
}
