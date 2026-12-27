import SwiftUI

struct WatchPanel: View {
    @ObservedObject var session: R7Session

    var body: some View {
        Section("近车趋势 · 仅观察") {
            if let watch = session.watch {
                VStack(alignment: .leading, spacing: Design.small) {
                    Label(watch.zone, systemImage: session.suspended ? "pause.circle.fill" : "car.side")
                        .font(Design.headline)
                    if let signal = watch.lastSignal {
                        Text("\(signal) dBm").monospacedDigit()
                    }
                }
                Text(session.watchEvent).font(Design.body)
                Text(session.watchLine).font(Design.caption).foregroundStyle(Design.secondaryText)
                Picker("保护状态", selection: Binding(get: { watch.hold }, set: { session.hold($0) })) {
                    ForEach(Watch.Hold.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Text("车内、常驻区和暂停均由你选择，立即停止扫描。恢复请选择正常。").font(Design.caption).foregroundStyle(Design.secondaryText)
                Toggle("合并重复广播", isOn: Binding(get: { session.lowTraffic }, set: { session.changeTraffic($0) }))
                    .disabled(session.suspended)
                Text("合并可减少回调，可能无法持续判断远近。实测时请保持关闭。").font(Design.caption).foregroundStyle(Design.secondaryText)
                Button("保存此目标和阈值到本机") { session.rememberWatch() }
                Button("结束持续观察并停止扫描") { session.stop() }
            } else if session.running {
                Button("开始连续观察") { session.beginWatch() }.disabled(!session.eligible)
                Text("可选。先核实目标并完成同组 0.5 米、3 米采样，两档中位数需相差至少 6 dB。无须连接车辆。")
                    .font(Design.caption).foregroundStyle(Design.secondaryText)
            } else if session.hasProfile {
                Button("使用已保存配置继续观察") { session.resumeProfile() }
                Text("仅恢复信号判断，请确保官方钥匙状态与上次标定一致。").font(Design.caption).foregroundStyle(Design.secondaryText)
            }
            if session.hasProfile {
                Button("忘记保存的配置", role: .destructive) { session.forgetWatch() }
            }
        }
    }
}
