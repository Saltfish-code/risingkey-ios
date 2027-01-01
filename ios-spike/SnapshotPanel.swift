import SwiftUI
import UserNotifications
import UniformTypeIdentifiers

struct GarageRoot: View {
    @StateObject private var keyLink = HomeKeyLink()
    @AppStorage("road.target") private var rememberedTarget = ""
    @StateObject private var session = R7Session()
    @StateObject private var model = PresenceModel.shared
    @Environment(\.scenePhase) private var phase
    var onClose: (() -> Void)? = nil
    fileprivate enum Tab: Hashable { case controls, info, account }
    @State private var field = false
    @AppStorage("firstUse.completed") private var guided = false
    @State private var showingGuide = false
    @ObservedObject private var shortcuts = GarageShortcuts.shared
    @State private var preview: GarageRoute?
    @State private var previewID = UUID()
    @State private var infoID = UUID()
    @State private var showStatus = false
    @State private var tab: Tab = .controls
    @State private var advanced = false
    @State private var fieldGuide = false
    @State private var catalog = false
    @State private var carUI = false
    @State private var carRealUI = false
    @State private var carDebug = false
    @State private var login = false
    @State private var status = HomeStatus(snapshot: nil, details: nil, example: false)
    @State private var importing = false
    @State private var failed = false
    @State private var loaded = Date()
    @State private var section = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    private var snapshot: VehicleSnapshot? { status.snapshot }
    private var details: GarageData? { status.details }
    private var example: Bool { status.example }

    private var controls: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Design.small) {
                    if let route = preview {
                        Label(route.title + " · 未接通，未发送指令", systemImage: route.symbol)
                            .font(Design.caption).foregroundStyle(Design.warning)
                    }
                    HStack {
                        Label("飞凡 R7", systemImage: "wifi.slash").font(Design.headline)
                        Spacer()
                        Button {
                            keyLink.toggle(target: rememberedTarget, busy: session.running || session.preparing || model.running)
                        } label: {
                            HStack(spacing: Design.compact) {
                                Path { path in
                                    path.move(to: CGPoint(x: 2, y: 5))
                                    for point in [CGPoint(x: 14, y: 15), CGPoint(x: 9, y: 20),
                                                  CGPoint(x: 9, y: 1), CGPoint(x: 14, y: 6), CGPoint(x: 2, y: 16)] {
                                        path.addLine(to: point)
                                    }
                                }.stroke(lineWidth: 1.8).frame(width: 17, height: 21).accessibilityHidden(true)
                                Text(keyLink.state.rawValue)
                                Text(keyLink.action).foregroundStyle(Design.accent)
                            }.font(Design.caption).frame(minHeight: Design.target).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityHint("蓝牙钥匙")
                        NavigationLink { statusPage } label: {
                            Image(systemName: "doc").frame(width: Design.target, height: Design.target)
                        }.accessibilityLabel("车况文件")
                    }
                    if !keyLink.detail.isEmpty {
                        Text(keyLink.detail).font(Design.caption).foregroundStyle(Design.secondaryText)
                    }
                    HStack(spacing: Design.compact) {
                        Image(systemName: model.currentKeyReady ? "key.fill" : "key.slash")
                            .foregroundStyle(model.currentKeyReady ? Design.accent : Design.warning)
                        Text(model.keyPrepStatusText).font(Design.caption).foregroundStyle(Design.secondaryText)
                        Spacer()
                    }.accessibilityElement(children: .combine)
                    if model.passiveEnabled {
                        HStack(spacing: Design.compact) {
                            Image(systemName: model.passiveHealthSymbol)
                                .foregroundStyle(model.passiveHealthColor)
                            Text("常驻无感：\(model.passiveDisplayStatus) · \(model.passiveHealthLabel)")
                                .font(Design.caption).foregroundStyle(model.passiveHealthColor)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }.accessibilityElement(children: .combine)
                    }
                    if !guided || !model.currentKeyReady || !model.passiveEnabled {
                        Button {
                            fieldGuide = true
                        } label: {
                            Label("第一次用副卡 · 到车旁", systemImage: "key.radiowaves.forward")
                                .frame(maxWidth: .infinity, minHeight: Design.target)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityHint("打开自研车旁解锁引导，无需官方 App")
                    }
                    HomeOverview(status: status, sourceTitle: sourceTitle, loaded: loaded)
                    NavigationLink { journeys } label: {
                        HStack {
                            Text("行程记录")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }.frame(minHeight: Design.target).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }.padding(.horizontal, Design.gap)
            }.background(Design.background)
                .toolbar(.hidden, for: .navigationBar)
        }.id(previewID)
    }

    private var information: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Design.small) {
                    banner
                    EnergySummary(status: status, sourceTitle: sourceTitle, loaded: loaded)
                    if let lock = status.historicalLock { Text(lock + " · 当前未知") }
                    if snapshot == nil {
                        importButton.primaryAction()
                    } else {
                        InfoCards(parking: session.parking, status: status)
                    }
                    let layout = typeSize >= .xLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                    layout {
                        NavigationLink {
                            List { ParkingPanel(session: session, parking: session.parking) }
                                .navigationTitle("停车位置")
                        } label: { entry("停车位置") }
                        NavigationLink { statusPage } label: { entry("车况文件") }
                        NavigationLink { journeys } label: { entry("行程与充电") }
                    }
                }.foregroundStyle(Design.primaryText).padding(Design.gap)
            }.background(Design.background).navigationTitle("信息").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $showStatus) { statusPage }
        }.id(infoID)
    }

    private func item(_ target: Tab, _ title: String, _ icon: String) -> some View {
        Button { tab = target } label: {
            Image(systemName: icon).font(.headline)
                .frame(maxWidth: .infinity, minHeight: Design.target).padding(.vertical, 4)
                .contentShape(Rectangle())
                .foregroundStyle(tab == target ? Design.accent : Design.secondaryText)
        }.buttonStyle(.plain)
            .accessibilityLabel(Text(title))
            .accessibilityAddTraits(tab == target ? .isSelected : [])
    }

    private var pages: some View {
        TabView(selection: $tab) {
            controls.toolbar(.hidden, for: .tabBar).tag(Tab.controls)
            information.toolbar(.hidden, for: .tabBar).tag(Tab.info)
            NavigationStack {
                List {
                    Section("车控") {
                        Button {
                            carRealUI = true
                        } label: {
                            HStack {
                                Text("新版车控界面（真实数据）").frame(minHeight: Design.target)
                                Spacer()
                                Text("复用登录").font(Design.caption).foregroundStyle(Design.secondaryText)
                            }
                        }
                        Button {
                            carUI = true
                        } label: {
                            HStack {
                                Text("新版车控界面（预览）").frame(minHeight: Design.target)
                                Spacer()
                                Text("本地模拟").font(Design.caption).foregroundStyle(Design.secondaryText)
                            }
                        }
                        Button {
                            carDebug = true
                        } label: {
                            HStack {
                                Text("车上调试 · 数据采集").frame(minHeight: Design.target)
                                Spacer()
                                Text("只读 · 无感 + 云端").font(Design.caption).foregroundStyle(Design.secondaryText)
                            }
                        }
                    }
                    Section("账号") {
                        Button { login = true } label: {
                            Text(model.stage == .ready ? "管理短信登录" : "短信登录 · 获取验证码")
                                .frame(minHeight: Design.target)
                        }
                        if model.stage == .ready {
                            Button("退出短信登录", role: .destructive) { model.cancelLogin() }
                                .disabled(model.busy || model.running)
                        }
                    }
                    HomeCheck(owner: session.ownerAvailable, provider: session.providerInstalled)
                    Section {
                        NavigationLink("车主授权与钥匙") {
                            List {
                                AccountPanel(access: session.ownerAccess)
                                keySection
                            }.navigationTitle("车主授权与钥匙")
                        }
                        NavigationLink("通知与隐私") {
                            List { settingsSection }.navigationTitle("通知与隐私")
                        }
                        NavigationLink("高级与调试") {
                            List {
                                NavigationLink("旧测试与实验功能") {
                                    List {
                                        Section("旧测试与实验功能（日常无需使用）") {
                                            Button { field = true } label: {
                                                Text("蓝牙实测与标定 · " + observation)
                                            }
                                            Button { showingGuide = true } label: {
                                                Text("首次使用引导")
                                            }
                                            Button { catalog = true } label: {
                                                Text("车控预览说明")
                                            }
                                            Button("接口与蓝牙诊断 · 手动报文") { advanced = true }
                                                .disabled(session.running || session.preparing)
                                            if session.preparing {
                                                Text("请先在实测的蓝牙工具中取消准备并停止观察。")
                                            } else if session.running { Text("请先在实测中停止观察。") }
                                            Button("车旁解锁引导（旧测试页）") { fieldGuide = true }
                                        }
                                    }.navigationTitle("旧测试与实验功能")
                                }
                            }.navigationTitle("高级与调试")
                        }
                    }
                    Section {
                        NavigationLink("诊断日志") { DiagnosticLogsView(model: model) }
                        NavigationLink("后台运行分析") { BackgroundReportView(model: model) }
                    }
                }.scrollContentBackground(.hidden).background(Design.background)
                .navigationTitle("我的")
                .navigationDestination(isPresented: $field) { FieldHub(session: session) }
            }.toolbar(.hidden, for: .tabBar).tag(Tab.account)
        }
    }

    var body: some View {
        // Reserve the dock's actual height outside TabView, including pushed lists.
        VStack(spacing: 0) {
            pages.frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 0) {
                item(.controls, "车控", "car.side")
                item(.info, "信息", "gauge.medium")
                item(.account, "我的", "person")
            }.padding(.vertical, Design.small)
                .fixedSize(horizontal: false, vertical: true)
                .background(Design.background)
        }
        .overlay(alignment: .topTrailing) {
            if let onClose {
                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Design.secondaryText)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Design.panel))
                        .overlay(Circle().stroke(R7Theme.rim, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭")
                .padding(.top, 8)
                .padding(.trailing, 16)
            }
        }
        .safeAreaInset(edge: .top) {
            if phase == .active, let id = session.watch?.reminder {
                VStack(spacing: Design.small) {
                    Text("可能已靠近车辆，请核对目标车。门锁状态未知，车控未接通。")
                    HStack {
                        Button("取消") { _ = session.respondToReminder(id, confirm: false) }
                        Spacer()
                        Button("确认查看手动解锁") {
                            if let route = session.respondToReminder(id, confirm: true) {
                                openPreview(route)
                            }
                        }
                    }.frame(minHeight: Design.target)
                }.padding().background(Design.panel)
            }
        }
        .environment(\.defaultMinListRowHeight, Design.target)
        .onOpenURL { url in
            shortcuts.open(url.absoluteString)
        }
        .task { model.triggerAutoPrepareKey() }
        .task { model.bootPassiveRuntime() }
        .onAppear { if !guided && shortcuts.pending == nil { showingGuide = true } }
        .onChange(of: shortcuts.pending, initial: true) { _, _ in followShortcut() }
        .onChange(of: showingGuide) { _, _ in followShortcut() }
        .onChange(of: rememberedTarget) { _, _ in keyLink.stop() }
        .onChange(of: advanced || field || session.running || session.preparing) { _, busy in
            if busy { keyLink.stop() }
        }
        .sensoryFeedback(.selection, trigger: tab)
        .sheet(isPresented: $catalog) { LocalControls() }
        .fullScreenCover(isPresented: $showingGuide) {
            FirstUseGuide(home: status, session: session, model: model, access: session.ownerAccess) { destination in
                guided = true
                showingGuide = false
                if let destination { tab = destination }
            }
        }
        .fullScreenCover(isPresented: $advanced) { AdvancedView(model: model, accountOnly: false) }
        .fullScreenCover(isPresented: $carUI) { CarPreviewHost() }
        .fullScreenCover(isPresented: $carRealUI) { CarRealHost() }
        .fullScreenCover(isPresented: $carDebug) { CarDebugHost() }
        .fullScreenCover(isPresented: $fieldGuide) {
            NavigationStack { UnlockGuideView(model: model) }
        }
        .sheet(isPresented: $login) { AdvancedView(model: model, accountOnly: true) }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            session.comingBack()
        }
        .onChange(of: phase) { _, value in
            if value == .background && keyLink.state != .connected { keyLink.stop() }
            session.phase(value)
            // 0.93：前台恢复只在 recordPhase(.active) 一个入口执行，避免重复清零失败/重试状态。
            model.recordPhase(value)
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

    }

    private var observation: String {
        if session.preparing { return "准备中" }
        if session.suspended { return "观察已暂停" }
        guard session.running else { return "未开始观察" }
        return session.watch == nil ? "蓝牙观察中" : "近车趋势观察中"
    }

    private var keySection: some View {
        Section("钥匙管理") {
            NavigationLink {
                // No scoped gate is connected yet. Never infer provisioning from login or BLE.
                List {
                    KeyDetails(state: .unknown, hasProfile: session.hasProfile)
                    profileClear
                }.navigationTitle("钥匙详情")
            } label: {
                Text("钥匙详情 · 未接通").frame(minHeight: Design.target)
            }
        }
    }

    @AppStorage("guided.last") private var guidedReport = ""

    private var hasRecords: Bool {
        !guidedReport.isEmpty || !session.saved.isEmpty || !session.visit.rows.isEmpty ||
            !model.history.isEmpty || UserDefaults.standard.object(forKey: "r7LastReport") != nil
    }

    private var settingsSection: some View {
        Section("设置") {
            Text("无感解锁未接通，无法开启。实时活动仅用于展示实测进度，通知不能确认门锁状态。")
                .font(Design.body)
            NotificationSettingsRow()
            NavigationLink {
                List {
                    ClearRow(name: "实测记录", detail: "移除引导副本、已存工具报告和本轮采样。保留停车点、标定和已导出的文件。",
                             busy: observing || model.running, available: hasRecords) {
                        guard !observing, !model.running else { return false }
                        model.clearHistory()
                        session.visit.rows.removeAll()
                        session.saved = ""
                        let defaults = UserDefaults.standard
                        let keys = ["guided.last", "r7LastReport", "r7LastReport.v2"]
                        for key in keys { defaults.removeObject(forKey: key) }
                        return (keys + ["fieldReports"]).allSatisfy { defaults.object(forKey: $0) == nil }
                    }
                    sourceClear
                    profileClear
                }.navigationTitle("隐私与数据清除")
            } label: { Text("隐私与数据清除").frame(minHeight: Design.target) }
        }
    }

    private var observing: Bool { session.running || session.preparing || session.active != nil }

    private var profileClear: some View {
        ClearRow(name: "标定配置", detail: "仅忘记本机保存的观察配置。下次需重新标定，实测记录保留。",
                 busy: observing, available: session.hasProfile) {
            guard !observing else { return false }
            session.forgetWatch()
            return UserDefaults.standard.object(forKey: "r7.watchProfile") == nil
        }
    }

    private var sourceClear: some View {
        ClearRow(name: "车况导入", detail: "清除内存中的车况、行程、充电或示例显示。保留原文件。",
                 busy: false, available: snapshot != nil) {
            failed = false
            status = HomeStatus(snapshot: nil, details: nil, example: false)
            section = 0
            return true
        }
    }

    private var statusPage: some View {
        List {
            if typeSize.isAccessibilitySize { banner }
            if let snapshot, let details {
                Picker("内容", selection: $section) {
                    Text("概览").tag(0)
                    Text("门窗与座椅").tag(1)
                    Text("轮胎与电池").tag(2)
                }.pickerStyle(.navigationLink)
                if section == 0 {
                    Section {
                        Text(snapshot.summary(now: Date())).lineSpacing(Design.small)
                        MetricRow("总里程", value: metric(details.period?.vehOdo, "km"))
                        MetricRow("车速", value: metric(details.period?.vehSpeed, "km/h"))
                    } header: { Text("文件快照") }
                } else if section == 1 {
                    rows("车门", ["左前门","右前门","左后门","右后门","后备箱","前舱盖"], details.door?.values)
                    rows("车窗", ["左前窗","右前窗","左后窗","右后窗"], details.period?.windows)
                    rows("前排座椅", ["主驾加热","主驾通风","副驾加热","副驾通风"], details.seat?.values)
                } else {
                    rows("胎压", ["左前","右前","左后","右后"], details.period?.pressures)
                    Section("电池") {
                        MetricRow("小电瓶电压", value: metric(details.period?.battVoltage,"V"))
                        MetricRow("电池功率绝对值", value: metric(details.period?.power,"kW"))
                        MetricRow("百公里电耗", value: metric(details.period?.energy,"kWh"))
                    }
                }
            } else {
                EmptyStateView(icon: "doc", title: "尚未载入车况", detail: "查看虚构示例或导入单车脱敏 JSON。")
            }
            source
        }.navigationTitle("车辆状态")
        .safeAreaInset(edge: .top) { if !typeSize.isAccessibilitySize { banner } }
    }

    private var journeys: some View {
        List {
            if typeSize.isAccessibilitySize { banner }
            if let details {
                JourneyList(details: details, now: loaded)
            } else {
                EmptyStateView(icon: "chart.bar", title: "尚未载入行程", detail: "未连接行程服务。请导入含行程或充电记录的脱敏文件。")
            }
            source
        }.navigationTitle("出行与充电")
        .safeAreaInset(edge: .top) { if !typeSize.isAccessibilitySize { banner } }
    }

    private func followShortcut() {
        guard !showingGuide, let route = shortcuts.pending else { return }
        shortcuts.pending = nil
        if route == .status {
            infoID = UUID()
            showStatus = true
            tab = .info
        } else {
            openPreview(route)
        }
    }

    private func openPreview(_ route: GarageRoute) {
        preview = route
        previewID = UUID()
        tab = .controls
    }

    private func load(_ data: Data, demo: Bool) throws {
        status = try HomeStatus.load(data, example: demo)
        failed = false
        loaded = Date()
    }

    private func entry(_ title: String) -> some View {
        Text(title).font(Design.caption.bold())
            .frame(maxWidth: .infinity, minHeight: Design.target)
            .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.small)).contentShape(Rectangle())
    }

    @ViewBuilder private var importButton: some View {
        if failed {
            Text("未载入新数据，原有显示保持不变。请重试并选择不超过 64 KB 的单车脱敏 JSON。")
                .font(Design.body).foregroundStyle(Design.danger)
        }
        Button { failed = false; importing = true } label: {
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
            .font(Design.headline).foregroundStyle(Design.primaryText).frame(maxWidth: .infinity)
            .padding(Design.small).background(Design.panel)
    }

    private var source: some View {
        Section {
            if let raw = details?.updateTime, raw > 0 && raw < 4102444800000 {
                let date = Date(timeIntervalSince1970: Double(raw) / (raw >= 1_000_000_000_000 ? 1000 : 1))
                MetricRow("快照时间", value: date <= loaded ? date.formatted() : "异常")
            }
            Button {
                do { try load(GarageData.example(now: Date()), demo: true) } catch { failed = true }
            } label: { Text("查看虚构示例").frame(minHeight: Design.target) }
            importButton.secondaryAction()
            sourceClear
        } footer: { Text("仅在本机内存查看，不上传，不写入蓝牙报告。不能用于确认当前锁态。") }
    }

    private func metric(_ number: Double?, _ unit: String) -> String {
        guard let number, number >= 0, number < 10_000_000 else { return "未知" }
        return String(format: "%.1f ", number) + unit
    }
    private func rows(_ title: String, _ keys: [String], _ values: [String]?) -> some View {
        Section(title) {
            ForEach(keys.indices, id: \.self) { i in
                MetricRow(keys[i], value: values?[i] ?? "未知")
            }
        }
    }
}

private struct MetricRow: View {
    let name: String
    let value: String

    init(_ name: String, value: String) {
        self.name = name
        self.value = value
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Design.small) {
                Text(name).fixedSize()
                Spacer(minLength: Design.small)
                Text(value).foregroundStyle(Design.secondaryText).fixedSize()
            }
            VStack(alignment: .leading, spacing: Design.compact) {
                Text(name)
                Text(value).foregroundStyle(Design.secondaryText)
            }.fixedSize(horizontal: false, vertical: true)
        }
        .font(Design.body)
        .accessibilityElement(children: .combine)
    }
}

private struct TripDetail: View {
    let trip: GarageData.Trip

    var body: some View {
        List {
            Section("导入记录 · 非实时") {
                MetricRow("出发", value: trip.departure)
                MetricRow("到达", value: trip.arrival)
                Text(trip.summary)
                EmptyStateView(icon: "map", title: "暂无路线", detail: "当前未接入轨迹数据。")
            }
            Section("能耗与车速") {
                MetricRow("耗电", value: trip.energyText)
                MetricRow("平均速度", value: trip.averageSpeedKmh.map { String(format: "%.1f km/h", $0) } ?? "暂无数据")
                MetricRow("出发电量 (SOC)", value: soc(trip.startSoc))
                MetricRow("到达电量 (SOC)", value: soc(trip.endSoc))
            }
        }.navigationTitle("行程详情")
    }

    private func soc(_ value: Double?) -> String {
        value.map { String(format: "%.0f%%", $0) } ?? "暂无数据"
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
                    MetricRow(label, value: km.map { String(format: "%.1f km", $0) } ?? "无记录")
                }
            }
        }
        Section("行驶记录") {
            if let reason = details.tripEmptyReason {
                EmptyStateView(icon: "car", title: "暂无行程", detail: reason)
            }
            ForEach(Array(details.journeys.enumerated()), id: \.offset) { item in
                let trip = item.element
                NavigationLink {
                    TripDetail(trip: trip)
                } label: {
                    VStack(alignment: .leading, spacing: Design.compact) {
                        Text(trip.departure).font(Design.caption)
                        Text(trip.summary)
                        Text("耗电 " + trip.energyText).foregroundStyle(Design.secondaryText)
                    }
                }
            }
        }
        Section("充电记录") {
            if details.sessions.isEmpty { EmptyStateView(icon: "bolt", title: "无有效充电记录", detail: "请检查导入文件中的记录。") }
            ForEach(Array(details.sessions.enumerated()), id: \.offset) { item in
                let charge = item.element
                MetricRow(Date(timeIntervalSince1970: Double(charge.endTimeMs)/1000).formatted(),
                               value: String(format: "%.1f kWh", charge.addedKwh))
            }
        }
    }
}

@MainActor
private struct FirstUseGuide: View {
    let home: HomeStatus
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
            switch home.guidance(vehicleSelected: model.normalizedVIN.count == 17 || !access.vehicles.isEmpty,
                                 hasKeyID: model.hasKeyID || bound) {
            case .noVehicle:
                return ("确认车辆", "尚未选择车辆", "请在官方应用确认车辆归属，再到「我的」查看车主授权。导入车况或保存蓝牙目标不会绑定车辆。")
            case .noKey:
                return ("检查钥匙", "尚未确认本机钥匙", "在「我的」查看车主授权与钥匙，按官方应用提示开通。蓝牙标定不能代替钥匙。")
            case .offline:
                return ("检查车辆网络", "文件记录为离线", "文件只反映采集时的状态。请在官方应用核实当前连接，恢复后可在「信息」导入新记录。")
            case .review:
                break
            }
            let owner = bound ? "车主授权就绪" : (access.stage == .unavailable ? "绑车未接通" : "车主授权待确认")
            return ("绑车与标定", owner + (session.hasProfile ? " · 已存标定" : " · 未存标定"),
                    session.hasProfile ? "本机配置仅用于观察。请在车旁实测核对目标，不能据此确认钥匙可用。" : "在「实测」打开「蓝牙工具与诊断」，核实目标后按提示采样并保存。标定不会绑定车辆。")
        default:
            let complete = scanning && !session.motionBlocked && signedIn && bound && session.hasProfile
            return ("引导完成", complete ? "观察中 · 已登录并保存配置" : "仍有项目待确认",
                    "无感解锁未接通。请用官方钥匙并现场确认门锁。可从「我的」→「高级与调试」→「旧测试与实验功能」重新查看引导。")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.large) {
                VStack(alignment: .leading, spacing: Design.small) {
                    Text("第 \(step + 1) 步，共 4 步").font(Design.headline)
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
                    if step == 3 { finish(.controls) } else { step += 1 }
                } label: {
                    Text(step == 3 ? "回到车控" : "下一步").frame(maxWidth: .infinity, minHeight: Design.target)
                }.primaryAction()
                if step < 3 {
                    Button { finish(.account) } label: {
                        Text("退出引导，前往我的")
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
        }.id(step).background(Design.background).tint(Design.accent)
    }
}

private struct KeyDetails: View {
    let state: ProvisioningGate.State
    let hasProfile: Bool

    private var status: String {
        switch state {
        case .unknown: return "未知"
        case .unprovisioned: return "未开通"
        case .provisioning: return "开通中"
        case .provisioned: return "已开通"
        case .invalid: return "已失效"
        }
    }

    // Match the local observation profile used by R7Session.resumeProfile().
    private struct Profile: Decodable {
        let id: UUID
        let band: SignalBand
        let group: String
    }

    private var configuration: String {
        guard hasProfile else { return "无 · 请前往实测标定" }
        guard let data = UserDefaults.standard.data(forKey: "r7.watchProfile"),
              let profile = try? JSONDecoder().decode(Profile.self, from: data),
              KeyMode(rawValue: profile.group) != nil, profile.band.enter > profile.band.leave
        else { return "有 · 配置异常，请重新标定" }
        return "有 · 配置齐全，需到车旁核实"
    }

    var body: some View {
        Section("数字钥匙") {
            StatusBadge(text: "离线开通状态 · " + status, color: Design.warning)
            Text("数字钥匙未接通。尚无厂商确认的开通结果，暂不提供开通入口。请使用官方钥匙。")
        }
        Section("本机标定配置") {
            Text(configuration)
            Text("标定仅用于蓝牙观察，不能证明钥匙有效。").foregroundStyle(Design.secondaryText)
        }
    }
}

private struct NotificationSettingsRow: View {
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @State private var status = "读取中"
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Label("通知权限 · " + status, systemImage: "bell").font(Design.headline)
            Button {
                failed = false
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url) { accepted in failed = !accepted }
                } else { failed = true }
            } label: { Text("打开系统设置").frame(minHeight: Design.target) }
            .secondaryAction()
            if failed {
                Text("无法打开，请在系统设置中找到本 App，查看通知权限。").foregroundStyle(Design.danger)
            }
        }.task(id: phase) {
            guard phase == .active else { return }
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            guard !Task.isCancelled else { return }
            switch settings.authorizationStatus {
            case .notDetermined: status = "尚未请求"
            case .denied: status = "已拒绝"
            case .authorized: status = "已允许"
            case .provisional: status = "临时允许静默通知"
            case .ephemeral: status = "限时允许"
            @unknown default: status = "未知，请查看系统设置"
            }
        }
    }
}

struct ClearRow: View {
    let name: String
    let detail: String
    let busy: Bool
    let available: Bool
    let clear: () -> Bool
    @State private var confirming = false
    @State private var result: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: Design.small) {
            Text(name).font(Design.headline)
            Text(detail).font(Design.body).foregroundStyle(Design.secondaryText)
            Button(role: .destructive) { confirming = true } label: {
                Text("清除" + name).frame(minHeight: Design.target)
            }.dangerAction().disabled(busy || !available)
            .confirmationDialog("确认清除" + name + "？", isPresented: $confirming, titleVisibility: .visible) {
                Button("确认清除", role: .destructive) {
                    let success = clear()
                    result = success
                    UIAccessibility.post(notification: .announcement, argument: message(success))
                }
                Button("取消", role: .cancel) {}
            } message: { Text(detail) }
            if busy {
                Text("请先在实测或诊断中停止观察和采样。").foregroundStyle(Design.warning)
            } else if let result {
                Text(message(result)).foregroundStyle(result ? Design.accent : Design.danger)
            } else if !available {
                Text("暂无可清除的数据").foregroundStyle(Design.secondaryText)
            }
        }
        .onChange(of: available) { _, value in if value { result = nil } }
        .onChange(of: busy) { _, value in if value { result = nil } }
    }

    private func message(_ success: Bool) -> String {
        success ? "已清除" + name : name + "未完全清除，请停止实测后重试，或重启应用再检查。"
    }
}
