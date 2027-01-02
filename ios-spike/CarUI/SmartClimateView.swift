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
    /// 页面内自绘遮罩弹窗显示时，让横幅、回执浮层暂时隐去，避免压在遮罩上面。
    @State private var modalActive = false

    var body: some View {
        ZStack(alignment: .top) {
            p.bg.ignoresSafeArea()
            ambientGlow
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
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
        }
        .overlay(alignment: .bottom) {
            CarToastLayer(bottomPadding: 18)
                .animation(.easeOut(duration: 0.2), value: store.toast)
        }
        .onPreferenceChange(CarModalActiveKey.self) { active in
            modalActive = active
        }
        .safeAreaInset(edge: .top, spacing: 6) {
            if !modalActive {
                VStack(spacing: 8) {
                    CarReviewBanner()
                    CarReceiptOverlay()
                }
                .animation(.easeOut(duration: 0.2), value: store.activeReceipt)
            }
        }
        .onAppear {
            guard !didInit else { return }
            didInit = true
            tab = initialTab
            selectedSceneId = initialSceneId
        }
    }

    private var ambientGlow: some View {
        GeometryReader { geo in
            let tint = ambientTint
            ZStack(alignment: .top) {
                RadialGradient(
                    colors: [tint, tint.opacity(0)],
                    center: .top,
                    startRadius: 0,
                    endRadius: max(geo.size.width * 0.72, 280)
                )
                .frame(height: geo.size.height * 0.46)
                .frame(maxHeight: .infinity, alignment: .top)

                RadialGradient(
                    colors: [p.isDark ? Color(hex: 0x3E64C4, opacity: 0.24) : Color(hex: 0x9EC0FF, opacity: 0.34), .clear],
                    center: .top,
                    startRadius: 0,
                    endRadius: max(geo.size.width * 0.78, 300)
                )
                .frame(height: geo.size.height * 0.42)
                .frame(maxHeight: .infinity, alignment: .top)
                .blendMode(.plusLighter)
                .opacity(tab == .climate ? 0.55 : 0.75)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var ambientTint: Color {
        guard tab == .climate else {
            return p.isDark ? Color(hex: 0x3E64C4, opacity: 0.22) : Color(hex: 0x9EC0FF, opacity: 0.30)
        }
        let climate = store.snapshot.climate
        guard climate?.power == true else {
            return p.isDark ? Color(hex: 0x6EA8FF, opacity: 0.08) : Color(hex: 0x9EC0FF, opacity: 0.16)
        }
        let target = climate?.targetC ?? CarClimateMemory.lastTarget()
        if let cabin = climate?.cabinC {
            if target < cabin - 0.5 { return p.cool.opacity(p.isDark ? 0.28 : 0.30) }
            if target > cabin + 0.5 { return p.warm.opacity(p.isDark ? 0.24 : 0.30) }
        }
        return p.accent.opacity(p.isDark ? 0.20 : 0.22)
    }

    private var topBar: some View {
        ZStack {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(p.text)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.clear))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("返回")

                Spacer()

                if tab == .climate {
                    climateStatusPill
                } else {
                    Color.clear.frame(width: 56, height: 22)
                }
            }

            HStack(spacing: 24) {
                tabButton(.climate, "智慧空调")
                tabButton(.travel, "智慧出行")
            }
        }
        .frame(height: 44)
    }

    private var climateStatusPill: some View {
        let mode = climateMode
        return Text(mode.title)
            .font(.car(10.5, weight: .semibold))
            .foregroundStyle(mode.color)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(Capsule().fill(mode.background))
            .lineLimit(1)
            .accessibilityLabel(mode.title)
    }

    private var climateMode: (title: String, color: Color, background: Color) {
        let climate = store.snapshot.climate
        guard climate?.power == true else {
            return ("已关闭", p.text2, p.surface2)
        }
        let target = climate?.targetC ?? CarClimateMemory.lastTarget()
        if let cabin = climate?.cabinC {
            if target < cabin - 0.5 { return ("制冷中", p.cool, p.coolSoft) }
            if target > cabin + 0.5 { return ("制热中", p.warm, p.warmSoft) }
        }
        return ("已开启", p.accent, p.accentSoft)
    }

    private func tabButton(_ target: SmartPageTab, _ title: String) -> some View {
        let active = tab == target
        return Button {
            tab = target
        } label: {
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Text(title)
                    .font(.car(15, weight: active ? .bold : .semibold))
                    .foregroundStyle(active ? p.text : p.text2)
                    .lineLimit(1)
                Spacer(minLength: 0)
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(active ? p.text : Color.clear)
                    .frame(width: 22, height: 3)
                    .padding(.bottom, 5)
            }
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}

// MARK: - 智慧空调

struct ClimatePageView: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    @State private var targetDraft: Double?
    /// 连续点温度 +/- 时先更新界面，停止点击约 0.45 秒后再合并成一次下发，避免每个点击都弹一次回执。
    @State private var pendingTargetTask: Task<Void, Never>?
    /// 前风挡除雾：官方示意图有入口，但云端指令类型待真车确认，只读取车端状态，不做本地演示切换。
    private var climate: CarSnapshot.Climate? { store.snapshot.climate }
    private var frontDefrostOn: Bool { climate?.frontDefrost == true }

    private var displayTarget: Double {
        if let targetDraft { return targetDraft }
        if isOn { return climate?.targetC ?? CarClimateMemory.lastTarget() }
        return CarClimateMemory.lastTarget(fallback: climate?.targetC)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                cabinVisual
                    .padding(.top, 4)

                controlBlock
                    .padding(.top, 10)

                quickActions
                    .padding(.top, 14)

                Text("点按座舱图上的按钮：座椅加热 / 通风 0→1→2→3 循环，加热与通风互斥；前风挡除雾请使用车机或实体按键，云端指令暂未接入。")
                    .font(.car(10.5, weight: .medium))
                    .foregroundStyle(p.text2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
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

    private var modeStatus: (title: String, color: Color) {
        guard isOn else { return ("空调已关闭", p.text2) }
        let target = displayTarget
        if let cabin = climate?.cabinC {
            if target < cabin - 0.5 { return ("制冷中 · 约 10 分钟后自动关闭（以车辆实际行为为准）", p.cool) }
            if target > cabin + 0.5 { return ("制热中 · 约 10 分钟后自动关闭（以车辆实际行为为准）", p.warm) }
        }
        return ("空调运行中 · 约 10 分钟后自动关闭（以车辆实际行为为准）", p.accent)
    }

    /// 原厂座舱示意 + 按原型坐标摆放的 6 个热区（前后除雾、主副驾加热/通风），带三格档位条。
    private var cabinVisual: some View {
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
                    store.showToast("前风挡除雾请使用车机或实体按键（云端指令暂未接入）")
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

                HStack {
                    floatCard(title: "车内", value: climate?.cabinC.map { String(format: "%.0f", $0) } ?? "--")
                    Spacer()
                    floatCard(title: "车外", value: climate?.outsideC.map { String(format: "%.0f", $0) } ?? "--")
                }
                .padding(.horizontal, 10)
                .padding(.top, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .clipShape(RoundedRectangle(cornerRadius: 0, style: .continuous))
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
        .frame(maxWidth: 345)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    private func floatCard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.car(9, weight: .medium))
                .foregroundStyle(p.text2)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value)
                    .font(.carNumber(14, weight: .bold))
                    .foregroundStyle(p.text)
                Text("°C")
                    .font(.carNumber(10, weight: .semibold))
                    .foregroundStyle(p.text2)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(p.isDark ? Color(hex: 0x10141B, opacity: 0.82) : Color.white.opacity(0.82))
                .shadow(color: .black.opacity(p.isDark ? 0.24 : 0.10), radius: 6, y: 3)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)温度 \(value) 摄氏度")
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

    private var controlBlock: some View {
        VStack(spacing: 8) {
            HStack(spacing: 0) {
                stepButton(icon: "minus", enabled: displayTarget > 18) { adjustTarget(-0.5) }
                    .padding(.leading, 6)
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(String(format: "%.1f", displayTarget))
                        .font(.carNumber(34, weight: .bold))
                        .foregroundStyle(p.text)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("°C")
                        .font(.carNumber(13, weight: .semibold))
                        .foregroundStyle(p.text2)
                }
                Spacer(minLength: 0)
                stepButton(icon: "plus", enabled: displayTarget < 32) { adjustTarget(0.5) }
                    .padding(.trailing, 6)
            }
            .frame(width: 214, height: 58)
            .background(Capsule().fill(p.surface))
            .overlay(Capsule().stroke(p.hairline, lineWidth: 1))

            let status = modeStatus
            Text(status.title)
                .font(.car(11, weight: .medium))
                .foregroundStyle(status.color)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)
        }
        .frame(maxWidth: .infinity)
    }

    private func stepButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(enabled ? p.text : p.text3)
                .frame(width: 44, height: 44)
                .background(Circle().fill(p.surface2))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!enabled)
        .accessibilityLabel(icon == "plus" ? "升高温度" : "降低温度")
    }

    private var quickActions: some View {
        HStack(alignment: .top, spacing: 26) {
            actionButton(
                icon: "snowflake",
                title: "快速降温",
                active: isOn && displayTarget <= 18.5,
                tint: p.cool,
                tintSoft: p.coolSoft,
                activeForeground: Color(hex: 0x042330)
            ) {
                let value: Double = 18
                guard !(isOn && displayTarget <= 18.5) else { return }
                pendingTargetTask?.cancel()
                pendingTargetTask = nil
                if isOn { store.send(.climateTarget(celsius: value)) }
                else { store.sendSequence([.climatePower(on: true), .climateTarget(celsius: value)]) }
            }

            powerActionButton

            actionButton(
                icon: "sun.max.fill",
                title: "快速升温",
                active: isOn && displayTarget >= 31.5,
                tint: p.warm,
                tintSoft: p.warmSoft,
                activeForeground: Color(hex: 0x2A1505)
            ) {
                let value: Double = 32
                guard !(isOn && displayTarget >= 31.5) else { return }
                pendingTargetTask?.cancel()
                pendingTargetTask = nil
                if isOn { store.send(.climateTarget(celsius: value)) }
                else { store.sendSequence([.climatePower(on: true), .climateTarget(celsius: value)]) }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var powerActionButton: some View {
        let mode = powerTone
        let active = isOn
        let bg = active ? mode.tint : p.surface
        let fg = active ? mode.ink : p.text2
        let labelColor = active ? mode.tint : p.text2
        return Button {
            pendingTargetTask?.cancel()
            pendingTargetTask = nil
            togglePowerFromSmartPage()
        } label: {
            VStack(spacing: 7) {
                Image(systemName: "power")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(fg)
                    .frame(width: 62, height: 62)
                    .background(Circle().fill(bg))
                    .overlay(Circle().stroke(p.hairline, lineWidth: active ? 0 : 1))
                Text(isOn ? "空调已开" : "空调已关")
                    .font(.car(11.5, weight: active ? .bold : .semibold))
                    .foregroundStyle(labelColor)
                    .lineLimit(1)
            }
            .frame(width: 82)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(isOn ? "关闭空调" : "开启空调")
    }

    private var powerTone: (tint: Color, ink: Color) {
        let target = displayTarget
        if let cabin = climate?.cabinC, target > cabin + 0.5 {
            return (p.warm, Color(hex: 0x2A1505))
        }
        return (p.cool, Color(hex: 0x042330))
    }

    private func actionButton(icon: String, title: String, active: Bool,
                              tint: Color, tintSoft: Color, activeForeground: Color,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(active ? activeForeground : tint)
                    .frame(width: 62, height: 62)
                    .background(Circle().fill(active ? tint : tintSoft))
                Text(title)
                    .font(.car(11.5, weight: active ? .bold : .semibold))
                    .foregroundStyle(active ? p.text : p.text2)
                    .lineLimit(1)
            }
            .frame(width: 82)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(title)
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
