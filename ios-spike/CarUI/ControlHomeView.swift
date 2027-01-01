import SwiftUI

struct AvatarView: View {
    let preset: Int
    let photo: Data?
    var size: CGFloat = 36

    private static let gradients: [[Color]] = [
        [Color(hex: 0x6EA8FF), Color(hex: 0x3D66E8)],
        [Color(hex: 0x4FE0AA), Color(hex: 0x1F9E7A)],
        [Color(hex: 0xFFB066), Color(hex: 0xE0642C)],
        [Color(hex: 0xB58CFF), Color(hex: 0x6D48D8)],
        [Color(hex: 0xFF8FA3), Color(hex: 0xD9486A)],
        [Color(hex: 0x5FD0FF), Color(hex: 0x1F7FC8)]
    ]
    private static let symbols = ["car.fill", "bolt.fill", "leaf.fill", "moon.stars.fill", "flame.fill", "drop.fill"]

    var body: some View {
        Group {
            if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                let index = ((preset % Self.gradients.count) + Self.gradients.count) % Self.gradients.count
                LinearGradient(colors: Self.gradients[index], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(
                        Image(systemName: Self.symbols[index])
                            .font(.system(size: size * 0.42, weight: .bold))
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
    @State private var selectedTrip: TripsPayload.Trip?
    @State private var showAlertDialog = false
    @State private var pendingEnableScene: TravelScene?
    @State private var enablingSceneId: Int64?
    @State private var dontRemindEnableScene = false
    @AppStorage("car.travel.skipSceneEnableConfirm") private var skipSceneEnableConfirm = false

    private var snapshot: CarSnapshot { store.snapshot }
    private var rememberedClimateTarget: Double {
        CarClimateMemory.lastTarget(fallback: snapshot.climate?.targetC)
    }
    private var locked: Bool? { snapshot.security?.locked }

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
        let parts = [loc.title, loc.parkedLabel].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? "位置未知" : parts.joined(separator: " · ")
    }

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    header
                    if snapshot.vehicle.online == false { offlineStrip }
                    rangeBlock
                    carHero
                    heroLogLine
                    quickSlots
                    climateCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)

            if showTrunkConfirm {
                trunkConfirmOverlay
            }
            if showAlertDialog, !alerts.isEmpty {
                alertDialogOverlay
            }
            if let scene = pendingEnableScene {
                enableSceneConfirmOverlay(scene)
            }
        }
        .onChange(of: alertIDs) { _, ids in
            if !ids.isEmpty { showAlertDialog = true }
        }
        .onChange(of: snapshot.climate?.targetC) { _, target in
            if let target { CarClimateMemory.remember(target: target) }
        }
        .sheet(item: $selectedTrip) { trip in
            TripDetailSheet(trip: trip)
                .environmentObject(store)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.medium, .large])
                .presentationBackground(p.sheet)
        }
        .onDisappear { seekTask?.cancel() }
    }

    private var offlineStrip: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash").font(.system(size: 12, weight: .semibold))
            Text("车辆离线，显示最近缓存").font(.car(12, weight: .semibold))
            Spacer(minLength: 4)
            Button {
                Task { await store.wakeUp() }
            } label: {
                Text("唤醒").font(.car(12, weight: .bold)).foregroundStyle(p.accent)
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(p.amber)
        .padding(.horizontal, 12)
        .frame(minHeight: 34)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.amberSoft))
    }

    // MARK: - 顶栏

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(snapshot.vehicle.model ?? "飞凡 R7")
                        .font(.car(23, weight: .heavy))
                        .foregroundStyle(p.text)
                    CarOnlineDot(online: snapshot.vehicle.online)
                    Button {
                        guard !syncing else { return }
                        syncing = true
                        Task {
                            await store.refreshSnapshot(showSpinner: true)
                            syncing = false
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(p.text2)
                            .frame(width: 34, height: 30)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(syncing ? "正在同步" : store.lastSyncText)
                    if !alerts.isEmpty {
                        Button {
                            showAlertDialog = true
                        } label: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(p.amber)
                                .frame(width: 34, height: 30)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("车辆需要关注：\(alerts.count) 项提醒")
                    }
                }
                Button {
                    openSheet(.parking)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 12, weight: .semibold))
                        Text(locationLine)
                            .font(.car(13, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(p.text2)
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Button(action: openAccount) {
                if account.isLoggedIn {
                    AvatarView(preset: account.avatarPreset, photo: account.avatarPhoto, size: 38)
                } else {
                    Image(systemName: "person")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(p.text)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(p.surface2))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(account.isLoggedIn ? "我的账号" : "未登录，去登录")
        }
    }

    // MARK: - 续航与电量

    private var rangeBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(rangeText)
                    .font(.carNumber(62, weight: .heavy))
                    .foregroundStyle(snapshot.lowBattery && snapshot.charging != true ? p.red : p.text)
                    .contentTransition(.numericText())
                Text("km")
                    .font(.car(16, weight: .semibold))
                    .foregroundStyle(p.text2)
            }
            HStack(spacing: 10) {
                CarBatteryBar(soc: snapshot.battery?.soc, charging: snapshot.charging == true)
                    .frame(maxWidth: 170)
                HStack(spacing: 4) {
                    if snapshot.charging == true {
                        Image(systemName: "bolt.fill").font(.system(size: 11, weight: .bold))
                    }
                    Text(socText).font(.car(13, weight: .bold))
                }
                .foregroundStyle(snapshot.charging == true ? p.mint : p.text2)
                if snapshot.charging == true {
                    Text(chargingInlineText)
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.mint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
            }
            if let trip = store.latestTrip {
                Button {
                    selectedTrip = trip
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.swap").font(.system(size: 11, weight: .semibold))
                        Text("上次行程 · \(trip.dateLabel) \(tripStartText(trip)) · \(formatKm(trip.distanceKm)) km")
                            .font(.car(12, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(p.text2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("查看上次行程详情")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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

    // MARK: - 车模与钥匙

    private var keyColor: Color {
        let state = store.keyState
        return (state.connected && state.keyStatus == .active) ? p.accent : p.text3
    }

    private var carHero: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                openVehicle()
            } label: {
                ZStack {
                    RadialGradient(colors: [p.accent.opacity(p.isDark ? 0.28 : 0.16), .clear],
                                   center: .center, startRadius: 8, endRadius: 190)
                        .frame(height: 200)
                    Image(p.isDark ? "R7Black" : "R7White")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .shadow(color: .black.opacity(p.isDark ? 0.55 : 0.18), radius: 18, y: 12)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 196)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("车辆概览，点击查看车辆状态")

            // 34×34 透明点按区，无外框/底色/绿点；中心与右上角头像水平对齐。
            Button {
                openSheet(.key)
            } label: {
                CarKeyGlyph(size: 23)
                    .foregroundStyle(keyColor)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
            .padding(.trailing, 2)
            .accessibilityLabel("数字钥匙")
        }
    }

    // MARK: - 车模下方小字

    @ViewBuilder
    private var heroLogLine: some View {
        if let op = store.lastOperation {
            Button {
                openSheet(.operationLog)
            } label: {
                HStack(spacing: 6) {
                    ZStack {
                        Circle().fill(logTint(op.status).opacity(0.14)).frame(width: 20, height: 20)
                        Image(systemName: logSymbol(op.status))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(logTint(op.status))
                    }
                    Text(op.label)
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .lineLimit(1)
                    Text(timeText(op.completedAt ?? op.acceptedAt))
                        .font(.car(10, weight: .bold))
                        .foregroundStyle(p.text3)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(p.surface))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("最近一次操作")
        } else if let line = store.latestAppointmentLine {
            Button {
                openSmartPage(.travel, nil)
            } label: {
                HStack(spacing: 6) {
                    ZStack {
                        Circle().fill(p.accentSoft).frame(width: 20, height: 20)
                        Image(systemName: "calendar")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(p.accent)
                    }
                    Text(line)
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(p.surface))
            }
            .buttonStyle(PressableButtonStyle())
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
        case .confirmed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        case .pending: return "clock.fill"
        case .timeout, .needsReview: return "exclamationmark.triangle.fill"
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    // MARK: - 四个快捷位

    private var quickSlots: some View {
        HStack(spacing: 8) {
            HoldOrTapButton(holdDuration: 0.6, onTap: {
                handleLockTap()
            }, onHold: {
                handleLockHold()
            }) {
                quickSlot(icon: lockIcon, title: lockTitle, subtitle: locked == false ? "单击上锁 · 长按解锁" : "长按 0.6 秒解锁", active: locked == false)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(lockTitle)

            Button {
                openSheet(.windows)
            } label: {
                quickSlot(icon: "rectangle.split.3x1", title: windowTitle, subtitle: "全关 / 透气 / 全开", active: windowsOpen)
            }
            .buttonStyle(PressableButtonStyle())

            Button {
                if snapshot.security?.trunkOpen == true {
                    store.showToast("后备箱已打开，远程只支持开启")
                } else {
                    showTrunkConfirm = true
                }
            } label: {
                quickSlot(icon: "car.rear", title: trunkTitle, subtitle: "需按住确认", active: snapshot.security?.trunkOpen == true)
            }
            .buttonStyle(PressableButtonStyle())

            Button {
                toggleSeek()
            } label: {
                quickSlot(icon: seeking ? "dot.radiowaves.left.and.right" : "megaphone", title: seeking ? "寻车中" : "寻车",
                          subtitle: seeking ? "再点停止" : "闪灯鸣笛", active: seeking)
            }
            .buttonStyle(PressableButtonStyle())
        }
    }

    private func quickSlot(icon: String, title: String, subtitle: String, active: Bool) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(active ? p.accent : p.text)
                .frame(height: 28)
            Text(title)
                .font(.car(13, weight: .semibold))
                .foregroundStyle(p.text)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.car(10, weight: .medium))
                .foregroundStyle(p.text3)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 88)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.surface2))
        .contentShape(Rectangle())
    }

    private var lockIcon: String {
        switch locked {
        case .some(true): return "lock.fill"
        case .some(false): return "lock.open.fill"
        case .none: return "lock"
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
        store.send(.lock(locked: false))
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
            seeking = false
            seekTask?.cancel()
            store.send(.seek(start: false, seconds: 0))
        } else {
            seeking = true
            store.send(.seek(start: true, seconds: 3))
            seekTask?.cancel()
            seekTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 3_200_000_000)
                if !Task.isCancelled { seeking = false }
            }
        }
    }

    // MARK: - 智慧空调摘要卡

    private var climateCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text("智慧空调").font(.car(15, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                Button {
                    openSmartPage(.climate, nil)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(p.text3)
                        .frame(width: 32, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开智慧空调与智慧出行")
            }

            HStack(alignment: .top, spacing: 4) {
                // 空调开关：点击直接开/关；开启时沿用上一次记忆的温度。
                Button {
                    handleHomeClimateTap()
                } label: {
                    summaryColumn(icon: "power", title: climateTitle,
                                  subtitle: climateSubtitle, tint: snapshot.climate?.power == true ? p.accent : p.text2,
                                  highlighted: snapshot.climate?.power == true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(snapshot.climate?.power == true ? "关闭空调" : "开启空调，沿用上次温度")

                Button {
                    openSmartPage(.climate, nil)
                } label: {
                    summaryColumn(icon: "thermometer.medium", title: targetTempText, subtitle: "目标温度", tint: p.text2, highlighted: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开智慧空调调整目标温度")

                sceneColumn(key: "summer")
                sceneColumn(key: "winter")
            }
        }
        .carCard(padding: 14, radius: 24)
    }

    private var climateTitle: String {
        switch snapshot.climate?.power {
        case .some(true): return "空调已开"
        case .some(false): return "空调已关"
        case .none: return "空调未知"
        }
    }

    private var climateSubtitle: String {
        "空调"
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

    private func summaryColumn(icon: String, title: String, subtitle: String, tint: Color, highlighted: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(Circle().fill(highlighted ? p.accentSoft : p.surface2))
            Text(title)
                .font(.car(12, weight: .bold))
                .foregroundStyle(p.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(subtitle)
                .font(.car(10, weight: .medium))
                .foregroundStyle(p.text3)
        }
        .frame(maxWidth: .infinity)
    }

    private func sceneColumn(key: String) -> some View {
        let scene = store.scenes.first { $0.sceneCode == key || $0.name.contains(key == "summer" ? "夏" : "冬") }
        let isSummer = key == "summer"
        let active = scene?.isRunning == true
        let reserved = scene?.isAppointmentOn == true
        let syncing = (scene.map { store.syncingSceneId == $0.sceneId } ?? false)
            || (scene?.sceneId != nil && enablingSceneId == scene?.sceneId)
        // 未预约与已预约都用灰色图标，只有文字区分「待开启 / 已预约」；执行中才用场景彩色。
        let tint: Color = active ? (isSummer ? p.cool : p.warm) : p.text3
        let subtitle: String = active ? "备车中" : (reserved ? "已预约" : "待开启")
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
            VStack(spacing: 6) {
                Group {
                    if syncing {
                        ProgressView().controlSize(.small).tint(tint)
                    } else {
                        Image(systemName: isSummer ? "sun.max.fill" : "snowflake")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(tint)
                    }
                }
                .frame(width: 38, height: 38)
                .background(Circle().fill(active ? (isSummer ? p.coolSoft : p.warmSoft) : p.surface2))
                Text(isSummer ? "夏日出行" : "冬日出行")
                    .font(.car(12, weight: .bold))
                    .foregroundStyle(p.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(subtitle)
                    .font(.car(10, weight: .medium))
                    .foregroundStyle(active ? tint : p.text3)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(syncing)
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
                Image(systemName: isSummer ? "sun.max.fill" : "snowflake")
                    .font(.system(size: 26, weight: .semibold))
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
                        Image(systemName: dontRemindEnableScene ? "checkmark.square.fill" : "square")
                            .foregroundStyle(dontRemindEnableScene ? p.accent : p.text2)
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
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 26, weight: .semibold))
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

    // MARK: - 后备箱确认

    private var trunkConfirmOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { showTrunkConfirm = false }
            VStack(spacing: 14) {
                Image(systemName: "car.rear")
                    .font(.system(size: 28, weight: .semibold))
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
                    store.send(.trunkOpen)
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
