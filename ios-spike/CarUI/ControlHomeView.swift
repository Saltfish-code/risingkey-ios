import SwiftUI

struct AvatarView: View {
    let preset: Int
    let photo: Data?
    var size: CGFloat = 34

    private static let gradients: [[Color]] = [
        [Color(hex: 0x6EA8FF), Color(hex: 0x3D66E8)],
        [Color(hex: 0x4FE0AA), Color(hex: 0x1F9E7A)],
        [Color(hex: 0xFFB066), Color(hex: 0xE0642C)],
        [Color(hex: 0xB58CFF), Color(hex: 0x6D48D8)],
        [Color(hex: 0xFF8FA3), Color(hex: 0xD9486A)],
        [Color(hex: 0x5FD0FF), Color(hex: 0x1F7FC8)]
    ]
    private static let symbols = ["icon_car_side", "icon_moon", "icon_sun", "icon_bolt", "icon_route", "icon_key"]

    var body: some View {
        Group {
            if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                let index = ((preset % Self.gradients.count) + Self.gradients.count) % Self.gradients.count
                LinearGradient(colors: Self.gradients[index], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(
                        CarIcon(Self.symbols[index], size: size * 0.44)
                            .foregroundStyle(.white)
                    )
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

struct ControlHomeView: View {
    @EnvironmentObject private var store: CarStore
    @EnvironmentObject private var account: AccountStore
    @Environment(\.carPalette) private var p

    let openSmartPage: (SmartPageTab, Int64?) -> Void
    let openSheet: (CarSheet) -> Void
    let openAccount: () -> Void
    let openVehicle: () -> Void

    @State private var showTrunkConfirm = false
    @State private var seeking = false
    @State private var seekTask: Task<Void, Never>?
    @State private var syncing = false
    @State private var wakeStartedAt: Date?
    @State private var selectedTrip: TripsPayload.Trip?
    @State private var showAlertDialog = false
    @State private var showReviewDialog = false
    @State private var pendingEnableScene: TravelScene?
    @State private var enablingSceneId: Int64?
    @State private var dontRemindEnableScene = false
    @AppStorage("car.travel.skipSceneEnableConfirm") private var skipSceneEnableConfirm = false
    @AppStorage("car.faceid.confirm") private var faceIDConfirmEnabled = false
    @State private var biometricPending = false

    private var snapshot: CarSnapshot { store.snapshot }
    private var rememberedClimateTarget: Double {
        CarClimateMemory.lastTarget(fallback: snapshot.climate?.targetC)
    }
    private var locked: Bool? { snapshot.security?.locked }
    /// 顶栏刷新：本页刚点过刷新，或 store 正在带 spinner 刷新时都视为同步中。
    private var isSyncing: Bool { syncing || store.isLoadingSnapshot }
    private func refreshHome() {
        guard !isSyncing else { return }
        syncing = true
        Task {
            await store.refreshSnapshot(showSpinner: true)
            syncing = false
            // 离线/在线状态由顶部离线条或在线点持续表达，这里只提示刷新动作本身，避免重复「仍离线」。
            store.showToast(store.lastError ?? "已刷新")
        }
    }
    /// 是否正在显示遮罩弹窗；根视图据此隐藏横幅、回执浮层和 Dock，避免压在遮罩上面。
    private var dialogVisible: Bool {
        showTrunkConfirm || (showAlertDialog && !alerts.isEmpty) || pendingEnableScene != nil || (showReviewDialog && store.needsReview)
    }

    private var seekPending: Bool {
        guard let receipt = store.activeReceipt, receipt.status == .pending else { return false }
        if receipt.commandType.hasPrefix("seek.") { return true }
        return receipt.commandType.isEmpty && receipt.label.contains("寻车")
    }

    private struct HomeAlert: Identifiable {
        let id: String
        let title: String
        let detail: String
    }

    /// 首页车况提醒：低电（≤15% 且未充电）、胎压异常（<2.0 或 >2.9 bar）、12V 电压偏低（<12.0 V）。
    /// 只读快照阈值，字段语义见 docs/research/04；不替代车机仪表。
    private var alerts: [HomeAlert] {
        var list: [HomeAlert] = []
        if let soc = snapshot.battery?.soc, soc <= 15, snapshot.charging != true {
            let range = snapshot.battery?.rangeKm.map { String(format: " · 续航 %.0f km", $0) } ?? ""
            let detail = snapshot.charging == nil
                ? "充电状态未知，剩余电量不多\(range)，请尽快确认并充电。"
                : "剩余电量不多\(range)，请尽快充电。"
            list.append(HomeAlert(id: "battery", title: String(format: "电量偏低 · %.0f%%", soc),
                                  detail: detail))
        }
        if let tires = snapshot.tires {
            for corner in CarCorner.allCases {
                guard let bar = tires[corner]?.bar else { continue }
                if bar < 2.0 {
                    list.append(HomeAlert(id: "tire-\(corner.rawValue)-low",
                                          title: "\(corner.label)胎压偏低 · \(String(format: "%.1f", bar)) bar",
                                          detail: "正常参考 2.3–2.6 bar，请检查轮胎并及时补气。"))
                } else if bar > 2.9 {
                    list.append(HomeAlert(id: "tire-\(corner.rawValue)-high",
                                          title: "\(corner.label)胎压偏高 · \(String(format: "%.1f", bar)) bar",
                                          detail: "请检查胎压，必要时放气到标准范围。"))
                }
            }
        }
        if let voltage = snapshot.telemetry?.voltage12v, voltage < 12.0 {
            list.append(HomeAlert(id: "12v", title: String(format: "12V 蓄电池电压偏低 · %.1f V", voltage),
                                  detail: "电压低于 12.0 V，长时间停放可能影响启动。"))
        }
        return list
    }

    private var alertIDs: [String] { alerts.map { $0.id } }

    private var locationLine: String {
        guard let loc = snapshot.location else { return "位置未知" }
        if let line = loc.displayPlaceLine { return line }
        return "位置未知"
    }

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header
                        .padding(.bottom, 2)

                    if snapshot.vehicle.online == false {
                        offlineStrip
                            .padding(.top, 8)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    hero
                        .padding(.top, 4)

                    quickSlots
                        .padding(.top, 10)

                    keyStatusStrip
                        .padding(.top, 10)

                    climateCard
                        .padding(.top, 10)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 96)
                .animation(.easeInOut(duration: 0.22), value: snapshot.vehicle.online)
            }
            .scrollBounceBehavior(.basedOnSize)
            .refreshable {
                await store.refreshSnapshot(showSpinner: true)
                store.showToast(store.lastError ?? "已刷新")
            }

            if showTrunkConfirm {
                trunkConfirmOverlay
            }
            if showAlertDialog, !alerts.isEmpty {
                alertDialogOverlay
            }
            if let scene = pendingEnableScene {
                enableSceneConfirmOverlay(scene)
            }
            if showReviewDialog && store.needsReview {
                reviewDialogOverlay
            }
        }
        .carModalActive(dialogVisible)
        .onChange(of: alertIDs) { _, ids in
            if !ids.isEmpty { showAlertDialog = true }
        }
        .onChange(of: snapshot.climate?.targetC) { _, target in
            if let target { CarClimateMemory.remember(target: target) }
        }
        .onChange(of: store.isWaking) { _, waking in
            wakeStartedAt = waking ? Date() : nil
        }
        .onChange(of: store.activeReceipt) { _, receipt in
            guard let receipt, receipt.isTerminal,
                  receipt.commandType.hasPrefix("seek.") || receipt.commandType == "seek" || receipt.label.contains("寻车") else { return }
            if receipt.status == .failed || receipt.status == .timeout || receipt.status == .needsReview {
                seeking = false
                seekTask?.cancel()
                seekTask = nil
            } else if receipt.status == .confirmed && receipt.commandType == "seek.stop" {
                seeking = false
                seekTask?.cancel()
                seekTask = nil
            }
            // seek.start confirmed 不立即复位，由 30 秒定时器结束；中途失败/超时会通过上面的分支立即复位
        }
        .sheet(item: $selectedTrip) { trip in
            TripDetailSheet(trip: trip)
                .carSheetSurface()
                .environmentObject(store)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.medium, .large])
                .presentationBackground(p.sheet)
        }
        .onDisappear { seekTask?.cancel() }
    }

    private var cacheBannerText: String {
        guard let date = snapshot.vehicle.lastSyncAt else { return "车辆离线，显示最近缓存" }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "车辆离线 · 缓存于 \(formatter.string(from: date))"
    }

    private var offlineStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                CarIcon("icon_wifi_off", size: 14).font(.system(size: 12, weight: .semibold))
                Text(cacheBannerText).font(.car(12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Button {
                    guard !store.isWaking else { return }
                    Task { await store.wakeUp() }
                } label: {
                    HStack(spacing: 6) {
                        if store.isWaking {
                            ProgressView().controlSize(.small).tint(p.accent)
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                let elapsed = max(0, Int(context.date.timeIntervalSince(wakeStartedAt ?? context.date)))
                                Text("唤醒中… \(elapsed)s")
                                    .font(.car(12, weight: .bold))
                                    .foregroundStyle(p.accent)
                                    .monospacedDigit()
                            }
                        } else {
                            Text("唤醒").font(.car(12, weight: .bold)).foregroundStyle(p.accent)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(store.isWaking)
                .accessibilityLabel(store.isWaking ? "正在唤醒车辆" : "唤醒车辆")
            }
        }
        .foregroundStyle(p.amber)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(minHeight: 34, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.amberSoft))
    }

    // MARK: - 顶栏（原型：型号 19pt，位置 11pt，图标 32×32，头像 34×34）

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(snapshot.vehicle.model ?? "飞凡 R7")
                        .font(.car(19, weight: .semibold))
                        .foregroundStyle(p.text)
                        .lineLimit(1)
                    CarOnlineDot(online: snapshot.vehicle.online)
                    Button {
                        refreshHome()
                    } label: {
                        if isSyncing {
                            ProgressView()
                                .controlSize(.small)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        } else {
                            CarIcon("icon_refresh", size: 16)
                                .foregroundStyle(p.text2)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isSyncing)
                    .accessibilityLabel(isSyncing ? "正在同步" : store.lastSyncText)
                    if !alerts.isEmpty {
                        Button {
                            showAlertDialog = true
                        } label: {
                            CarIcon("icon_alert", size: 15)
                                .foregroundStyle(p.amber)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("车辆需要关注：\(alerts.count) 项提醒")
                    }
                    if store.needsReview {
                        Button {
                            showReviewDialog = true
                        } label: {
                            CarIcon("icon_alert", size: 15)
                                .foregroundStyle(p.amber)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("待现场核实，点击查看")
                    }
                }
                Button {
                    openSheet(.parking)
                } label: {
                    HStack(spacing: 4) {
                        CarIcon("icon_pin", size: 12)
                        Text(locationLine)
                            .font(.car(11, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(p.text2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("车辆位置：\(locationLine)")
            }
            Spacer(minLength: 8)
            Button(action: openAccount) {
                HStack(spacing: 5) {
                    Text(account.isLoggedIn ? "我的" : "登录")
                        .font(.car(11, weight: .semibold))
                        .foregroundStyle(p.text2)
                    if account.isLoggedIn {
                        AvatarView(preset: account.avatarPreset, photo: account.avatarPhoto, size: 34)
                    } else {
                        ZStack {
                            Circle().fill(p.surface2)
                            CarIcon("icon_user", size: 16)
                                .foregroundStyle(p.text)
                        }
                        .frame(width: 34, height: 34)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(account.isLoggedIn ? "我的账号" : "未登录，去登录")
        }
        .frame(minHeight: 44)
    }

    // MARK: - Hero（续航左 / 钥匙右同一行，车模居中无大卡片）

    private var hero: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                rangeBlock
                Spacer(minLength: 8)
                keyButton
            }
            .padding(.horizontal, 2)

            carStage
                .padding(.top, 2)

            heroLogLine
                .padding(.top, 3)
        }
    }

    private var rangeBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(rangeText)
                    .font(.carNumber(48, weight: .bold))
                    .foregroundStyle(snapshot.lowBattery && snapshot.charging != true ? p.red : p.text)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("km")
                    .font(.car(13, weight: .semibold))
                    .foregroundStyle(p.text2)
            }
            HStack(spacing: 7) {
                CarBatteryBar(soc: snapshot.battery?.soc, charging: snapshot.charging == true, height: 5)
                    .frame(width: 92, height: 5)
                Text(socText)
                    .font(.car(12, weight: .bold))
                    .foregroundStyle(snapshot.charging == true ? p.mint : p.text2)
                    .monospacedDigit()
                if snapshot.charging == true {
                    HStack(spacing: 3) {
                        CarIcon("icon_bolt", size: 11)
                        Text(chargingInlineText)
                            .font(.car(10.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(p.mint)
                }
            }
            .frame(minHeight: 18)
            .padding(.top, 8)

            if let trip = store.latestTrip {
                Button {
                    selectedTrip = trip
                } label: {
                    HStack(spacing: 4) {
                        CarIcon("icon_route", size: 12)
                            .foregroundStyle(p.text3)
                        Text("上次行程 · \(trip.dateLabel) \(tripStartText(trip)) · \(formatKm(trip.distanceKm)) km")
                            .font(.car(11, weight: .medium))
                            .foregroundStyle(p.text2)
                            .lineLimit(1)
                    }
                    .frame(height: 20)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
                .accessibilityLabel("查看上次行程详情")
            } else {
                HStack(spacing: 4) {
                    CarIcon("icon_route", size: 12)
                        .foregroundStyle(p.text3)
                    Text("上次行程 · 暂无数据")
                        .font(.car(11, weight: .medium))
                        .foregroundStyle(p.text3)
                        .lineLimit(1)
                }
                .frame(height: 20)
                .padding(.top, 6)
                .accessibilityLabel("上次行程暂无数据")
            }
        }
    }

    private var keyColor: Color {
        let state = store.keyState
        return (state.connected && state.keyStatus == .active) ? p.accent : p.text2
    }

    private var keyButton: some View {
        Button {
            openSheet(.key)
        } label: {
            CarKeyGlyph(size: 22)
                .foregroundStyle(keyColor)
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 2)
        .accessibilityLabel("数字钥匙")
    }

    private var carStage: some View {
        Button {
            openVehicle()
        } label: {
            ZStack {
                // 原型：径向 glow + 底部阴影，车图居中（约 356×125），无白框；夜间叠加冷色轮廓光。
                if p.isDark {
                    Ellipse()
                        .fill(
                            RadialGradient(colors: [Color(hex: 0x9CC4FF).opacity(0.24), Color.clear],
                                           center: .center,
                                           startRadius: 24,
                                           endRadius: 190)
                        )
                        .frame(width: 332, height: 150)
                        .blur(radius: 16)
                        .offset(y: 2)
                }
                EllipticalGradient(colors: [p.glow, Color.clear],
                                   center: .center,
                                   startRadiusFraction: 0,
                                   endRadiusFraction: 0.82)
                    .frame(width: 320, height: 170)
                    .blur(radius: 10)
                    .offset(y: 8)

                Ellipse()
                    .fill(
                        RadialGradient(colors: [p.carShadow, p.carShadowSoft, Color.clear],
                                       center: .center,
                                       startRadius: 0,
                                       endRadius: 150)
                    )
                    .frame(width: 300, height: 24)
                    .blur(radius: 4)
                    .offset(y: 58)

                Image(p.isDark ? "R7Black" : "R7White")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 356, maxHeight: 125)
                    .shadow(color: p.carShadowSoft.opacity(p.isDark ? 1 : 0.55), radius: 16, x: 0, y: 12)
                    .shadow(color: p.isDark ? Color(hex: 0x9CC4FF).opacity(0.38) : .clear, radius: 18)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 176)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("车辆概览，点击查看车辆状态")
    }

    private var rangeText: String {
        guard let range = snapshot.battery?.rangeKm else { return "--" }
        return String(format: "%.0f", range)
    }

    private var chargingInlineText: String {
        if let remain = snapshot.battery?.remainMin, remain > 0 {
            return "充电中 · 约 \(remain) 分钟"
        }
        return "充电中"
    }

    private var socText: String {
        guard let soc = snapshot.battery?.soc else { return "--%" }
        return String(format: "%.0f%%", soc)
    }

    private func tripStartText(_ trip: TripsPayload.Trip) -> String {
        guard let startedAt = trip.startedAt else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: startedAt)
    }

    private func formatKm(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    // MARK: - 车模下方小字（胶囊 28pt，高 20 图标圆）

    @ViewBuilder
    private var heroLogLine: some View {
        if let op = store.lastOperation {
            Button {
                openSheet(.operationLog)
            } label: {
                HStack(spacing: 6) {
                    ZStack {
                        Circle().fill(logTint(op.status).opacity(0.14))
                            .frame(width: 20, height: 20)
                        CarIcon(logSymbol(op.status), size: 11)
                            .foregroundStyle(logTint(op.status))
                    }
                    Text("上次操作 · \(op.label)")
                        .font(.car(10.5, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .lineLimit(1)
                    Text(timeText(op.completedAt ?? op.acceptedAt))
                        .font(.car(10, weight: .bold))
                        .foregroundStyle(p.text3)
                        .monospacedDigit()
                }
                .padding(.leading, 4)
                .padding(.trailing, 10)
                .frame(height: 28)
                .background(Capsule().fill(p.surface))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("最近一次操作：\(op.label)")
        } else if let line = store.latestAppointmentLine {
            Button {
                openSmartPage(.travel, nil)
            } label: {
                HStack(spacing: 6) {
                    ZStack {
                        Circle().fill(p.accentSoft)
                            .frame(width: 20, height: 20)
                        CarIcon("icon_calendar", size: 11)
                            .foregroundStyle(p.accent)
                    }
                    Text(line)
                        .font(.car(10.5, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .lineLimit(1)
                }
                .padding(.leading, 4)
                .padding(.trailing, 10)
                .frame(height: 28)
                .background(Capsule().fill(p.surface))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("最近预约：\(line)")
        } else {
            EmptyView()
        }
    }

    private func logTint(_ status: CarCommandStatus) -> Color {
        switch status {
        case .confirmed: return p.mint
        case .failed: return p.red
        case .pending: return p.accent
        case .timeout, .needsReview: return p.amber
        }
    }

    private func logSymbol(_ status: CarCommandStatus) -> String {
        switch status {
        case .confirmed: return "icon_check"
        case .failed: return "icon_close"
        case .pending: return "icon_clock"
        case .timeout, .needsReview: return "icon_alert"
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    // MARK: - 四个快捷位（原型：无底盒，高 74，图标 48×48，单行 12pt 标签）

    private var quickSlots: some View {
        HStack(spacing: 0) {
            HoldOrTapButton(holdDuration: 0.6, onTap: {
                handleLockTap()
            }, onHold: {
                handleLockHold()
            }) {
                quickSlot(icon: lockIcon, title: lockTitle, active: locked == false, activeColor: p.accent, activeSoft: p.accentSoft, loading: lockPending)
            }
            .frame(maxWidth: .infinity)
            .allowsHitTesting(!lockPending)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(lockTitle)
            .accessibilityHint(locked == false ? "单击上锁，长按解锁" : "长按 0.6 秒解锁")

            Button {
                openSheet(.windows)
            } label: {
                quickSlot(icon: "icon_window", title: windowTitle, active: windowsOpen, activeColor: p.accent, activeSoft: p.accentSoft)
            }
            .buttonStyle(PressableButtonStyle())
            .frame(maxWidth: .infinity)
            .accessibilityLabel(windowTitle)
            .accessibilityHint("打开车窗控制")

            Button {
                if snapshot.security?.trunkOpen == true {
                    store.showToast("后备箱已打开，远程只支持开启")
                } else {
                    showTrunkConfirm = true
                }
            } label: {
                quickSlot(icon: "icon_trunk", title: trunkTitle, active: snapshot.security?.trunkOpen == true, activeColor: p.accent, activeSoft: p.accentSoft)
            }
            .buttonStyle(PressableButtonStyle())
            .frame(maxWidth: .infinity)
            .accessibilityLabel(trunkTitle)
            .accessibilityHint("打开后备箱")

            Button {
                toggleSeek()
            } label: {
                quickSlot(icon: "icon_horn_seek",
                          title: seeking ? "寻车中" : "寻车",
                          active: seeking, activeColor: p.accent, activeSoft: p.accentSoft,
                          loading: seekPending)
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(seekPending || (store.isCommandBusy && !seeking))
            .frame(maxWidth: .infinity)
            .accessibilityLabel(seekPending ? "寻车指令发送中" : (seeking ? "寻车中" : "寻车"))
            .accessibilityHint(seeking ? "再次点击停止" : "闪灯鸣笛")
        }
        .frame(height: 74)
    }

    private func quickSlot(icon: String, title: String, active: Bool, activeColor: Color, activeSoft: Color, loading: Bool = false) -> some View {
        VStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(active ? activeSoft : Color.clear)
                    .frame(width: 48, height: 48)
                if loading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(active ? activeColor : p.text)
                } else {
                    CarIcon(icon, size: 24)
                        .foregroundStyle(active ? activeColor : p.text)
                }
            }
            Text(title)
                .font(.car(12, weight: .semibold))
                .foregroundStyle(active ? activeColor : p.text2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 74, alignment: .top)
        .padding(.top, 2)
        .contentShape(Rectangle())
    }

    private var lockPending: Bool {
        biometricPending || (store.activeReceipt?.status == .pending && store.activeReceipt?.commandType == "lock")
    }

    private var lockIcon: String {
        switch locked {
        case .some(true): return "icon_lock"
        case .some(false): return "icon_unlock"
        case .none: return "icon_lock"
        }
    }

    private var lockTitle: String {
        switch locked {
        case .some(true): return "车门已锁"
        case .some(false): return "车门已解锁"
        case .none: return "车锁未知"
        }
    }

    private func handleLockTap() {
        if locked == false {
            store.send(.lock(locked: true))
        } else {
            store.showToast("长按 0.6 秒解锁")
        }
    }

    private func handleLockHold() {
        guard !biometricPending else { return }
        guard faceIDConfirmEnabled else {
            _ = store.send(.lock(locked: false))
            return
        }
        biometricPending = true
        Task { @MainActor in
            let ok = await BiometricGuard.authorize(reason: "验证以解锁车辆")
            biometricPending = false
            guard ok else {
                store.showToast("身份验证未通过，未发送解锁指令")
                return
            }
            _ = store.send(.lock(locked: false))
        }
    }

    private var windowStateValues: [Int] {
        guard let w = snapshot.security?.windows else { return [] }
        return [w.fl, w.fr, w.rl, w.rr].compactMap { $0 }
    }

    private var windowsOpen: Bool {
        windowStateValues.contains { $0 > 0 }
    }

    private var windowTitle: String {
        guard windowStateValues.count == 4 else { return "车窗未知" }
        if windowStateValues.allSatisfy({ $0 == 0 }) { return "车窗已关" }
        if windowStateValues.allSatisfy({ $0 == 1 }) { return "左前通风" }
        if windowStateValues.allSatisfy({ $0 == 2 }) { return "车窗全开" }
        return "车窗未关"
    }

    private var trunkTitle: String {
        switch snapshot.security?.trunkOpen {
        case .some(true): return "后备箱已开"
        case .some(false): return "后备箱已关"
        case .none: return "后备箱未知"
        }
    }

    private func toggleSeek() {
        if seeking {
            let adm = store.send(.seek(start: false, seconds: 0))
            if adm.isAccepted {
                seeking = false
                seekTask?.cancel()
                seekTask = nil
            }
        } else {
            guard !seekPending else { return }
            let adm = store.send(.seek(start: true, seconds: 30))
            guard adm.isAccepted else { return }
            seeking = true
            seekTask?.cancel()
            seekTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 30_200_000_000)
                if !Task.isCancelled { seeking = false }
            }
        }
    }

    // MARK: - 数字钥匙状态常驻条（核心卖点首页可见，点开数字钥匙弹层）

    private var keyStatusText: String {
        let key = store.keyState
        switch key.bleState {
        case .connecting: return "正在连接车辆…"
        case .scanning: return "正在寻找车辆…"
        default: break
        }
        if key.connected {
            var parts = ["已连接"]
            parts.append(key.passiveArmed ? "无感已开启" : "无感未开启")
            parts.append("灵敏度 \(key.sensitivity.label)")
            return parts.joined(separator: " · ")
        }
        return key.passiveArmed ? "无感已开启 · 未连接" : "未连接"
    }

    private var keyStatusIconColor: Color {
        let key = store.keyState
        if key.connected && key.keyStatus == .active { return p.accent }
        if key.bleState == .connecting || key.bleState == .scanning { return p.amber }
        return p.text2
    }

    private var keyStatusStrip: some View {
        Button {
            openSheet(.key)
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(p.surface2).frame(width: 34, height: 34)
                    if store.keyState.bleState == .connecting || store.keyState.bleState == .scanning {
                        ProgressView().controlSize(.small)
                    } else {
                        CarIcon("icon_key_bold", size: 16)
                            .foregroundStyle(keyStatusIconColor)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("数字钥匙")
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.text)
                    Text(keyStatusText)
                        .font(.car(10.5, weight: .medium))
                        .foregroundStyle(p.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                if store.keyState.connected && store.keyState.keyStatus == .active {
                    Text("正常")
                        .font(.car(10, weight: .bold))
                        .foregroundStyle(p.mint)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(p.mintSoft))
                }
                CarIcon("icon_chevron", size: 11)
                    .foregroundStyle(p.text3)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 50)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(p.surface)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.hairline, lineWidth: 1))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("数字钥匙，\(keyStatusText)")
        .accessibilityHint("打开数字钥匙设置")
    }

    // MARK: - 智慧空调摘要卡（原型 .cabin-panel）

    private var climateCard: some View {
        VStack(spacing: 2) {
            HStack {
                Button {
                    openSmartPage(.climate, nil)
                } label: {
                    Text("智慧空调")
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.text)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开智慧空调")
                Spacer()
                let schedule = scheduleSummary
                Button {
                    openSmartPage(.travel, nil)
                } label: {
                    HStack(spacing: 4) {
                        CarIcon("icon_calendar", size: 13)
                            .foregroundStyle(schedule.active ? p.accent : p.text3)
                        Text(schedule.text)
                            .font(.car(10.5, weight: .semibold))
                            .foregroundStyle(schedule.active ? p.text2 : p.text3)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 24)
                    .background(Capsule().fill(p.surface2))
                    .opacity(schedule.active ? 1 : 0.65)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(schedule.text)，查看智慧出行")
                Button { openSmartPage(.climate, nil) } label: {
                    CarIcon("icon_chevron", size: 11)
                        .foregroundStyle(p.text3)
                        .frame(width: 22, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开智慧空调")
            }
            .frame(height: 26)
            .padding(.leading, 8)
            .padding(.trailing, 4)

            HStack(spacing: 0) {
                // 空调开关：点击直接开/关；开启时沿用上一次记忆的温度。
                Button {
                    handleHomeClimateTap()
                } label: {
                    acColumn
                }
                .buttonStyle(.plain)
                .disabled(store.isCommandBusy)
                .accessibilityLabel(snapshot.climate?.power == true ? "关闭空调" : "开启空调，沿用上次温度")

                Button {
                    openSmartPage(.climate, nil)
                } label: {
                    tempColumn
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开智慧空调调整目标温度")

                sceneColumn(key: "summer")
                sceneColumn(key: "winter")
            }
            .frame(height: 64)
            .padding(.top, 4)
        }
        .padding(.top, 8)
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(p.surface))
    }

    private var acIsOn: Bool { snapshot.climate?.power == true }

    /// 首页智慧空调卡右上角的预约胶囊：单场景显示「已预约 冬日 3 个」，多场景显示名称列表。
    private var scheduleSummary: (text: String, active: Bool) {
        let active = store.scenes.filter { $0.isAppointmentOn && $0.enabledPeriodCount > 0 }
        if active.isEmpty {
            return store.scenes.contains { $0.isAppointmentOn } ? ("已预约", true) : ("未预约", false)
        }
        func shortName(_ scene: TravelScene) -> String {
            if scene.sceneCode == "summer" || scene.name.contains("夏") { return "夏日" }
            if scene.sceneCode == "winter" || scene.name.contains("冬") { return "冬日" }
            return scene.name.replacingOccurrences(of: "出行", with: "")
        }
        if active.count == 1 {
            return ("已预约 \(shortName(active[0])) \(active[0].enabledPeriodCount) 个", true)
        }
        return ("已预约 \(active.map(shortName).joined(separator: "、"))", true)
    }

    private var acColumn: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(acIsOn ? p.accentSoft : p.surface2)
                    .frame(width: 30, height: 30)
                if store.isCommandBusy {
                    ProgressView().controlSize(.small).tint(acIsOn ? p.accent : p.text2)
                } else {
                    CarIcon("icon_power", size: 18)
                        .foregroundStyle(acIsOn ? p.accent : p.text2)
                }
            }
            Text(climateTitle)
                .font(.car(11, weight: .semibold))
                .foregroundStyle(acIsOn ? p.accent : p.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private var tempColumn: some View {
        VStack(spacing: 3) {
            Text(targetTempText)
                .font(.carNumber(19, weight: .bold))
                .foregroundStyle(acIsOn ? p.accent : p.text3)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(height: 30)
            Text("目标温度")
                .font(.car(9.5, weight: .medium))
                .foregroundStyle(p.text2)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private var climateTitle: String {
        switch snapshot.climate?.power {
        case .some(true): return "空调已开"
        case .some(false): return "空调已关"
        case .none: return "空调未知"
        }
    }

    private var targetTempText: String {
        if snapshot.climate?.power == true, let temp = snapshot.climate?.targetC {
            return String(format: "%.1f°C", temp)
        }
        return "--"
    }

    private func handleHomeClimateTap() {
        if snapshot.climate?.power == true {
            store.send(.climatePower(on: false))
            return
        }
        let target = rememberedClimateTarget
        let current = snapshot.climate?.targetC
        if let current, abs(current - target) < 0.01 {
            store.send(.climatePower(on: true))
        } else {
            store.sendSequence([.climatePower(on: true), .climateTarget(celsius: target)])
        }
    }

    private func sceneColumn(key: String) -> some View {
        let scene = store.scenes.first { $0.sceneCode == key || $0.name.contains(key == "summer" ? "夏" : "冬") }
        let isSummer = key == "summer"
        let active = scene?.isRunning == true
        let reserved = scene?.isAppointmentOn == true
        let syncing = (scene.map { store.syncingSceneId == $0.sceneId } ?? false)
            || (scene?.sceneId != nil && enablingSceneId == scene?.sceneId)
        let tint: Color = isSummer ? p.cool : p.warm
        let soft: Color = isSummer ? p.coolSoft : p.warmSoft
        // 图标：未预约/已预约都灰色；运行中/已开启才彩色
        let iconBg: Color = active ? soft : p.surface2
        let iconFg: Color = active ? tint : p.text2
        let subtitle: String = active ? "备车中" : (reserved ? "已预约" : "待开启")
        let subtitleColor: Color = active ? tint : (reserved ? p.text : p.text2)
        let subtitleWeight: Font.Weight = (active || reserved) ? .bold : .medium
        let sceneName = isSummer ? "夏日出行" : "冬日出行"
        let a11yLabel: String
        if active {
            a11yLabel = "\(sceneName)备车中"
        } else if reserved {
            a11yLabel = "立即开启\(sceneName)，已预约"
        } else {
            a11yLabel = "立即开启\(sceneName)"
        }
        return Button {
            handleSceneTap(scene)
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .fill(iconBg)
                        .frame(width: 30, height: 30)
                    if syncing {
                        ProgressView().controlSize(.small).tint(iconFg)
                    } else {
                        CarIcon(isSummer ? "icon_sun" : "icon_snow", size: 18)
                            .foregroundStyle(iconFg)
                    }
                }
                Text(sceneName)
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(subtitle)
                    .font(.car(9.5, weight: subtitleWeight))
                    .foregroundStyle(subtitleColor)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(syncing || store.isCommandBusy)
        .accessibilityLabel(a11yLabel)
    }

    private func handleSceneTap(_ scene: TravelScene?) {
        guard let scene else {
            openSmartPage(.travel, nil)
            return
        }
        if enablingSceneId != nil { return }
        // 正在备车时点卡片进详情查看/关闭；其余情况询问是否立即执行场景动作（不是开启预约）。
        if scene.isRunning {
            openSmartPage(.travel, scene.sceneId)
            return
        }
        if skipSceneEnableConfirm {
            startRunScene(scene)
        } else {
            dontRemindEnableScene = false
            pendingEnableScene = scene
        }
    }

    private func startRunScene(_ scene: TravelScene) {
        guard enablingSceneId == nil else { return }
        enablingSceneId = scene.sceneId
        Task { @MainActor in
            let result = await CarSceneActions.runNow(scene, store: store)
            enablingSceneId = nil
            store.showToast(result.summary)
        }
    }

    private func enableSceneConfirmOverlay(_ scene: TravelScene) -> some View {
        let isSummer = scene.sceneCode == "summer" || scene.name.contains("夏")
        let tint: Color = isSummer ? p.cool : p.warm
        return ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { pendingEnableScene = nil }
            VStack(spacing: 14) {
                CarIcon(isSummer ? "icon_sun" : "icon_snow", size: 28)
                    .foregroundStyle(tint)
                Text("立即开启\(scene.name)？").font(.car(18, weight: .bold)).foregroundStyle(p.text)
                Text("将立即执行「\(scene.name)」场景，车辆会按场景设置调节空调与座椅，约 10 分钟后自动结束。")
                    .font(.car(13))
                    .foregroundStyle(p.text2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    dontRemindEnableScene.toggle()
                } label: {
                    HStack(spacing: 8) {
                        CarCheckSquare(selected: dontRemindEnableScene)
                        Text("不再提醒").font(.car(13, weight: .medium)).foregroundStyle(p.text2)
                        Spacer()
                    }
                    .frame(minHeight: 36)
                }
                .buttonStyle(.plain)
                HStack(spacing: 10) {
                    Button("取消") { pendingEnableScene = nil }
                        .buttonStyle(CarSecondaryButtonStyle())
                    Button("立即开启") {
                        let target = scene
                        if dontRemindEnableScene { skipSceneEnableConfirm = true }
                        pendingEnableScene = nil
                        startRunScene(target)
                    }
                    .buttonStyle(CarPrimaryButtonStyle())
                }
            }
            .padding(22)
            .frame(maxWidth: 320)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(p.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.line2, lineWidth: 1))
            .padding(.horizontal, 36)
        }
        .transition(.opacity)
    }

    // MARK: - 车况提醒

    private var alertDialogOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { showAlertDialog = false }
            VStack(spacing: 14) {
                CarIcon("icon_alert", size: 28)
                    .foregroundStyle(p.amber)
                Text("车辆需要关注").font(.car(18, weight: .bold)).foregroundStyle(p.text)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(alerts) { alert in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(alert.title).font(.car(13, weight: .semibold)).foregroundStyle(p.text)
                            Text(alert.detail)
                                .font(.car(12))
                                .foregroundStyle(p.text2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
                HStack(spacing: 10) {
                    Button("知道了") { showAlertDialog = false }
                        .buttonStyle(CarSecondaryButtonStyle())
                    Button("查看车辆") {
                        showAlertDialog = false
                        openVehicle()
                    }
                    .buttonStyle(CarPrimaryButtonStyle())
                }
            }
            .padding(22)
            .frame(maxWidth: 320)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(p.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.line2, lineWidth: 1))
            .padding(.horizontal, 36)
        }
        .transition(.opacity)
    }

    private var reviewDialogOverlay: some View {
        CarConfirmDialog(
            title: "待现场核实：\(store.blockedLabel ?? "上一条指令")",
            message: store.reviewDescription ?? "结果未确认，请现场核实后再继续操作",
            actions: [
                CarDialogAction(title: "稍后处理") {
                    showReviewDialog = false
                },
                CarDialogAction(title: "已现场核实", role: .primary) {
                    store.acknowledgeReview()
                    showReviewDialog = false
                }
            ],
            onDismiss: { showReviewDialog = false }
        )
    }

    // MARK: - 后备箱确认

    private var trunkConfirmOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { showTrunkConfirm = false }
            VStack(spacing: 14) {
                CarIcon("icon_trunk", size: 30)
                    .foregroundStyle(p.accent)
                Text("打开后备箱？").font(.car(18, weight: .bold)).foregroundStyle(p.text)
                Text("远程只支持开启。请确认车后无人和障碍物，再按住按钮打开。")
                    .font(.car(13))
                    .foregroundStyle(p.text2)
                    .multilineTextAlignment(.center)
                HoldOrTapButton(holdDuration: 0.8, onTap: {
                    store.showToast("请按住按钮不放")
                }, onHold: {
                    showTrunkConfirm = false
                    guard faceIDConfirmEnabled else {
                        _ = store.send(.trunkOpen)
                        return
                    }
                    guard !biometricPending else { return }
                    biometricPending = true
                    Task { @MainActor in
                        let ok = await BiometricGuard.authorize(reason: "验证以打开后备箱")
                        biometricPending = false
                        guard ok else {
                            store.showToast("身份验证未通过，未发送后备箱指令")
                            return
                        }
                        _ = store.send(.trunkOpen)
                    }
                }) {
                    Text("按住打开")
                        .font(.car(15, weight: .semibold))
                        .foregroundStyle(p.accentInk)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.accent))
                }
                Button("取消") { showTrunkConfirm = false }
                    .font(.car(14, weight: .semibold))
                    .foregroundStyle(p.text2)
                    .frame(minHeight: 40)
            }
            .padding(22)
            .frame(maxWidth: 320)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(p.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.line2, lineWidth: 1))
            .padding(.horizontal, 36)
        }
        .transition(.opacity)
    }
}
