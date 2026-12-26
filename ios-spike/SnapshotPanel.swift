import SwiftUI
import UniformTypeIdentifiers

struct GarageRoot: View {
    @StateObject private var session = R7Session()
    @StateObject private var model = PresenceModel()
    @Environment(\.scenePhase) private var phase
    fileprivate enum Tab: Hashable { case home, controls, field, account }
    @AppStorage("garage.guideSeen") private var guideSeen = false
    @State private var showingGuide = false
    @State private var tab: Tab = .home
    @State private var confirmingForget = false
    @State private var advanced = false
    @State private var login = false
    @State private var snapshot: VehicleSnapshot?
    @State private var details: GarageData?
    @State private var example = false
    @State private var importing = false
    @State private var failed = false
    @State private var loaded = Date()
    @State private var section = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                ScrollView {
                    VStack(spacing: Design.gap) {
                        observationCard
                        nextCard
                        VehicleHero(snapshot: snapshot, doors: details?.door?.values, sourceTitle: sourceTitle)
                        if snapshot == nil {
                            EmptyStateView(icon: "doc", title: "尚未载入记录", detail: "导入单车脱敏 JSON，或在车况文件中查看虚构示例。")
                            importButton.primaryAction()
                        }
                        NavigationLink { statusPage } label: { entry("车况文件", "doc") }
                        NavigationLink { journeys } label: { entry("行程与充电", "chart.bar") }
                    }.padding(Design.gap)
                }.background(Design.background).navigationTitle("飞凡 R7")
            }.tabItem { Label("首页", systemImage: "house.fill") }.tag(Tab.home)
            LocalControls().tabItem { Label("车控", systemImage: "slider.horizontal.3") }.tag(Tab.controls)
            FieldHub(session: session).tabItem { Label("实测", systemImage: "figure.walk") }.tag(Tab.field)
            NavigationStack {
                List {
                    Section("账号") {
                        Button { login = true } label: {
                            Text(model.stage == .ready ? "管理短信登录" : "短信登录 · 获取验证码")
                                .frame(minHeight: Design.target)
                        }
                    }
                    AccountPanel(access: session.ownerAccess)
                    keySection
                    settingsSection
                    HomeCheck(owner: session.ownerAvailable, provider: session.providerInstalled)
                    Section("高级") {
                        Button("接口与蓝牙诊断 · 手动报文") { advanced = true }
                            .disabled(session.running || session.preparing)
                        if session.preparing {
                            Text("请先在实测的蓝牙工具中取消准备并停止观察。")
                        } else if session.running { Text("请先在实测中停止观察。") }
                    }
                }.scrollContentBackground(.hidden).background(Design.background)
                .navigationTitle("我的")
            }.tabItem { Label("我的", systemImage: "person.fill") }.tag(Tab.account)
        }
        .onAppear { if !guideSeen { showingGuide = true } }
        .fullScreenCover(isPresented: $showingGuide) {
            FirstUseGuide(session: session, model: model, access: session.ownerAccess) { destination in
                guideSeen = true
                showingGuide = false
                if let destination { tab = destination }
            }
        }
        .fullScreenCover(isPresented: $advanced) { AdvancedView(model: model, accountOnly: false) }
        .sheet(isPresented: $login) { AdvancedView(model: model, accountOnly: true) }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            session.comingBack()
        }
        .onChange(of: phase) { _, value in
            session.phase(value)
            if advanced { model.recordPhase(value) }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { selection in
            do {
                let url = try selection.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let data = try handle.read(upToCount: 65537) ?? Data()
                try load(data, demo: false)
            } catch { failed = true }
        }
        .alert("未载入新数据", isPresented: $failed) {
            Button("知道了", role: .cancel) {}
        } message: { Text("原有显示保持不变。请使用单车脱敏 JSON，最大 64 KB。") }
    }

    private var observation: String {
        if session.preparing { return "准备中" }
        if session.suspended { return "观察已暂停" }
        guard session.running else { return "未开始观察" }
        return session.watch == nil ? "蓝牙观察中" : "近车趋势观察中"
    }

    private var observationCard: some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Label("无感解锁", systemImage: "key").font(Design.headline)
            StatusBadge(text: "未接通", color: Design.warning)
            Text("仅蓝牙实测 · " + observation).font(Design.body)
            Text(session.hasProfile ? "本机已保存标定配置" : "本机未保存标定配置")
                .font(Design.caption).foregroundStyle(Design.secondaryText)
        }.panel().accessibilityElement(children: .combine)
    }

    private var nextTitle: String {
        if session.running || session.preparing { return "查看实测进度" }
        if model.stage != .ready { return "去我的登录" }
        return session.hasProfile ? "开始实测" : "去实测引导"
    }

    private var nextCard: some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Text("下一步").font(Design.headline)
            Text("蓝牙实测无需登录。标定请进入「实测」中的「蓝牙工具与诊断」。")
                .font(Design.caption).foregroundStyle(Design.secondaryText)
            Button {
                tab = session.running || session.preparing || model.stage == .ready ? .field : .account
            } label: {
                Text(nextTitle).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: Design.target)
            }.primaryAction().accessibilityLabel(Text(nextTitle))
        }.panel()
    }

    private var keySection: some View {
        Section("钥匙管理") {
            StatusBadge(text: session.providerInstalled ? "数字钥匙待验证" : "数字钥匙未接通",
                        color: Design.warning)
            Button { tab = .field } label: {
                Text("标定配置 · 前往实测").frame(minHeight: Design.target)
            }.secondaryAction()
            if session.hasProfile {
                Button(role: .destructive) { confirmingForget = true } label: {
                    Text("忘记本机标定配置").frame(minHeight: Design.target)
                }.dangerAction()
                .disabled(session.running || session.preparing)
                .confirmationDialog("忘记本机标定配置？", isPresented: $confirmingForget, titleVisibility: .visible) {
                    Button("忘记配置", role: .destructive) {
                        if !session.running && !session.preparing { session.forgetWatch() }
                    }
                } message: { Text("仅移除保存的观察配置，保留实测记录。") }
            } else {
                Text("暂无可忘记的标定配置").foregroundStyle(Design.secondaryText)
            }
        }
    }

    private var settingsSection: some View {
        Section("设置") {
            Button { showingGuide = true } label: {
                Label("首次使用引导", systemImage: "map").frame(minHeight: Design.target)
            }
            Toggle("无感解锁", isOn: .constant(false)).disabled(true)
                .accessibilityLabel("无感解锁未接通")
            Text("无感解锁未接通，无法开启。实时活动仅用于展示实测进度，通知不能确认门锁状态。")
                .font(Design.caption).foregroundStyle(Design.secondaryText)
            NavigationLink {
                List {
                    Text("车况文件仅在内存中显示。清除显示不会删除原文件。引导副本请在「实测」中清除。")
                    sourceClear
                }.navigationTitle("隐私与数据清除")
            } label: { Text("隐私与数据清除").frame(minHeight: Design.target) }
        }
    }

    private var sourceClear: some View {
        Button(role: .destructive) {
            snapshot = nil
            details = nil
            example = false
        } label: { Text("清除本次显示").frame(minHeight: Design.target) }
        .dangerAction().disabled(snapshot == nil)
    }

    private var statusPage: some View {
        List {
            if let snapshot, let details {
                Picker("内容", selection: $section) {
                    Text("概览").tag(0)
                    Text("门窗与座椅").tag(1)
                    Text("轮胎与电池").tag(2)
                }.pickerStyle(.menu)
                if section == 0 {
                    Section {
                        Text(snapshot.summary(now: Date())).lineSpacing(Design.small)
                        LabeledContent("总里程", value: metric(details.period?.vehOdo, "km"))
                        LabeledContent("车速", value: metric(details.period?.vehSpeed, "km/h"))
                    } header: { Text("文件快照") }
                } else if section == 1 {
                    rows("车门", ["左前门","右前门","左后门","右后门","后备箱","前舱盖"], details.door?.values)
                    rows("车窗", ["左前窗","右前窗","左后窗","右后窗"], details.period?.windows)
                    rows("前排座椅", ["主驾加热","主驾通风","副驾加热","副驾通风"], details.seat?.values)
                } else {
                    rows("胎压", ["左前","右前","左后","右后"], details.period?.pressures)
                    Section("电池") {
                        LabeledContent("小电瓶电压", value: metric(details.period?.battVoltage,"V"))
                        LabeledContent("电池功率绝对值", value: metric(details.period?.power,"kW"))
                        LabeledContent("百公里电耗", value: metric(details.period?.energy,"kWh"))
                    }
                }
            } else {
                EmptyStateView(icon: "doc", title: "尚未载入车况", detail: "查看虚构示例或导入单车脱敏 JSON。")
            }
            source
        }.navigationTitle("车辆状态")
        .safeAreaInset(edge: .top) { banner }
    }

    private var journeys: some View {
        List {
            if let details {
                JourneyList(details: details, now: loaded)
            } else {
                EmptyStateView(icon: "chart.bar", title: "尚未载入行程", detail: "查看虚构示例或导入脱敏行程和充电数据。")
            }
            source
        }.navigationTitle("出行与充电")
        .safeAreaInset(edge: .top) { banner }
    }

    private func load(_ data: Data, demo: Bool) throws {
        let (status, extra) = try GarageData.load(data)
        snapshot = status
        details = extra
        example = demo
        loaded = Date()
    }

    private func entry(_ title: String, _ icon: String) -> some View {
        HStack(spacing: Design.small) {
            Label(title, systemImage: icon).font(Design.headline)
            Spacer()
            Image(systemName: "chevron.right").accessibilityHidden(true)
        }.frame(minHeight: Design.target).panel().contentShape(Rectangle())
    }

    private var importButton: some View {
        Button { importing = true } label: {
            Text("导入单车脱敏 JSON").frame(maxWidth: .infinity, minHeight: Design.target)
        }
    }

    private var sourceTitle: String {
        if example { return "虚构示例 · 非实时车况" }
        return snapshot == nil ? "未读取实时车况" : "导入记录 · 非实时车况"
    }

    private var banner: some View {
        Label(sourceTitle,
              systemImage: example ? "testtube.2" : "clock")
            .font(Design.headline).frame(maxWidth: .infinity)
            .padding(Design.small).background(Design.panel)
    }

    private var source: some View {
        Section {
            if let raw = details?.updateTime, raw > 0 && raw < 4102444800000 {
                let date = Date(timeIntervalSince1970: Double(raw) / (raw >= 1_000_000_000_000 ? 1000 : 1))
                LabeledContent("快照时间", value: date <= loaded ? date.formatted() : "异常")
            }
            Button {
                do { try load(GarageData.example(now: Date()), demo: true) } catch { failed = true }
            } label: { Text("查看虚构示例").frame(minHeight: Design.target) }
            importButton.secondaryAction()
            if snapshot != nil {
                sourceClear
            }
        } footer: { Text("仅在本机内存查看，不上传，不写入蓝牙报告。不能用于确认当前锁态。") }
    }

    private func metric(_ number: Double?, _ unit: String) -> String {
        guard let number, number >= 0, number < 10_000_000 else { return "未知" }
        return String(format: "%.1f ", number) + unit
    }
    private func rows(_ title: String, _ keys: [String], _ values: [String]?) -> some View {
        Section(title) {
            ForEach(keys.indices, id: \.self) { i in
                LabeledContent(keys[i], value: values?[i] ?? "未知")
            }
        }
    }
}

private struct JourneyList: View {
    let details: GarageData
    let now: Date
    var body: some View {
        Section("按出发日期汇总 · 仅已载入行程") {
            ForEach([Calendar.Component.day,.weekOfYear,.month], id: \.self) { unit in
                if let start = Calendar.current.dateInterval(of: unit, for: now)?.start {
                    let label = unit == .day ? "今天" : (unit == .month ? "本月" : "本周")
                    let km = details.recordedDistance(since: start, through: now)
                    LabeledContent(label, value: km.map { String(format: "%.1f km", $0) } ?? "无记录")
                }
            }
        }
        Section("行驶记录") {
            if details.journeys.isEmpty { EmptyStateView(icon: "car", title: "无有效行程", detail: "请检查导入文件中的记录。") }
            ForEach(Array(details.journeys.enumerated()), id: \.offset) { item in
                let trip = item.element
                VStack(alignment: .leading, spacing: Design.compact) {
                    Text(Date(timeIntervalSince1970: Double(trip.startTimeMs) / 1000).formatted()).font(Design.caption)
                    Text(String(format: "%.1f km", trip.distanceKm) + " · \((trip.endTimeMs-trip.startTimeMs)/60000) 分钟")
                    if let a = trip.startSoc, let b = trip.endSoc, (0...100).contains(a), (0...100).contains(b) {
                        Text(String(format: "电量 %.0f%% → %.0f%%", a, b)).foregroundStyle(Design.secondaryText)
                    }
                }
            }
        }
        Section("充电记录") {
            if details.sessions.isEmpty { EmptyStateView(icon: "bolt", title: "无有效充电记录", detail: "请检查导入文件中的记录。") }
            ForEach(Array(details.sessions.enumerated()), id: \.offset) { item in
                let charge = item.element
                LabeledContent(Date(timeIntervalSince1970: Double(charge.endTimeMs)/1000).formatted(),
                               value: String(format: "%.1f kWh", charge.addedKwh))
            }
        }
    }
}

@MainActor
private struct FirstUseGuide: View {
    @ObservedObject var session: R7Session
    @ObservedObject var model: PresenceModel
    @ObservedObject var access: OwnerAccess
    let finish: (GarageRoot.Tab?) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0

    private var scanning: Bool { session.ready && !session.suspended }
    private var signedIn: Bool { model.stage == .ready }
    private var bound: Bool { access.stage == .ready }

    private var page: (title: String, status: String, detail: String) {
        switch step {
        case 0:
            let state = scanning ? "蓝牙扫描中" : "蓝牙权限待确认"
            if session.motionBlocked {
                return ("检查权限", state + " · 运动访问受限", "如需计步，请在系统设置中允许运动与健身访问。蓝牙实测可免登录进入。")
            }
            return ("检查权限", state, "在「实测」打开蓝牙工具并开始观察，按系统提示允许蓝牙。若曾拒绝，请到系统设置检查权限。")
        case 1:
            return ("短信登录", signedIn ? "已登录" : "尚未确认登录",
                    signedIn ? "短信登录与车主授权相互独立。继续查看车辆配置。" : "在「我的」点「短信登录」，按提示输入验证码。只做蓝牙实测可直接点下一步。")
        case 2:
            let owner = bound ? "车主授权就绪" : (access.stage == .unavailable ? "绑车未接通" : "车主授权待确认")
            return ("绑车与标定", owner + (session.hasProfile ? " · 已存标定" : " · 未存标定"),
                    session.hasProfile ? "本机配置仅用于观察。请在车旁实测核对目标，不能据此确认钥匙可用。" : "在「实测」打开「蓝牙工具与诊断」，核实目标后按提示采样并保存。标定不会绑定车辆。")
        default:
            let complete = scanning && !session.motionBlocked && signedIn && bound && session.hasProfile
            return ("引导完成", complete ? "观察中 · 已登录并保存配置" : "仍有项目待确认",
                    "无感解锁未接通。请用官方钥匙并现场确认门锁。可从「我的」→「设置」重新查看引导。")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.large) {
                HStack(spacing: Design.small) {
                    Text("第 \(step + 1) 步，共 4 步").font(Design.headline)
                    Spacer()
                    if step < 3 {
                        Button { finish(nil) } label: {
                            Text("跳过").frame(minWidth: Design.target, minHeight: Design.target)
                        }
                    }
                }
                ProgressView(value: Double(step + 1), total: 4).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Design.gap) {
                    Text(page.title).font(Design.title).accessibilityAddTraits(.isHeader)
                    StatusBadge(text: page.status, color: Design.accent)
                    Text(page.detail).font(Design.body).fixedSize(horizontal: false, vertical: true)
                }.panel().id(step).transition(.opacity)
                Button {
                    if step == 3 { finish(.home) } else { step += 1 }
                } label: {
                    Text(step == 3 ? "回到首页" : "下一步").frame(maxWidth: .infinity, minHeight: Design.target)
                }.primaryAction()
                if step < 3 {
                    Button { finish(step == 1 ? .account : .field) } label: {
                        Text(step == 1 ? "退出引导，前往我的" : "退出引导，前往实测")
                            .frame(maxWidth: .infinity, minHeight: Design.target)
                    }.secondaryAction()
                }
                if step > 0 {
                    Button { step -= 1 } label: {
                        Text("上一步").frame(maxWidth: .infinity, minHeight: Design.target)
                    }
                }
            }.padding(Design.gap)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: step)
        }.background(Design.background).tint(Design.accent)
    }
}
