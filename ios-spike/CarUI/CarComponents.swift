import SwiftUI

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
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(p.text2)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(p.surface2))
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

// MARK: - 加粗钥匙图形（与原型 i-key-bold 一致，不依赖系统 key 图标字重）

struct CarKeyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 24
        let ox = (rect.width - 24 * s) / 2
        let oy = (rect.height - 24 * s) / 2
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
        var path = Path()
        // 竖向钥匙：上方圆形钥匙头，下方钥匙杆与两枚齿。
        path.addEllipse(in: CGRect(x: ox + 8.4 * s, y: oy + 3.4 * s, width: 7.2 * s, height: 7.2 * s))
        path.move(to: pt(12, 10.6))
        path.addLine(to: pt(12, 21))
        path.move(to: pt(12, 16.4))
        path.addLine(to: pt(15.8, 16.4))
        path.move(to: pt(12, 19.2))
        path.addLine(to: pt(15, 19.2))
        return path
    }
}

struct CarKeyGlyph: View {
    var size: CGFloat = 22

    var body: some View {
        CarKeyShape()
            .stroke(style: StrokeStyle(lineWidth: max(2.0, 2.6 * size / 24), lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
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
                        Image(systemName: receipt.status == .confirmed ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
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
                if let detail = receipt.detail, !detail.isEmpty {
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
                            Image(systemName: "chevron.left")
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
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11, weight: .semibold))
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
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 34, weight: .semibold))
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
                    Image(systemName: "exclamationmark.triangle.fill")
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
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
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

    var body: some View {
        if let toast = store.toast {
            CarToastView(text: toast)
                .padding(.bottom, bottomPadding)
                .onTapGesture { store.toast = nil }
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
