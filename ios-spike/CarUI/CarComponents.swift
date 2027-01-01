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
            .font(.system(size: 12, weight: .semibold))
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
                Text(title).font(.system(size: 20, weight: .bold)).foregroundStyle(p.text)
                if let subtitle {
                    Text(subtitle).font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2)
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
                Capsule().fill(p.surface2)
                Capsule()
                    .fill(charging ? p.mint : (soc ?? 100) <= 15 ? p.red : p.accent)
                    .frame(width: max(height, geo.size.width * ratio))
                    .shadow(color: charging ? p.mint.opacity(0.55) : .clear, radius: 6)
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
        path.addEllipse(in: CGRect(x: ox + 3.8 * s, y: oy + 8 * s, width: 8 * s, height: 8 * s))
        path.move(to: pt(11.8, 12))
        path.addLine(to: pt(21.2, 12))
        path.move(to: pt(17.2, 12))
        path.addLine(to: pt(17.2, 15.8))
        path.move(to: pt(20.6, 12))
        path.addLine(to: pt(20.6, 15))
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
    @Environment(\.carPalette) private var p

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(p.text)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(p.isDark ? Color(hex: 0x1B2330) : Color(hex: 0x10151E)))
            .overlay(Capsule().stroke(p.line2, lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
            .padding(.horizontal, 24)
            .transition(.move(edge: .bottom).combined(with: .opacity))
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
                    Text(receipt.label).font(.system(size: 15, weight: .semibold)).foregroundStyle(p.text)
                    Spacer()
                    Text(receipt.channel == .ble ? "蓝牙" : "云端")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.text2)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(p.surface2))
                }
                Text(statusText).font(.system(size: 13, weight: .semibold)).foregroundStyle(statusColor)
                if let detail = receipt.detail, !detail.isEmpty {
                    Text(detail).font(.system(size: 12)).foregroundStyle(p.text2).lineLimit(3)
                }
                if let error = receipt.error, receipt.status != .confirmed, !error.message.isEmpty {
                    Text(error.message).font(.system(size: 12)).foregroundStyle(p.text2)
                }
                HStack(spacing: 10) {
                    if receipt.status == .needsReview {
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
