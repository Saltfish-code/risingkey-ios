import SwiftUI

/// 位置展示唯一口径：首页、车辆页、位置弹层共用，避免一边「位置未知」一边有地图坐标。
extension CarSnapshot.Location {
    var displayCoordinate: String? {
        guard let lat, let lng, CarCoordinate.isValid(latitude: lat, longitude: lng) else { return nil }
        return String(format: "%.4f, %.4f", lat, lng)
    }

    /// 地址/停车点优先；没有逆地理结果时退回同一份坐标文案。
    var displayPlaceLine: String? {
        let parts = [title, parkedLabel].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if !parts.isEmpty { return parts.joined(separator: " · ") }
        if let coord = displayCoordinate { return "已上报坐标 · \(coord)" }
        return nil
    }
}

// MARK: - 卡片与胶囊

struct CarCardModifier: ViewModifier {
    @Environment(\.carPalette) private var p
    var padding: CGFloat = 16
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(p.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(p.hairline, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func carCard(padding: CGFloat = 16, radius: CGFloat = 22) -> some View {
        modifier(CarCardModifier(padding: padding, radius: radius))
    }
}

struct CarPill: View {
    let text: String
    var color: Color? = nil
    var background: Color? = nil
    @Environment(\.carPalette) private var p

    var body: some View {
        Text(text)
            .font(.car(12, weight: .semibold))
            .foregroundStyle(color ?? p.text2)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(background ?? p.surface2))
    }
}

// MARK: - 按钮样式与手势

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct CarPrimaryButtonStyle: ButtonStyle {
    @Environment(\.carPalette) private var p
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(p.accentInk)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.accent))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct CarSecondaryButtonStyle: ButtonStyle {
    @Environment(\.carPalette) private var p
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(p.text)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.surface2))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(p.line2, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// 支持「轻点」与「按住」两种回调：按住满 `holdDuration` 触发 `onHold`，否则松手触发 `onTap`。
struct HoldOrTapButton<Label: View>: View {
    let holdDuration: Double
    let onTap: () -> Void
    let onHold: () -> Void
    @ViewBuilder let label: () -> Label

    @State private var pressing = false
    @State private var didHold = false
    @State private var holdTask: Task<Void, Never>?

    var body: some View {
        label()
            .scaleEffect(pressing ? 0.96 : 1)
            .opacity(pressing ? 0.85 : 1)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressing else { return }
                        pressing = true
                        didHold = false
                        holdTask?.cancel()
                        holdTask = Task { @MainActor in
                            try? await Task.sleep(nanoseconds: UInt64(holdDuration * 1_000_000_000))
                            guard !Task.isCancelled else { return }
                            didHold = true
                            onHold()
                        }
                    }
                    .onEnded { _ in
                        pressing = false
                        holdTask?.cancel()
                        holdTask = nil
                        if !didHold { onTap() }
                    }
            )
            .onDisappear {
                holdTask?.cancel()
                holdTask = nil
            }
    }
}

// MARK: - 底部弹层容器

struct CarSheetHeader: View {
    let title: String
    var subtitle: String? = nil
    let onClose: () -> Void
    @Environment(\.carPalette) private var p

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.car(20, weight: .bold)).foregroundStyle(p.text)
                if let subtitle {
                    Text(subtitle).font(.car(12, weight: .medium)).foregroundStyle(p.text2)
                }
            }
            Spacer()
            Button(action: onClose) {
                CarIcon("icon_close", size: 14)
                    .foregroundStyle(p.text2)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(p.surface2))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭")
        }
    }
}

// MARK: - 电池条

struct CarBatteryBar: View {
    let soc: Double?
    let charging: Bool
    var height: CGFloat = 8
    @Environment(\.carPalette) private var p

    var body: some View {
        GeometryReader { geo in
            let ratio = max(0, min(1, (soc ?? 0) / 100))
            ZStack(alignment: .leading) {
                Capsule().fill(p.socTrack)
                Capsule()
                    .fill(charging ? p.mint : ((soc ?? 100) <= 15 ? p.amber : p.accent))
                    .frame(width: max(height, geo.size.width * ratio))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - 加粗钥匙图形（设计稿交付的 i-key-bold 图标）

struct CarKeyGlyph: View {
    var size: CGFloat = 22

    var body: some View {
        CarIcon("icon_key_bold", size: size)
    }
}

// MARK: - 状态点

struct CarOnlineDot: View {
    let online: Bool?
    @Environment(\.carPalette) private var p

    var body: some View {
        Circle()
            .fill(online == true ? p.mint : (online == false ? p.red : p.text3))
            .frame(width: 7, height: 7)
            .accessibilityLabel(online == true ? "在线" : (online == false ? "离线" : "在线状态未知"))
    }
}

// MARK: - Toast 与回执浮层

struct CarToastView: View {
    let text: String

    var body: some View {
        // 胶囊底色固定深色，文字与描边也固定用浅色，保证深色 / 浅色主题下都有足够对比。
        Text(text)
            .font(.car(13, weight: .semibold))
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(Color(hex: 0x1B2330)))
            .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
            .padding(.horizontal, 24)
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// 页面内自绘黑遮罩弹窗（后备箱确认、车况提醒、场景关闭确认等）是否正在显示。
/// 根视图据此暂时隐藏复核横幅、回执浮层与 Dock，避免它们画在遮罩上面。
struct CarModalActiveKey: PreferenceKey {
    static var defaultValue: Bool { false }
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension View {
    /// 声明当前页面有自绘遮罩弹窗，供根视图避让。
    func carModalActive(_ active: Bool) -> some View {
        preference(key: CarModalActiveKey.self, value: active)
    }
}

struct CarReceiptOverlay: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p

    private var receipt: CarCommandReceipt? { store.activeReceipt }

    private var statusText: String {
        guard let receipt else { return "" }
        switch receipt.status {
        case .pending: return "等待车辆回执…"
        case .confirmed: return "已确认"
        case .failed: return "失败"
        case .timeout: return "超时，结果未确认"
        case .needsReview: return "结果未确认，请现场核实"
        }
    }

    private func userFacingDetail(_ detail: String) -> String? {
        let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let debugTokens = ["controlResult", "isOnline", "constraint", "application", "functionArray", "eventId"]
        if debugTokens.contains(where: { trimmed.localizedCaseInsensitiveContains($0) }) { return nil }
        return trimmed
    }

    private var statusColor: Color {
        guard let receipt else { return p.text2 }
        switch receipt.status {
        case .confirmed: return p.mint
        case .failed: return p.red
        case .needsReview, .timeout: return p.amber
        case .pending: return p.accent
        }
    }

    var body: some View {
        if let receipt {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    if receipt.status == .pending {
                        ProgressView().controlSize(.small).tint(p.accent)
                    } else {
                        CarIcon(receipt.status == .confirmed ? "icon_check" : "icon_alert", size: 17)
                            .foregroundStyle(statusColor)
                    }
                    Text(receipt.label).font(.car(15, weight: .semibold)).foregroundStyle(p.text)
                    Spacer()
                    if store.service.isMock {
                        Text("预览 · 模拟回执")
                            .font(.car(10, weight: .bold))
                            .foregroundStyle(p.amber)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(p.amberSoft))
                    }
                    Text(receipt.channel == .ble ? "蓝牙" : "云端")
                        .font(.car(11, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(p.surface2))
                }
                Text(statusText).font(.car(13, weight: .semibold)).foregroundStyle(statusColor)
                if store.needsReview, receipt.status != .needsReview, receipt.status != .pending {
                    Text("结果未确认，需现场核实后再继续操作")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.amber)
                }
                if let detail = receipt.detail.flatMap(userFacingDetail) {
                    Text(detail).font(.car(12)).foregroundStyle(p.text2).lineLimit(3)
                }
                if let error = receipt.error, receipt.status != .confirmed, !error.message.isEmpty {
                    Text(error.message).font(.car(12)).foregroundStyle(p.text2)
                }
                HStack(spacing: 10) {
                    if store.needsReview {
                        if receipt.isTerminal {
                            Button("稍后处理") { store.dismissReceipt() }
                                .buttonStyle(CarSecondaryButtonStyle())
                        }
                        Button("已现场核实") { store.acknowledgeReview() }
                            .buttonStyle(CarSecondaryButtonStyle())
                    } else if receipt.isTerminal {
                        Button("知道了") { store.dismissReceipt() }
                            .buttonStyle(CarSecondaryButtonStyle())
                    }
                }
            }
            .carCard(padding: 14, radius: 20)
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
        }
    }
}

// MARK: - 预览标记 / 会话错误 / 复核横幅 / Toast 承载

/// 预览模式持久标记：真实入口（无 onExit 且非 mock）不显示。
struct CarPreviewStrip: View {
    var onExit: (() -> Void)? = nil
    var isMock: Bool
    @Environment(\.carPalette) private var p

    var body: some View {
        if onExit != nil || isMock {
            HStack(spacing: 8) {
                if let onExit {
                    Button {
                        onExit()
                    } label: {
                        HStack(spacing: 3) {
                            CarIcon("icon_chevron", size: 10)
                                .rotationEffect(.degrees(180))
                            Text("返回")
                        }
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .frame(minHeight: 32)
                        .padding(.horizontal, 8)
                        .background(Capsule().fill(p.surface2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("返回旧界面")
                }
                if isMock {
                    CarIcon("icon_alert", size: 13)
                        .foregroundStyle(p.amber)
                    Text("预览模式 · 模拟数据，不会发送真实指令")
                        .font(.car(11, weight: .semibold))
                        .foregroundStyle(p.amber)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 38)
            .background(p.sheet)
            .overlay(alignment: .bottom) {
                Rectangle().fill(p.hairline).frame(height: 1)
            }
        }
    }
}

/// 真实会话不可用时的明确错误页（不回退模拟数据）。
struct CarSessionErrorView: View {
    let title: String
    let message: String
    let onRetry: () -> Void
    let onBack: () -> Void
    var backTitle: String = "返回"
    @Environment(\.carPalette) private var p

    var body: some View {
        ZStack {
            p.bg.ignoresSafeArea()
            VStack(spacing: 18) {
                CarIcon("icon_alert", size: 34)
                    .foregroundStyle(p.amber)
                    .padding(.top, 4)

                Text(title)
                    .font(.car(18, weight: .bold))
                    .foregroundStyle(p.text)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.car(13, weight: .medium))
                    .foregroundStyle(p.text2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 10) {
                    Button("重试", action: onRetry)
                        .buttonStyle(CarPrimaryButtonStyle())
                    Button(backTitle, action: onBack)
                        .buttonStyle(CarSecondaryButtonStyle())
                }
                .padding(.top, 6)
            }
            .carCard(padding: 18, radius: 22)
            .padding(.horizontal, 24)
            .frame(maxWidth: 420)
        }
    }
}

/// 指令结果未确认时的持久复核横幅（关闭浮层后仍可点开回执）。
struct CarReviewBanner: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p

    var body: some View {
        if store.needsReview && store.activeReceipt == nil {
            Button {
                store.reopenReview()
            } label: {
                HStack(spacing: 8) {
                    CarIcon("icon_alert", size: 16)
                        .foregroundStyle(p.amber)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("待现场核实：\(store.blockedLabel ?? "上一条指令")")
                            .font(.car(12, weight: .bold))
                            .foregroundStyle(p.text)
                        Text(store.reviewDescription ?? "结果未确认，请现场核实后再操作")
                            .font(.car(11, weight: .medium))
                            .foregroundStyle(p.text2)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    CarIcon("icon_chevron", size: 11)
                        .foregroundStyle(p.text3)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(
                    // 不透明卡片底：横幅浮在页面内容上方，半透明底会让下面的文字透出来。
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.sheet)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(p.amber.opacity(0.55), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .accessibilityLabel("待现场核实，点击查看回执")
        }
    }
}

/// 页面承载 toast（不依赖具体 sheet/根页面的局部状态）。
struct CarToastLayer: View {
    @EnvironmentObject private var store: CarStore
    var bottomPadding: CGFloat = 20
    /// 根页面已同时展示顶部回执卡时，不再重复弹同一结果的 Toast。
    var dedupeReceipt: Bool = false

    var body: some View {
        if let toast = store.toast, !shouldHide(toast) {
            CarToastView(text: toast)
                .padding(.bottom, bottomPadding)
                .onTapGesture { store.toast = nil }
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func shouldHide(_ text: String) -> Bool {
        // 唤醒中：顶部离线条已显示「唤醒中…」spinner，不再重复底部「已发送唤醒请求…」。
        if store.isWaking, text.hasPrefix("已发送唤醒请求") { return true }
        // 根页面已有回执卡：终态结果只保留回执卡一个载体。
        guard dedupeReceipt, let receipt = store.activeReceipt, receipt.isTerminal else { return false }
        switch receipt.status {
        case .confirmed:
            return text == "\(receipt.label) · 已确认"
        case .failed:
            return text == (receipt.error?.message ?? "指令失败")
        case .timeout, .needsReview:
            return text == (receipt.error?.message ?? "结果未确认，请现场核实")
        case .pending:
            return false
        }
    }
}

// MARK: - 统一自绘确认弹窗（不依赖系统 alert / confirmationDialog 配色）

enum CarDialogRole: Equatable {
    case cancel
    case primary
    case destructive
}

struct CarDialogAction: Identifiable {
    let id = UUID()
    let title: String
    var role: CarDialogRole = .cancel
    let action: () -> Void

    init(title: String, role: CarDialogRole = .cancel, action: @escaping () -> Void) {
        self.title = title
        self.role = role
        self.action = action
    }
}

struct CarConfirmDialog: View {
    let title: String
    var message: String? = nil
    let actions: [CarDialogAction]
    let onDismiss: () -> Void
    @Environment(\.carPalette) private var p

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
            VStack(spacing: 14) {
                Text(title)
                    .font(.car(18, weight: .bold))
                    .foregroundStyle(p.text)
                    .multilineTextAlignment(.center)
                if let message, !message.isEmpty {
                    Text(message)
                        .font(.car(13))
                        .foregroundStyle(p.text2)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 10) {
                    ForEach(actions) { item in
                        Button {
                            item.action()
                        } label: {
                            Text(item.title)
                                .font(.car(15, weight: .semibold))
                                .foregroundStyle(foreground(item.role))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(background(item.role))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(stroke(item.role), lineWidth: 1)
                                )
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
            .padding(22)
            .frame(maxWidth: 320)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(p.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.line2, lineWidth: 1))
            .padding(.horizontal, 36)
            .accessibilityElement(children: .contain)
        }
        .transition(.opacity)
    }

    private func foreground(_ role: CarDialogRole) -> Color {
        switch role {
        case .cancel: return p.text
        case .primary: return p.accentInk
        case .destructive: return p.red
        }
    }

    private func background(_ role: CarDialogRole) -> Color {
        switch role {
        case .cancel: return p.surface2
        case .primary: return p.accent
        case .destructive: return p.redSoft
        }
    }

    private func stroke(_ role: CarDialogRole) -> Color {
        switch role {
        case .cancel: return p.line2
        case .primary: return Color.clear
        case .destructive: return p.red.opacity(0.32)
        }
    }
}

/// 整个弹层/全屏页共用的统一表面：即使 presentationBackground 偶发不生效，内容底下也一定是当前色板的底色。
struct CarSheetSurface: ViewModifier {
    @Environment(\.carPalette) private var p
    var fillSheet: Bool = true

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background((fillSheet ? p.sheet : p.bg).ignoresSafeArea())
    }
}

extension View {
    /// 放在 sheet 内容最外层，保证背景与当前 theme 色板一致。
    func carSheetSurface() -> some View {
        modifier(CarSheetSurface(fillSheet: true))
    }

    /// 放在全屏页内容最外层，使用页面背景色。
    func carPageSurface() -> some View {
        modifier(CarSheetSurface(fillSheet: false))
    }
}
