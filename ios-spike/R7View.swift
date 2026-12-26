import SwiftUI
import UIKit

struct R7View: View {
    @Environment(\.scenePhase) private var phase
    @StateObject private var session = R7Session()
    @State private var clear = false
    @State private var showNames = false
    @Binding var advanced: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("2024 款飞凡 R7 · 无感验证 0.12").font(.headline)
                    Text("只观察广播，不登录、不连接车辆。官方钥匙状态无法核实时保留「状态不明」。").font(.subheadline)
                    Button(session.running ? "停止观察" : "开始观察") {
                        if session.running { session.stop() } else { session.scan() }
                    }.buttonStyle(.borderedProminent)
                    .disabled(session.autoRunning)
                    Text(session.status).font(.subheadline)
                    if session.running {
                        Text(session.activityStatus).font(.caption)
                        if let row = session.visit.rows.last, row.trial == .screen, row.road == nil, session.active == nil {
                            Text(row.diagnostic).font(.caption.monospacedDigit())
                        }
                    }
                }
                if session.running && session.watch == nil { roadPanel }
                ParkingPanel(session: session, parking: session.parking)
                if session.running && session.watch == nil && !session.autoRunning {
                    options
                    capture
                    names
                }
                if session.running || session.hasProfile { WatchPanel(session: session) }
                results
                if !session.running {
                    Section {
                        Button("高级验证（单独使用）") { advanced = true }
                    } footer: {
                        Text("首次测试不需要进入。高级模式包含未验证的手动报文入口。")
                    }
                }
            }
            .navigationTitle("蓝牙共存测试")
            .navigationBarTitleDisplayMode(.inline)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                session.comingBack()
            }
            .onChange(of: phase) { _, value in session.phase(value) }
        }
    }

    private var roadPanel: some View {
        Section("一键实测 · 只模拟，不开关车门") {
            if session.autoRunning {
                Text(session.lockHint).font(.headline)
                Button("中断并保存") { session.finish(interrupted: true) }
            } else if session.active == nil {
                if session.visit.target == nil {
                    Text("首次请到下方第 3 项，按你认识的广播名确认车辆。")
                } else {
                    Text("目标 · " + session.label)
                    if session.remembered {
                        Button("忘记已存目标并取消选择") { session.forgetTarget() }
                    }
                    Button("记住当前目标（仅存本机蓝牙标识）") { session.rememberTarget() }
                    if session.movement {
                        Button("关闭本次运动记录") { session.movement = false; session.motionHint = "运动记录已关闭" }
                    } else {
                        Button("允许本次记录步数和运动状态") { session.allowMotion() }
                    }
                    Text(session.motionHint).font(.caption)
                    Text(session.serviceCount > 0 ? "将优先用目标服务扫描" : "近期未见目标服务，将用全量扫描")
                    Button("开始自动实测") { session.runRoad() }
                        .buttonStyle(.borderedProminent).disabled(!session.ready)
                    Text("从车旁开始。提示后锁屏，走远再返回，回到本页等 6 秒。最多记录后台前 5 分钟。").font(.footnote)
                }
            }
        }
    }

    private var options: some View {
        Section("1 · 官方钥匙状态（手动标记）") {
            Picker("状态", selection: $session.mode) {
                ForEach(KeyMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.segmented)
            Picker("环境", selection: $session.environment) {
                ForEach(["未记录", "地库", "室外", "室内自检"], id: \.self) { Text($0).tag($0) }
            }
            Toggle("手机放口袋（关闭表示手持）", isOn: $session.pocket)
            Text("B 组仅在官方 App 可临时断开时测。不要解绑、删钥匙或关闭手机蓝牙。").font(.caption)
            if !session.visit.skipped { Button("无法临时断开，跳过 B") { session.skipB() } }
        }.disabled(session.active != nil)
    }

    private var capture: some View {
        Section("2 · 同一侧站定后逐档点按") {
            if let trial = session.active {
                if trial == .screen {
                    Text(session.lockHint).font(.headline)
                } else {
                    ProgressView(value: Double(20 - session.remaining), total: 20)
                    Text("\(trial.rawValue) · 保持亮屏，还剩 \(session.remaining) 秒").monospacedDigit()
                }
                Button("中断并留存记录") { session.finish(interrupted: true) }
            } else {
                Button("按服务锁屏对照（\(session.serviceCount)）") {
                    session.begin(.screen, filtered: true)
                }.disabled(!session.ready || session.serviceCount == 0)
                Text("室内排查用。先亮屏观察约 10 秒。0 表示近期未见可筛选的服务。此对照单独统计，不替代车旁锁屏往返。").font(.caption)
                ForEach(Trial.allCases, id: \.self) { trial in
                    Button {
                        session.begin(trial)
                    } label: {
                        HStack {
                            Text(trial.rawValue)
                            Spacer()
                            Text(session.visit.usable(session.mode, trial) != nil ? "已录 · 可重测" :
                                (trial == .screen ? "约 45 秒" : "20 秒")).font(.caption)
                        }
                    }.disabled(!session.ready)
                }
                Text("每组先录 0.5 米，时间允许再补 3 米、10 米和锁屏往返。").font(.caption)
            }
        }
    }

    private var names: some View {
        Section("3 · 确认车辆，可在 B 组补选") {
            Text("本机目标：" + session.label).lineLimit(2)
            DisclosureGroup("附近有名称的设备（\(session.candidates.count)）", isExpanded: $showNames) {
                ForEach(session.candidates.keys.sorted(by: { $0.uuidString < $1.uuidString }), id: \.self) { id in
                    Button {
                        session.select(id)
                        showNames = false
                    } label: {
                        Text(session.candidates[id] ?? "无名称")
                    }
                }
                Button("取消选择") { session.select(nil) }
            }
            Text("无法核实就留空。同名设备可能不同，不要靠信号强弱猜。不要截图设备列表。").font(.caption)
        }.disabled(session.active != nil)
    }

    private var results: some View {
        Section("4 · 现场核对与导出") {
            if let row = session.visit.rows.last, let road = row.road {
                Text("自动实测 · 单独统计").font(.headline)
                Text(road.report(row)).font(.footnote)
            }
            Text(session.visit.comparison)
            ForEach(KeyMode.allCases, id: \.self) { mode in
                if session.visit.rows.contains(where: { $0.mode == mode && $0.road == nil }) {
                    Text("普通采样 · " + mode.rawValue + " · " + session.visit.quality(mode)).font(.footnote)
                    Text(session.visit.replay(mode)).font(.caption)
                }
            }
            if !session.visit.rows.isEmpty || session.monitored || session.geoRecorded {
                DisclosureGroup("全部记录（\(session.visit.rows.count)）") {
                    ForEach(Array(session.visit.rows.enumerated()), id: \.offset) { entry in
                        let row = entry.element
                        let prefix = row.trial == .screen ? row.strategy + " · " : ""
                        Text(prefix + row.summary(row.road?.target ?? session.visit.target))
                    }
                }
                ShareLink(item: session.report) { Label("分享合并报告", systemImage: "square.and.arrow.up") }
                    .disabled(session.active != nil)
            } else if !session.saved.isEmpty {
                ShareLink(item: session.saved) { Text("分享上次自动保存的报告") }
            }
            Text("仅本机保留最近一次报告。切换官方 App 时不要上划退出本应用。").font(.caption)
            Button("清空全部报告和配置", role: .destructive) { clear = true }
                .disabled(session.active != nil)
                .confirmationDialog("确认清空报告、本机配置和停车点？", isPresented: $clear) {
                    Button("确认清空", role: .destructive) { session.reset() }
                }
        }
    }
}
