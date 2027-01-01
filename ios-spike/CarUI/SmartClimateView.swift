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
                Group {
                    if tab == .climate {
                        ClimatePageView()
                    } else {
                        TravelRootView(selectedSceneId: $selectedSceneId)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            VStack {
                CarReceiptOverlay()
                Spacer()
            }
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
                    .font(.system(size: 11, weight: .semibold))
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
                .font(.system(size: 13, weight: .semibold))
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
    /// 前风挡除雾：官方示意图有入口，但云端指令类型待真车确认；纯前端阶段只做本地演示。
    @State private var frontDefrostDemo: Bool?

    private var climate: CarSnapshot.Climate? { store.snapshot.climate }
    private var frontDefrostOn: Bool { frontDefrostDemo ?? (climate?.frontDefrost ?? false) }

    private var displayTarget: Double {
        targetDraft ?? climate?.targetC ?? 22
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                statusHeader
                climateEnvRow
                cabinCard
                temperatureCard
                quickActions
                defrostCard
                seatCard
                Text("点按座椅的加热 / 通风区块按 0→1→2→3→0 循环，加热与通风互斥；手动操作会退出已激活的出行场景。")
                    .font(.system(size: 11))
                    .foregroundStyle(p.text3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
        .onChange(of: store.activeReceipt?.status) { _, status in
            guard let status else { return }
            if status != .pending { targetDraft = nil }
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
                Text(modeText).font(.system(size: 18, weight: .bold)).foregroundStyle(p.text)
            }
            Text(isOn ? "约 10 分钟后自动关闭（以车辆实际行为为准）" : "空调关闭时可点下方电源键或快速降温 / 升温开启")
                .font(.system(size: 12, weight: .medium))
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
            Text(title).font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2)
            Spacer()
            Text(value).font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 42)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
    }

    private var cabinCard: some View {
        Image(p.isDark ? "ACCabinDark" : "ACCabinLight")
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: 210)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
            .overlay(alignment: .bottomLeading) {
                Text("座舱示意 · 按钮功能以实车配置为准")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.black.opacity(0.38)))
                    .padding(10)
            }
            .accessibilityLabel("座舱示意图")
    }

    private var temperatureCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 18) {
                stepButton(icon: "minus", enabled: displayTarget > 18) { adjustTarget(-0.5) }
                VStack(spacing: 2) {
                    Text(String(format: "%.1f°C", displayTarget))
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(isOn ? p.text : p.text2)
                        .contentTransition(.numericText())
                    Text("目标温度 · 18–32°C")
                        .font(.system(size: 11, weight: .medium))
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
                if isOn { store.send(.climateTarget(celsius: value)) }
                else { store.sendSequence([.climatePower(on: true), .climateTarget(celsius: value)]) }
            }
            quickAction(icon: "power", title: "空调开关", subtitle: isOn ? "已开启" : "已关闭", active: isOn) {
                store.send(.climatePower(on: !isOn))
            }
            quickAction(icon: "flame", title: "快速升温", subtitle: "32°C", active: isOn && displayTarget >= 31.5) {
                let value: Double = 32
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
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(p.text)
                Text(subtitle).font(.system(size: 10, weight: .medium)).foregroundStyle(p.text3)
            }
            .frame(maxWidth: .infinity, minHeight: 102)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.surface2))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private var defrostCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("除雾").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
            HStack(spacing: 10) {
                toggleTile(icon: "windshield.front.and.wiper", title: "前风挡除雾",
                           active: frontDefrostOn, tint: p.warm, verified: true) {
                    let next = !frontDefrostOn
                    frontDefrostDemo = next
                    store.showToast("前风挡除雾\(next ? "已开启" : "已关闭")（演示；云端指令类型待真车确认）")
                }
                toggleTile(icon: "windshield.rear.and.heat.waves", title: "后窗除雾",
                           active: climate?.rearDefrost == true, tint: p.warm, verified: true) {
                    store.send(.rearDefrost(on: !(climate?.rearDefrost ?? false)))
                }
            }
            Text("前风挡除雾暂为本地演示；方向盘加热不在本期车控范围。")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(p.text3)
        }
        .carCard(padding: 14, radius: 22)
    }

    private func toggleTile(icon: String, title: String, active: Bool, tint: Color, verified: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(active ? tint : (verified ? p.text : p.text3))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(active ? tint.opacity(0.18) : p.surface2))
                    if !verified {
                        Text("待验证")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(p.amber)
                            .padding(.horizontal, 4).padding(.vertical, 1)
                            .background(Capsule().fill(p.amberSoft))
                            .offset(x: 10, y: -4)
                    }
                }
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(verified ? p.text : p.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, minHeight: 82)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(active ? tint.opacity(0.10) : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private var seatCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("座椅").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
            HStack(spacing: 10) {
                seatColumn(title: "主驾", seat: .driver,
                           heat: climate?.driverHeat ?? 0, vent: climate?.driverVent ?? 0)
                seatColumn(title: "副驾", seat: .passenger,
                           heat: climate?.passengerHeat ?? 0, vent: climate?.passengerVent ?? 0)
            }
        }
        .carCard(padding: 14, radius: 22)
    }

    private func seatColumn(title: String, seat: CarSeat, heat: Int, vent: Int) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "carseat.left.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text2)
                Text(title).font(.system(size: 13, weight: .bold)).foregroundStyle(p.text)
            }
            seatRow(title: "加热", level: heat, tint: p.warm, active: heat > 0) {
                cycleSeat(seat: seat, heating: true)
            }
            seatRow(title: "通风", level: vent, tint: p.cool, active: vent > 0) {
                cycleSeat(seat: seat, heating: false)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.surface2))
    }

    private func seatRow(title: String, level: Int, tint: Color, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(active ? tint : p.text2)
                Spacer()
                LevelBars(level: level, tint: tint)
                Text(level == 0 ? "关" : "\(level) 档")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(active ? tint : p.text3)
                    .frame(width: 30, alignment: .trailing)
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 36)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(active ? tint.opacity(0.12) : p.surface))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func adjustTarget(_ delta: Double) {
        let next = min(32, max(18, displayTarget + delta))
        guard next != displayTarget else { return }
        targetDraft = next
        if isOn {
            store.send(.climateTarget(celsius: next))
        } else {
            store.sendSequence([.climatePower(on: true), .climateTarget(celsius: next)])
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
