import SwiftUI

struct SmartClimateRootView: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    let initialTab: SmartPageTab
    let initialSceneId: Int64?

    @State private var tab: SmartPageTab = .climate
    @State private var selectedSceneId: Int64?
    @State private var didInit = false

    var body: some View {
        ZStack(alignment: .top) {
            p.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                if store.service.isMock {
                    CarPreviewStrip(isMock: true)
                }
                Group {
                    if tab == .climate {
                        ClimatePageView()
                    } else {
                        TravelRootView(selectedSceneId: $selectedSceneId)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            VStack(spacing: 8) {
                CarReviewBanner()
                CarReceiptOverlay()
            }
            .animation(.easeOut(duration: 0.2), value: store.activeReceipt)
        }
        .overlay(alignment: .bottom) {
            CarToastLayer(bottomPadding: 18)
                .animation(.easeOut(duration: 0.2), value: store.toast)
        }
        .onAppear {
            guard !didInit else { return }
            didInit = true
            tab = initialTab
            selectedSceneId = initialSceneId
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(p.text)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(p.surface2))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("返回")

            HStack(spacing: 4) {
                tabButton(.climate, "智慧空调")
                tabButton(.travel, "智慧出行")
            }
            .padding(3)
            .background(Capsule().fill(p.surface2))

            Spacer()

            if tab == .climate {
                Text(climatePill)
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(store.snapshot.climate?.power == true ? p.accent : p.text2)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.surface2))
                    .lineLimit(1)
            }
        }
    }

    private var climatePill: String {
        let climate = store.snapshot.climate
        guard climate?.power == true else { return "空调已关" }
        if let target = climate?.targetC { return String(format: "空调已开 · %.1f°C", target) }
        return "空调已开"
    }

    private func tabButton(_ target: SmartPageTab, _ title: String) -> some View {
        Button {
            tab = target
            if target == .travel && selectedSceneId == nil { selectedSceneId = nil }
        } label: {
            Text(title)
                .font(.car(13, weight: .semibold))
                .foregroundStyle(tab == target ? p.text : p.text2)
                .padding(.horizontal, 14)
                .frame(minHeight: 32)
                .background(Capsule().fill(tab == target ? p.segActiveBg : Color.clear))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 智慧空调

struct ClimatePageView: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    @State private var targetDraft: Double?
    /// 连续点温度 +/- 时先更新界面，停止点击约 0.45 秒后再合并成一次下发，避免每个点击都弹一次回执。
    @State private var pendingTargetTask: Task<Void, Never>?
    /// 前风挡除雾：官方示意图有入口，但云端指令类型待真车确认；纯前端阶段只做本地演示。
    @State private var frontDefrostDemo: Bool?

    private var climate: CarSnapshot.Climate? { store.snapshot.climate }
    private var frontDefrostOn: Bool { frontDefrostDemo ?? (climate?.frontDefrost ?? false) }

    private var displayTarget: Double {
        if let targetDraft { return targetDraft }
        if isOn { return climate?.targetC ?? CarClimateMemory.lastTarget() }
        return CarClimateMemory.lastTarget(fallback: climate?.targetC)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                statusHeader
                climateEnvRow
                cabinMapCard
                temperatureCard
                quickActions
                Text("点按座舱图上的按钮：座椅加热 / 通风按 0→1→2→3→0 循环，加热与通风互斥；前风挡除雾为本地演示，云端指令类型待真车确认。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
        .onChange(of: store.activeReceipt?.status) { _, status in
            guard let status else { return }
            // 温度防抖还没下发时，不被其他命令的回执提前清掉草稿。
            if status != .pending, pendingTargetTask == nil { targetDraft = nil }
        }
        .onChange(of: store.snapshot.climate?.targetC) { _, target in
            // 只有车辆快照确认后的温度才写入记忆；被拒/被节流的下发不会污染上次参数。
            if let target { CarClimateMemory.remember(target: target) }
        }
        .onDisappear {
            pendingTargetTask?.cancel()
            pendingTargetTask = nil
        }
    }

    private var isOn: Bool { climate?.power == true }

    private var modeText: String {
        guard isOn else { return "空调已关闭" }
        let target = displayTarget
        if let cabin = climate?.cabinC {
            return target < cabin - 0.5 ? "制冷中" : (target > cabin + 0.5 ? "制热中" : "恒温中")
        }
        return "空调运行中"
    }

    private var statusHeader: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Circle().fill(isOn ? p.accent : p.text3).frame(width: 8, height: 8)
                Text(modeText).font(.car(18, weight: .bold)).foregroundStyle(p.text)
            }
            Text(isOn ? "约 10 分钟后自动关闭（以车辆实际行为为准）" : "空调关闭时可点下方电源键或快速降温 / 升温开启")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var climateEnvRow: some View {
        HStack(spacing: 10) {
            envChip(icon: "car.fill", title: "车内", value: climate?.cabinC.map { String(format: "%.0f°C", $0) } ?? "--")
            envChip(icon: "sun.max", title: "车外", value: climate?.outsideC.map { String(format: "%.0f°C", $0) } ?? "--")
        }
    }

    private func envChip(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text2)
            Text(title).font(.car(12, weight: .medium)).foregroundStyle(p.text2)
            Spacer()
            Text(value).font(.carNumber(14, weight: .bold)).foregroundStyle(p.text)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 42)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
    }

    /// 原厂座舱示意图 + 按原型坐标摆放的 6 个热区（前/后除雾、主副驾加热/通风），带三格档位条。
    private var cabinMapCard: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                Image(p.isDark ? "ACCabinDark" : "ACCabinLight")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()
                    .overlay(cabinEdgeFade)

                hotspot(x: 0.499, y: 0.273, w: w, h: h, icon: "windshield.front.and.wiper",
                        active: frontDefrostOn, tint: p.warm, bars: nil, label: "前风挡除雾") {
                    let next = !frontDefrostOn
                    frontDefrostDemo = next
                    store.showToast("前风挡除雾\(next ? "已开启" : "已关闭")（演示；云端指令类型待真车确认）")
                }
                hotspot(x: 0.291, y: 0.565, w: w, h: h, icon: "flame.fill",
                        active: (climate?.driverHeat ?? 0) > 0, tint: p.warm,
                        bars: climate?.driverHeat ?? 0, label: "主驾座椅加热") {
                    cycleSeat(seat: .driver, heating: true)
                }
                hotspot(x: 0.707, y: 0.565, w: w, h: h, icon: "flame.fill",
                        active: (climate?.passengerHeat ?? 0) > 0, tint: p.warm,
                        bars: climate?.passengerHeat ?? 0, label: "副驾座椅加热") {
                    cycleSeat(seat: .passenger, heating: true)
                }
                hotspot(x: 0.289, y: 0.697, w: w, h: h, icon: "wind",
                        active: (climate?.driverVent ?? 0) > 0, tint: p.cool,
                        bars: climate?.driverVent ?? 0, label: "主驾座椅通风") {
                    cycleSeat(seat: .driver, heating: false)
                }
                hotspot(x: 0.711, y: 0.697, w: w, h: h, icon: "wind",
                        active: (climate?.passengerVent ?? 0) > 0, tint: p.cool,
                        bars: climate?.passengerVent ?? 0, label: "副驾座椅通风") {
                    cycleSeat(seat: .passenger, heating: false)
                }
                hotspot(x: 0.498, y: 0.901, w: w, h: h, icon: "windshield.rear.and.heat.waves",
                        active: climate?.rearDefrost == true, tint: p.warm, bars: nil, label: "后窗除雾") {
                    store.send(.rearDefrost(on: !(climate?.rearDefrost ?? false)))
                }
            }
            .clipped()
            .overlay(alignment: .topLeading) {
                Text("座舱示意 · 功能以实车配置为准")
                    .font(.car(10, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.black.opacity(0.38)))
                    .padding(10)
            }
        }
        .aspectRatio(992.0 / 1500.0, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    /// 座舱图四周渐隐到页面背景，去掉原图矩形边界；只作用于图片，不影响热点按钮。
    private var cabinEdgeFade: some View {
        ZStack {
            LinearGradient(colors: [p.bg, p.bg.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 120)
                .frame(maxHeight: .infinity, alignment: .top)
            LinearGradient(colors: [p.bg.opacity(0), p.bg], startPoint: .top, endPoint: .bottom)
                .frame(height: 150)
                .frame(maxHeight: .infinity, alignment: .bottom)
            LinearGradient(colors: [p.bg.opacity(0.95), p.bg.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 44)
                .frame(maxWidth: .infinity, alignment: .leading)
            LinearGradient(colors: [p.bg.opacity(0), p.bg.opacity(0.95)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 44)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .allowsHitTesting(false)
    }

    private func hotspot(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, icon: String,
                         active: Bool, tint: Color, bars: Int?, label: String,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(active ? tint : (p.isDark ? Color.white : p.text))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(hotspotBackground(active: active, tint: tint)))
                    .overlay(Circle().stroke(p.isDark ? Color.white.opacity(0.22) : Color.black.opacity(0.06), lineWidth: 1))
                    .shadow(color: .black.opacity(0.20), radius: 6, y: 3)
                if let bars {
                    LevelBars(level: bars, tint: tint)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.isDark ? Color.black.opacity(0.42) : Color.white.opacity(0.78)))
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
        .position(x: w * x, y: h * y)
        .accessibilityLabel(active ? "\(label)，已开启" : "\(label)，已关闭")
    }

    private func hotspotBackground(active: Bool, tint: Color) -> Color {
        if active { return tint.opacity(p.isDark ? 0.35 : 0.30) }
        return p.isDark ? Color(hex: 0x10151E, opacity: 0.72) : Color.white.opacity(0.86)
    }

    private var temperatureCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 18) {
                stepButton(icon: "minus", enabled: displayTarget > 18) { adjustTarget(-0.5) }
                VStack(spacing: 2) {
                    Text(String(format: "%.1f°C", displayTarget))
                        .font(.carNumber(42, weight: .heavy))
                        .foregroundStyle(isOn ? p.text : p.text2)
                        .contentTransition(.numericText())
                    Text("目标温度 · 18–32°C")
                        .font(.car(11, weight: .medium))
                        .foregroundStyle(p.text3)
                }
                .frame(maxWidth: .infinity)
                stepButton(icon: "plus", enabled: displayTarget < 32) { adjustTarget(0.5) }
            }
        }
        .carCard(padding: 14, radius: 24)
    }

    private func stepButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(enabled ? p.text : p.text3)
                .frame(width: 48, height: 48)
                .background(Circle().fill(p.surface2))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!enabled)
        .accessibilityLabel(icon == "plus" ? "升高温度" : "降低温度")
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            quickAction(icon: "snowflake", title: "快速降温", subtitle: "18°C", active: isOn && displayTarget <= 18.5) {
                let value: Double = 18
                guard !(isOn && displayTarget <= 18.5) else { return }
                pendingTargetTask?.cancel()
                pendingTargetTask = nil
                if isOn { store.send(.climateTarget(celsius: value)) }
                else { store.sendSequence([.climatePower(on: true), .climateTarget(celsius: value)]) }
            }
            quickAction(icon: "power", title: "空调开关", subtitle: isOn ? "已开启" : "已关闭", active: isOn) {
                pendingTargetTask?.cancel()
                pendingTargetTask = nil
                togglePowerFromSmartPage()
            }
            quickAction(icon: "flame", title: "快速升温", subtitle: "32°C", active: isOn && displayTarget >= 31.5) {
                let value: Double = 32
                guard !(isOn && displayTarget >= 31.5) else { return }
                pendingTargetTask?.cancel()
                pendingTargetTask = nil
                if isOn { store.send(.climateTarget(celsius: value)) }
                else { store.sendSequence([.climatePower(on: true), .climateTarget(celsius: value)]) }
            }
        }
    }

    private func quickAction(icon: String, title: String, subtitle: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(active ? p.accentInk : p.text)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(active ? p.accent : p.surface2))
                Text(title).font(.car(12, weight: .semibold)).foregroundStyle(p.text)
                Text(subtitle).font(.car(10, weight: .medium)).foregroundStyle(p.text3)
            }
            .frame(maxWidth: .infinity, minHeight: 102)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.surface2))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func adjustTarget(_ delta: Double) {
        let next = min(32, max(18, displayTarget + delta))
        guard next != displayTarget else { return }
        targetDraft = next
        // 防频繁点击：只立即更新界面，停止连续点击后再合并下发一次，回执浮层也只弹一次。
        // 记忆只在快照确认温度变化后写入，避免失败或被节流的命令污染上次参数。
        pendingTargetTask?.cancel()
        pendingTargetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            // 上一条指令还在途时等它结束（最多约 6 秒）再发，不静默丢弃这次温度调整。
            var waited = 0
            while store.isCommandBusy && waited < 30 {
                try? await Task.sleep(nanoseconds: 200_000_000)
                waited += 1
                if Task.isCancelled { return }
            }
            guard !Task.isCancelled else { return }
            pendingTargetTask = nil
            guard !store.isCommandBusy else {
                targetDraft = nil
                store.showToast("上一条指令还在执行，温度调整未下发，请稍后再试")
                return
            }
            let admission: CarCommandAdmission
            if isOn {
                admission = store.send(.climateTarget(celsius: next))
            } else {
                admission = store.sendSequence([.climatePower(on: true), .climateTarget(celsius: next)])
            }
            if !admission.isAccepted {
                targetDraft = nil
                // store 已 showToast(rejectionReason)，这里只回滚草稿，不重复提示。
            }
        }
    }

    private func togglePowerFromSmartPage() {
        if isOn {
            store.send(.climatePower(on: false))
            return
        }
        let target = displayTarget
        let current = climate?.targetC
        if let current, abs(current - target) < 0.01 {
            store.send(.climatePower(on: true))
        } else {
            store.sendSequence([.climatePower(on: true), .climateTarget(celsius: target)])
        }
    }

    private func cycleSeat(seat: CarSeat, heating: Bool) {
        let current = heating ? (seat == .driver ? climate?.driverHeat : climate?.passengerHeat)
                              : (seat == .driver ? climate?.driverVent : climate?.passengerVent)
        let value = current ?? 0
        let next = value >= 3 ? 0 : value + 1
        let opposite = heating ? (seat == .driver ? climate?.driverVent : climate?.passengerVent)
                               : (seat == .driver ? climate?.driverHeat : climate?.passengerHeat)
        let command: CarCommand = heating ? .seatHeat(seat: seat, level: next) : .seatVent(seat: seat, level: next)
        let other: CarCommand = heating ? .seatVent(seat: seat, level: 0) : .seatHeat(seat: seat, level: 0)
        if next > 0, (opposite ?? 0) > 0 {
            store.sendSequence([other, command])
        } else {
            store.send(command)
        }
    }
}

struct LevelBars: View {
    let level: Int
    let tint: Color
    @Environment(\.carPalette) private var p

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index < level ? tint : p.surface3)
                    .frame(width: 12, height: 4)
            }
        }
        .accessibilityHidden(true)
    }
}
