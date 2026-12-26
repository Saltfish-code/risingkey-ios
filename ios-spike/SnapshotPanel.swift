import SwiftUI
import UniformTypeIdentifiers

struct GarageRoot: View {
    @StateObject private var session = R7Session()
    @StateObject private var model = PresenceModel()
    @Environment(\.scenePhase) private var phase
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
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(spacing: Design.gap) {
                        VehicleHero()
                        NavigationLink { statusPage } label: { Label("车况文件", systemImage: "doc").panel() }
                        NavigationLink { journeys } label: { Label("行程与充电", systemImage: "chart.bar").panel() }
                    }.padding(Design.gap)
                }.background(Design.background).navigationTitle("飞凡 R7")
            }.tabItem { Label("首页", systemImage: "house.fill") }
            LocalControls().tabItem { Label("车控", systemImage: "slider.horizontal.3") }
            FieldHub(session: session).tabItem { Label("实测", systemImage: "figure.walk") }
            NavigationStack {
                List {
                    Section("账号") {
                        Button("短信登录 · 获取验证码") { login = true }
                    }
                    AccountPanel(access: session.ownerAccess)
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
            }.tabItem { Label("我的", systemImage: "person.fill") }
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
                        Text(snapshot.summary(now: Date())).lineSpacing(6)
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
                Text("尚未载入车况。请查看虚构示例或导入单车脱敏 JSON。")
            }
            source
        }.navigationTitle("车辆状态")
        .safeAreaInset(edge: .top) { banner }
    }

    private var journeys: some View {
        List {
            if let details {
                JourneyList(details: details, now: loaded)
            } else { Text("可在这里载入脱敏行程和充电数据。") }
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

    private var banner: some View {
        Label(example ? "示例车辆 · 虚构数据" : (snapshot == nil ? "未连接实时车况" : "导入记录 · 非实时数据"),
              systemImage: example ? "testtube.2" : "clock")
            .font(.subheadline.bold()).frame(maxWidth: .infinity)
            .padding(10).background(.thinMaterial)
    }

    private var source: some View {
        Section {
            if let raw = details?.updateTime, raw > 0 && raw < 4102444800000 {
                let date = Date(timeIntervalSince1970: Double(raw) / (raw >= 1_000_000_000_000 ? 1000 : 1))
                LabeledContent("快照时间", value: date <= loaded ? date.formatted() : "异常")
            }
            Button("查看虚构示例") {
                do { try load(GarageData.example(now: Date()), demo: true) } catch { failed = true }
            }
            Button("导入单车脱敏 JSON") { importing = true }
            if snapshot != nil {
                Button("清除本次显示") { snapshot = nil; details = nil; example = false }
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
            if details.journeys.isEmpty { Text("无有效行程") }
            ForEach(Array(details.journeys.enumerated()), id: \.offset) { item in
                let trip = item.element
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date(timeIntervalSince1970: Double(trip.startTimeMs) / 1000).formatted()).font(.caption)
                    Text(String(format: "%.1f km", trip.distanceKm) + " · \((trip.endTimeMs-trip.startTimeMs)/60000) 分钟")
                    if let a = trip.startSoc, let b = trip.endSoc, (0...100).contains(a), (0...100).contains(b) {
                        Text(String(format: "电量 %.0f%% → %.0f%%", a, b)).foregroundStyle(.secondary)
                    }
                }
            }
        }
        Section("充电记录") {
            if details.sessions.isEmpty { Text("无有效充电记录") }
            ForEach(Array(details.sessions.enumerated()), id: \.offset) { item in
                let charge = item.element
                LabeledContent(Date(timeIntervalSince1970: Double(charge.endTimeMs)/1000).formatted(),
                               value: String(format: "%.1f kWh", charge.addedKwh))
            }
        }
    }
}
