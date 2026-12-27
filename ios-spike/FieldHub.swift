import SwiftUI
import UIKit

struct FieldHub: View {
    @ObservedObject var session: R7Session
    @State private var secondary = SecondaryKeyGuide()
    @State private var guiding = false
    @State private var tools = false
    @AppStorage("guided.last") private var last = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.gap) {
                VStack(alignment: .leading, spacing: Design.gap) {
                    Label("车旁引导", systemImage: "figure.walk").font(Design.title).accessibilityAddTraits(.isHeader)
                    Text("从驾驶门旁开始。手持和口袋各一轮，可分步分享。只观察蓝牙，无需登录，不执行车控。")
                    Button("开始引导") { guiding = true }.primaryAction()
                        .disabled(session.running || session.preparing)
                    if session.running || session.preparing { Text("请先在蓝牙工具中结束测试并停止观察。") }
                }.panel()
                NavigationLink { SecondaryKeyScreen(guide: $secondary) } label: {
                    Text("副卡隔离调试 · 仅记录").panel()
                }
                if !last.isEmpty {
                    Text("含精确到秒的 UTC 时间和信号。").font(Design.caption).foregroundStyle(Design.secondaryText)
                    ShareLink(item: last) { Text("分享最近的引导记录").panel() }
                }
                ClearRow(name: "本机引导副本", detail: "仅清除最近的引导记录，保留工具报告。",
                         busy: false, available: !last.isEmpty) {
                    last = ""
                    return last.isEmpty
                }
                Button { tools = true } label: { Text("蓝牙工具与诊断").panel() }
            }.padding(Design.gap)
        }.navigationTitle("实测").background(Design.background)
        .fullScreenCover(isPresented: $guiding) { GuidedRound(last: $last) }
        .sheet(isPresented: $tools) {
            R7View(session: session).safeAreaInset(edge: .bottom) {
                Button("收起工具") { tools = false }.buttonStyle(TouchActionStyle())
            }
        }
    }
}

private struct GuidedRound: View {
    @StateObject private var session = R7Session(archiveDiagnostics: false)
    @Binding var last: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var guide = FieldGuide()
    @State private var confirmed = false
    @State private var preferences = false
    @State private var failure = false
    @State private var place = "地库"
    @State private var missing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Design.gap) {
                    if !confirmed { setup }
                    else if guide.stage == .done {
                        Label("两轮记录已整理", systemImage: "doc.text").font(Design.title).accessibilityAddTraits(.isHeader)
                        if let calibration = guide.calibration { Text(calibration).panel() }
                        Text("请用官方方式确认车锁，再分享记录。本次仅观察蓝牙，不能确认车锁动作。")
                    } else {
                        Text("第 \(guide.number) / 8 步 · \(guide.carry)").font(Design.headline)
                            .accessibilityLabel("共 8 步，第 \(guide.number) 步，\(guide.carry)")
                        ProgressView(value: Double(guide.number), total: 8)
                            .accessibilityHidden(true)
                        Text(guide.leg.rawValue).font(Design.title).accessibilityAddTraits(.isHeader)
                        switch guide.stage {
                        case .ready: ready
                        case .recording: recording
                        case .review: review
                        case .done: EmptyView()
                        }
                    }
                    if !guide.reports.isEmpty && guide.stage != .recording {
                        ShareLink(item: guide.export) { Text("分享本次全部记录").panel() }
                        Text("仅保留最近一次引导副本。含精确到秒的 UTC 时间和信号，不含广播名、坐标或账号。").font(Design.caption).foregroundStyle(Design.secondaryText)
                    }
                }.padding(Design.gap)
            }
            .id("\(preferences)-\(confirmed)-\(session.running)-\(guide.number)-\(guide.stage)")
            .background(Design.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if guide.stage != .recording {
                    Button("结束引导") {
                        session.stop()
                        dismiss()
                    }
                }
            }
        }
        .interactiveDismissDisabled()
        .onChange(of: guide.stage) { _, _ in failure = false }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            session.comingBack()
        }
        .onChange(of: phase) { _, value in
            session.phase(value)
            if value != .inactive { guide.phase(active: value == .active, at: Date()) }
        }
        .onChange(of: session.active) { _, trial in
            guard trial == nil, guide.stage == .recording, let row = session.visit.rows.last else { return }
            missing = session.visit.target.flatMap { row.buckets[$0]?.median } == nil || row.missingSegments
            guide.finish(row, target: session.visit.target, environment: place)
            last = guide.export
            session.guideHint = nil
        }
    }

    private func option(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).underline(selected)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(selected ? Design.accent : Design.primaryText).panel()
        }.accessibilityLabel(Text(title)).accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder private var setup: some View {
        if !preferences {
            Text("准备第一轮").font(Design.title).accessibilityAddTraits(.isHeader)
            Text("停好车，站到驾驶门旁。保持官方钥匙原状，选一条无车通行的安全路线。结束后请用官方方式确认车锁。")
            option("先手持 · 推荐", selected: !guide.pocket) { guide.choose(pocket: false) }
            option("先放口袋", selected: guide.pocket) { guide.choose(pocket: true) }
            Text("选择实际环境（默认地库）").font(Design.headline)
            ForEach(["地库","室外","另一车库"], id: \.self) { value in
                option(value, selected: place == value) { place = value }
            }
            Button("确认携带方式和环境") { preferences = true }.primaryAction()
        } else if !session.running {
            Text("官方钥匙状态").font(Design.title).accessibilityAddTraits(.isHeader)
            Text("查看官方 App 的蓝牙连接提示。无法核实时推荐保留状态不明，无需断开或解绑。")
            ForEach(KeyMode.allCases, id: \.self) { mode in
                option(mode.rawValue, selected: session.mode == mode) { session.mode = mode }
            }
            Button("确认，查找车辆") { session.scan() }.primaryAction()
            Button("返回选择携带方式") { preferences = false }.buttonStyle(TouchActionStyle())
        } else {
            Text("确认自己的车辆").font(Design.title).accessibilityAddTraits(.isHeader)
            Text("只选已核实的蓝牙名称。可与官方钥匙页面的设备名核对，无法确认就结束引导，勿猜选。")
            if !session.ready {
                ProgressView("等待蓝牙开启和授权")
                Text("请在系统设置中开启蓝牙，并在隐私与安全性 → 蓝牙中允许本应用，返回后可重试。")
            } else {
                if session.candidates.isEmpty { ProgressView("靠近车辆等待约 15 秒，仍为空请点「返回设置并重试」") }
                ForEach(session.candidates.keys.sorted(by: { $0.uuidString < $1.uuidString }), id: \.self) { id in
                    let name = session.candidates[id] ?? ""
                    let duplicate = session.candidates.values.filter { $0 == name }.count > 1
                    Button {
                        session.select(id)
                        confirmed = true
                    } label: { Text(name + (duplicate ? " · 重名，请结束引导，待能区分车辆时再开始" : "")).panel() }
                        .disabled(duplicate).privacySensitive()
                }
            }
            Button("返回设置并重试") { session.stop() }.buttonStyle(TouchActionStyle())
        }
    }

    @ViewBuilder private var ready: some View {
        if guide.number == 5 {
            Text("第二轮改为" + guide.carry + "。回到第一轮的站位，保持朝向和官方钥匙状态一致。")
        }
        Text(guide.leg.instruction).font(Design.title).panel()
        if guide.pocket {
            Text(guide.leg == .near ? "点开始后立即放入口袋，不锁屏。静止 20 秒后再取出，后续各步使用同一侧口袋，手机朝向不变。" : "锁屏后放入同一口袋，到时间再取出。")
        } else { Text("全程自然手持，保持手机朝向一致。") }
        if guide.leg != .near { Text("亮屏等 6 秒，看到提示再锁屏。若无倒计时，约等一分钟再回来。返回后保持亮屏 6 秒。") }
        if failure || !session.ready { Text("未开始。请开启蓝牙、回到前台后点下方重试。") }
        Button(failure ? "重新开始" : "开始本步") {
            session.pocket = guide.pocket
            session.environment = place
            session.guideHint = guide.leg.mark.map { "倒计时结束后解锁，点「" + $0 + "」" } ?? "原地不动，结束后解锁返回"
            session.begin(guide.leg == .near ? .near : .screen)
            failure = session.active == nil
            if !failure { guide.start(Date()) } else { session.guideHint = nil }
        }.primaryAction()
    }

    @ViewBuilder private var recording: some View {
        markButton
        TimelineView(.periodic(from: guide.started, by: 1)) { tick in
            let seconds = guide.remaining(tick.date)
            VStack(alignment: .leading, spacing: Design.gap) {
                Text("\(seconds) 秒").font(Design.title).monospacedDigit()
                    .accessibilityLabel("还剩 \(seconds) 秒")
                ProgressView(value: Double(seconds), total: guide.leg == .near ? 20 : (guide.background != nil && guide.returned == nil ? 45 : 6))
                    .accessibilityHidden(true)
                Text(guide.leg == .near ? "保持亮屏，原地不动" :
                        guide.returned != nil ? "保持亮屏，正在复核" :
                        seconds == 0 ? "现在按侧键锁屏" : "保持亮屏，先别锁屏").font(Design.title).accessibilityAddTraits(.isHeader)
                if guide.returned == nil {
                    Text(guide.leg.instruction).font(Design.body)
                }
            }.panel()
        }
        Button("中断本步并保留数据", role: .destructive) { session.finish(interrupted: true) }.dangerAction()
    }

    @ViewBuilder private var markButton: some View {
        if let title = guide.leg.mark, guide.returned != nil, guide.issue == nil {
            if guide.marked == nil {
                Button(title) {
                    guide.mark(Date())
                    if guide.stage == .review { last = guide.export }
                }.primaryAction()
            } else { Label("点按时间已记录", systemImage: "clock") }
        }
    }

    @ViewBuilder private var review: some View {
        markButton
        if let issue = guide.issue { Text(issue).font(Design.title).panel() }
        else {
            if guide.leg == .near, let calibration = guide.calibration {
                Text(calibration).font(Design.headline)
                Text("仅供比较，不会自动调整阈值。若站位或携带方式有变，请重试本步。")
            }
            Text(missing ? "目标读数不足或有空窗。记录已保留，可核对蓝牙后重试，也可继续对照。" : "本步数据已记录，车锁状态待验证。").panel()
            if !guide.canAdvance {
                Text("若已到位，请点上方按钮记录时间。若未到位，请重试本步。").font(Design.headline)
            }
            if guide.canAdvance {
                Button(guide.number == 8 ? "整理两轮记录" : guide.number == 4 ? "改为" + guide.nextCarry + "，开始第二轮" : "下一步") {
                    guide.advance()
                }.primaryAction()
            }
        }
        Button("重试本步") { guide.retry() }.buttonStyle(TouchActionStyle())
        if guide.number == 1 {
            Button("重新选择车辆") {
                confirmed = false
                let carry = guide.pocket
                guide = FieldGuide()
                guide.choose(pocket: carry)
                session.select(nil)
            }.buttonStyle(TouchActionStyle())
        }
    }
}
