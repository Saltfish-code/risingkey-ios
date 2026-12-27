import SwiftUI
import UIKit

struct R7View: View {
    @ObservedObject var session: R7Session
    @Environment(\.openURL) private var openURL
    @State private var clear = false
    @State private var showNames = false


    var body: some View {
        NavigationStack {
            Form {
                if session.watch == nil { roadPanel }
                if !session.preparing && session.active == nil && session.visit.rows.last?.road != nil { results }
                Section {
                    Text("手动观察与标定").font(Design.headline)
                    Text("只观察广播，不登录、不连接车辆。官方钥匙状态无法核实时保留「状态不明」。").font(Design.body)
                    Button(session.running ? "停止观察" : "开始观察") {
                        if session.running { session.stop() } else { session.scan() }
                    }.primaryAction()
                    .disabled(session.autoRunning || session.preparing)
                    Text(session.status).font(Design.body)
                    if session.running {
                        Text(session.activityStatus).font(Design.caption).foregroundStyle(Design.secondaryText)
                        if let row = session.visit.rows.last, row.trial == .screen, row.road == nil, session.active == nil {
                            Text(row.diagnostic).font(Design.caption.monospacedDigit())
                        }
                    }
                }
                if !session.preparing && !session.autoRunning {

                ParkingPanel(session: session, parking: session.parking)
                if session.running && session.watch == nil {
                    options
                    capture
                    names
                }
                if session.running || session.hasProfile { WatchPanel(session: session) }
                }
                if session.visit.rows.last?.road == nil { results }
            }
            .navigationTitle("蓝牙工具与诊断")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var roadPanel: some View {
        Section("飞凡 R7 · 自动实测 0.15") {
            if session.autoRunning {
                Text(session.lockHint).font(Design.headline)
                Text(session.motionHint)
                Button("中断并保存") { session.finish(interrupted: true) }
            } else if session.preparing {
                Text(session.status)
                Text(session.motionHint).font(Design.caption).foregroundStyle(Design.secondaryText)
                if session.needsTarget {
                    Text("首次只选自己确认的广播名。选中后自动开始，不上传名称。").font(Design.caption).foregroundStyle(Design.secondaryText)
                    if session.candidates.isEmpty { ProgressView("正在寻找附近有名称的设备") }
                    ForEach(session.candidates.keys.sorted(by: { $0.uuidString < $1.uuidString }), id: \.self) { id in
                        Button(session.candidates[id] ?? "无名称") { session.chooseForTrial(id) }
                    }
                } else { ProgressView("准备中，请保持亮屏") }
                Button("取消准备") { session.cancelPreparation(); session.stop() }
            } else if session.active == nil {
                Button { session.quickStart() } label: {
                    Label("一键开始实测", systemImage: "figure.walk").frame(maxWidth: .infinity)
                }.primaryAction()
                Text("仅验证蓝牙。未接入实车钥匙，暂不能自动开关车门。").font(Design.caption).foregroundStyle(Design.secondaryText)
                Picker("环境", selection: $session.environment) {
                    ForEach(["地库", "另一车库", "室外", "室内自检", "未记录"], id: \.self) { Text($0).tag($0) }
                }
                Picker("携带方式", selection: $session.pocket) {
                    Text("口袋").tag(true)
                    Text("手持").tag(false)
                }.pickerStyle(.navigationLink)
                Toggle("自动记录步数和运动状态", isOn: $session.wantSteps)
                if session.wantSteps {
                    if session.motionBlocked {
                        Text("运动权限受限，仍可测蓝牙。可在系统设置的隐私与安全性 → 运动与健身中检查。").font(Design.caption).foregroundStyle(Design.secondaryText)
                        Button("打开本 App 设置") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    } else { Text(session.motionHint).font(Design.caption).foregroundStyle(Design.secondaryText) }
                }
                if session.visit.target != nil {
                    Text("目标 · " + session.label)
                    Button("记住当前目标（仅存本机标识）") { session.rememberTarget() }
                }
                if session.remembered {
                    Button("忘记已存目标并取消选择") { session.forgetTarget() }
                }
                Text("从车旁开始，按提示锁屏。回到本页后等 6 秒，后台最多记录 5 分钟。").font(Design.caption).foregroundStyle(Design.secondaryText)
            }
        }
    }

    private var options: some View {
        Section("1 · 官方钥匙状态（手动标记）") {
            Picker("状态", selection: $session.mode) {
                ForEach(KeyMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.navigationLink)
            Text("环境和携带方式在本页顶部设置").font(Design.caption).foregroundStyle(Design.secondaryText)
            Text("B 组仅在官方 App 可临时断开时测。不要解绑、删钥匙或关闭手机蓝牙。").font(Design.caption).foregroundStyle(Design.secondaryText)
            if !session.visit.skipped { Button("无法临时断开，跳过 B") { session.skipB() } }
        }.disabled(session.active != nil)
    }

    private var capture: some View {
        Section("2 · 同一侧站定后逐档点按") {
            if let trial = session.active {
                if trial == .screen {
                    Text(session.lockHint).font(Design.headline)
                } else {
                    ProgressView(value: Double(20 - session.remaining), total: 20)
                        .accessibilityHidden(true)
                    Text("\(trial.rawValue) · 保持亮屏，还剩 \(session.remaining) 秒").monospacedDigit()
                }
                Button("中断并留存记录") { session.finish(interrupted: true) }
            } else {
                Button("按服务锁屏对照（\(session.serviceCount)）") {
                    session.begin(.screen, filtered: true)
                }.disabled(!session.ready || session.serviceCount == 0)
                Text("室内排查用。先亮屏观察约 10 秒。0 表示近期未见可筛选的服务。此对照单独统计，不替代车旁锁屏往返。").font(Design.caption).foregroundStyle(Design.secondaryText)
                ForEach(Trial.allCases, id: \.self) { trial in
                    Button {
                        session.begin(trial)
                    } label: {
                        VStack(alignment: .leading, spacing: Design.small) {
                            Text(trial.rawValue)
                            Text(session.visit.usable(session.mode, trial) != nil ? "已录 · 可重测" :
                                (trial == .screen ? "约 45 秒" : "20 秒")).font(Design.caption).foregroundStyle(Design.secondaryText)
                        }
                    }.accessibilityHint("开始这一档采样").disabled(!session.ready)
                }
                Text("每组先录 0.5 米，时间允许再补 3 米、10 米和锁屏往返。").font(Design.caption).foregroundStyle(Design.secondaryText)
            }
        }
    }

    private var names: some View {
        Section("3 · 确认车辆，可在 B 组补选") {
            Text("本机目标：" + session.label)
            DisclosureGroup("附近有名称的设备（\(session.candidates.count)）", isExpanded: $showNames) {
                if session.candidates.isEmpty { Text("暂未发现有名称的设备。") }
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
            Text("无法核实就留空。同名设备可能不同，不要靠信号强弱猜。不要截图设备列表。").font(Design.caption).foregroundStyle(Design.secondaryText)
        }.disabled(session.active != nil)
    }

    private var results: some View {
        Section("4 · 现场核对与导出") {
            if let row = session.visit.rows.last, let road = row.road {
                Text("自动实测 · 单独统计").font(Design.headline)
                Picker("实际车门表现（选填）", selection: Binding(get: { road.doors }, set: { session.recordDoors($0) })) {
                    ForEach(DoorObservation.allCases, id: \.self) { item in Text(item.rawValue).tag(item) }
                }.disabled(session.active != nil || session.preparing)
                Text(road.liveSummary(row)).font(Design.caption).foregroundStyle(Design.secondaryText)
                Text("事后回放 · " + road.verdict(row)).font(Design.caption).foregroundStyle(Design.secondaryText)
                if !road.decisions.isEmpty { Text(road.decisions.joined(separator: "，")).font(Design.caption).foregroundStyle(Design.secondaryText) }
                Text(road.steps).font(Design.caption).foregroundStyle(Design.secondaryText)
                DisclosureGroup("时间线详情") { Text(road.report(row)).font(Design.caption).foregroundStyle(Design.secondaryText) }
            }
            if session.visit.rows.contains(where: { $0.road == nil }) { Text(session.visit.comparison) }
            ForEach(KeyMode.allCases, id: \.self) { mode in
                if session.visit.rows.contains(where: { $0.mode == mode && $0.road == nil }) {
                    Text("普通采样 · " + mode.rawValue + " · " + session.visit.quality(mode)).font(Design.caption).foregroundStyle(Design.secondaryText)
                    Text(session.visit.replay(mode)).font(Design.caption).foregroundStyle(Design.secondaryText)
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
            Text("仅本机保留最近一次报告。切换官方 App 时不要上划退出本应用。").font(Design.caption).foregroundStyle(Design.secondaryText)
            Button("清空工具报告和配置", role: .destructive) { clear = true }
                .disabled(session.active != nil)
                .confirmationDialog("确认清空工具报告、本机配置和停车点？引导副本请在实测页单独清除。", isPresented: $clear) {
                    Button("确认清空", role: .destructive) { session.reset() }
                }
        }
    }
}
