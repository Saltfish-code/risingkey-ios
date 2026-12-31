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

    @State private var showTrunkConfirm = false
    @State private var seeking = false
    @State private var seekTask: Task<Void, Never>?
    @State private var syncing = false

    private var snapshot: CarSnapshot { store.snapshot }
    private var locked: Bool? { snapshot.security?.locked }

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

            if showTrunkConfirm {
                trunkConfirmOverlay
            }
        }
        .onDisappear { seekTask?.cancel() }
    }

    // MARK: - 顶栏

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(snapshot.vehicle.model ?? "飞凡 R7")
                        .font(.system(size: 23, weight: .heavy))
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
                }
                Button {
                    openSheet(.parking)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 12, weight: .semibold))
                        Text(locationLine)
                            .font(.system(size: 13, weight: .medium))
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
                    Image(systemName: "person.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(p.text2)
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
                    .font(.system(size: 62, weight: .heavy, design: .rounded))
                    .foregroundStyle(snapshot.lowBattery && !snapshot.charging ? p.red : p.text)
                    .contentTransition(.numericText())
                Text("km")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(p.text2)
            }
            HStack(spacing: 10) {
                CarBatteryBar(soc: snapshot.battery?.soc, charging: snapshot.charging)
                    .frame(maxWidth: 170)
                HStack(spacing: 4) {
                    if snapshot.charging {
                        Image(systemName: "bolt.fill").font(.system(size: 11, weight: .bold))
                    }
                    Text(socText).font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(snapshot.charging ? p.mint : p.text2)
                if snapshot.charging, let remain = snapshot.battery?.remainMin, remain > 0 {
                    Text("充电中 · 约 \(remain) 分钟")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(p.mint)
                }
                Spacer(minLength: 0)
            }
            if let trip = store.latestTrip {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.triangle.swap").font(.system(size: 11, weight: .semibold))
                    Text("上次行程 · \(trip.dateLabel) \(tripStartText(trip)) · \(formatKm(trip.distanceKm)) km")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(p.text2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rangeText: String {
        guard let range = snapshot.battery?.rangeKm else { return "--" }
        return String(format: "%.0f", range)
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

    private var carHero: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                RadialGradient(colors: [p.accent.opacity(p.isDark ? 0.28 : 0.16), .clear],
                               center: .center, startRadius: 8, endRadius: 190)
                    .frame(height: 200)
                Image("R7")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .shadow(color: .black.opacity(p.isDark ? 0.55 : 0.18), radius: 18, y: 12)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 196)

            Button {
                openSheet(.key)
            } label: {
                Image(systemName: keyIcon)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(keyColor)
                    .frame(width: 38, height: 38)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("数字钥匙")
        }
    }

    private var keyIcon: String {
        store.keyState.canSendRKE ? "key.fill" : "key"
    }

    private var keyColor: Color {
        let state = store.keyState
        return (state.canSendRKE && state.keyStatus == .active) ? p.accent : p.text3
    }

    // MARK: - 车模下方小字

    @ViewBuilder
    private var heroLogLine: some View {
        if let op = store.lastOperation {
            Button {
                openSheet(.operationLog)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: logSymbol(op.status)).font(.system(size: 11, weight: .bold))
                    Text("\(op.label) · \(timeText(op.completedAt ?? op.acceptedAt))")
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundStyle(p.text2)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.surface2))
            }
            .buttonStyle(.plain)
        } else if let line = store.latestAppointmentLine {
            Button {
                openSmartPage(.travel, nil)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "calendar").font(.system(size: 11, weight: .bold))
                    Text(line).font(.system(size: 12, weight: .medium)).lineLimit(1)
                }
                .foregroundStyle(p.text2)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.surface2))
            }
            .buttonStyle(.plain)
        } else {
            Text("暂无操作记录")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(p.text3)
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
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(p.text)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.system(size: 10, weight: .medium))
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
                Text("智慧空调").font(.system(size: 15, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                Button {
                    openSmartPage(.travel, nil)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar").font(.system(size: 11, weight: .semibold))
                        Text(appointmentPillText).font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(p.text2)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.surface2))
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .top, spacing: 4) {
                Button {
                    openSmartPage(.climate, nil)
                } label: {
                    summaryColumn(icon: "power", title: snapshot.climate?.power == true ? "空调已开" : (snapshot.climate?.power == false ? "空调已关" : "空调未知"),
                                  subtitle: "空调", tint: snapshot.climate?.power == true ? p.accent : p.text2,
                                  highlighted: snapshot.climate?.power == true)
                }
                .buttonStyle(.plain)

                summaryColumn(icon: "thermometer.medium", title: targetTempText, subtitle: "目标温度", tint: p.text2, highlighted: false)

                sceneColumn(key: "summer")
                sceneColumn(key: "winter")
            }
        }
        .carCard(padding: 14, radius: 24)
    }

    private var appointmentPillText: String {
        let scenes = store.scenes
        guard !scenes.isEmpty else { return "未预约" }
        let short: (TravelScene) -> String = { $0.name.replacingOccurrences(of: "出行", with: "") }
        let running = scenes.filter { $0.isRunning }
        if !running.isEmpty { return "备车中 " + running.map(short).joined(separator: "·") }
        let reserved = scenes.filter { $0.isAppointmentOn }
        if reserved.isEmpty { return "未预约" }
        let names = Array(Set(reserved.map(short))).sorted()
        return "已预约 " + names.joined(separator: "·")
    }

    private var targetTempText: String {
        guard snapshot.climate?.power == true, let temp = snapshot.climate?.targetC else { return "--" }
        return String(format: "%.1f°C", temp)
    }

    private func summaryColumn(icon: String, title: String, subtitle: String, tint: Color, highlighted: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(Circle().fill(highlighted ? p.accentSoft : p.surface2))
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(p.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(subtitle)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(p.text3)
        }
        .frame(maxWidth: .infinity)
    }

    private func sceneColumn(key: String) -> some View {
        let scene = store.scenes.first { $0.sceneCode == key || $0.name.contains(key == "summer" ? "夏" : "冬") }
        let isSummer = key == "summer"
        let active = scene?.isRunning == true
        let reserved = scene?.isAppointmentOn == true
        let tint: Color = active ? (isSummer ? p.cool : p.warm) : (reserved ? p.text2 : p.text3)
        let subtitle: String = active ? "备车中" : (reserved ? "已预约" : "待开启")
        return Button {
            openSmartPage(.travel, scene?.sceneId)
        } label: {
            VStack(spacing: 6) {
                Image(systemName: isSummer ? "sun.max.fill" : "snowflake")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(active ? (isSummer ? p.coolSoft : p.warmSoft) : p.surface2))
                Text(isSummer ? "夏日出行" : "冬日出行")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(p.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(subtitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(active ? tint : p.text3)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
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
                Text("打开后备箱？").font(.system(size: 18, weight: .bold)).foregroundStyle(p.text)
                Text("远程只支持开启。请确认车后无人和障碍物，再按住按钮打开。")
                    .font(.system(size: 13))
                    .foregroundStyle(p.text2)
                    .multilineTextAlignment(.center)
                HoldOrTapButton(holdDuration: 0.8, onTap: {
                    store.showToast("请按住按钮不放")
                }, onHold: {
                    showTrunkConfirm = false
                    store.send(.trunkOpen)
                }) {
                    Text("按住打开")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(p.accentInk)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.accent))
                }
                Button("取消") { showTrunkConfirm = false }
                    .font(.system(size: 14, weight: .semibold))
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
