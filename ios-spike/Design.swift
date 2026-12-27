import SwiftUI

enum Design {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let panel = Color(red: 0.09, green: 0.13, blue: 0.18)
    static let accent = Color(red: 0.40, green: 0.90, blue: 0.86)
    static let primaryText = Color.white
    static let success = Color(red: 0.40, green: 0.92, blue: 0.72)
    static let vehicleFinish = LinearGradient(colors: [primaryText, accent], startPoint: .top, endPoint: .bottom)
    static let vehicleGlow = EllipticalGradient(colors: [accent.opacity(0.25), background])
    static let warning = Color(red: 1, green: 0.65, blue: 0.18)
    static let danger = Color(red: 1, green: 0.58, blue: 0.56)
    static let unknown = Color(white: 0.75)
    static let secondaryText = Color(white: 0.82)

    static let target: CGFloat = 44
    static let metric = Font.largeTitle.bold()
    static let vehicleWidth: CGFloat = 460
    static let refreshDuration = 0.2
    static let title = Font.title.bold()
    static let headline = Font.headline
    static let body = Font.body
    static let caption = Font.caption

    static let compact: CGFloat = 4
    static let small: CGFloat = 8
    static let large: CGFloat = 24
    static let gap: CGFloat = 16
    static let radius: CGFloat = 22
    static let tileWidth: CGFloat = 136

    static func columns(for size: DynamicTypeSize) -> [GridItem] {
        if size >= .xxLarge { return [GridItem(.flexible())] }
        return [GridItem(.adaptive(minimum: tileWidth), spacing: small)]
    }
}

struct TouchActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let tint = configuration.role == .destructive ? Design.danger : Design.accent
        configuration.label
            .foregroundStyle(enabled ? tint : Design.unknown)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: Design.target, minHeight: Design.target)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    func panel() -> some View {
        padding(Design.gap).frame(maxWidth: .infinity, alignment: .leading)
            .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
    }

    func secondaryAction() -> some View {
        buttonStyle(.bordered).controlSize(.large).tint(Design.accent)
    }

    func dangerAction() -> some View {
        buttonStyle(.bordered).controlSize(.large).tint(Design.danger)
    }

    func primaryAction() -> some View {
        buttonStyle(.borderedProminent).controlSize(.large).tint(Design.accent).foregroundStyle(Design.background)
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text).font(Design.headline).foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, Design.compact).padding(.horizontal, Design.small)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: Design.small))
            .accessibilityLabel(Text(text))
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: Design.small) {
            Image(systemName: icon).font(Design.title).foregroundStyle(Design.accent)
                .accessibilityHidden(true)
            Text(title).font(Design.headline)
            Text(detail).font(Design.body).foregroundStyle(Design.secondaryText)
        }
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity).padding(.vertical, Design.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title + "。" + detail))
    }
}

struct VehicleHero: View {
    let status: HomeStatus
    let sourceTitle: String
    let loaded: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Design.small) {
            VStack(spacing: Design.compact) {
                Text(sourceTitle).font(Design.headline)
                if status.energy.isEmpty {
                    Text("电量 / 续航 · 暂无数据").font(Design.headline)
                } else {
                    let metrics = typeSize >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: Design.gap))
                    metrics {
                        ForEach(status.energy, id: \.self) { value in
                            Text(value).accessibilityLabel(Text((value.hasSuffix("%") ? "电量 " : "续航 ") + value)).font(Design.metric).monospacedDigit()
                                .foregroundStyle(Design.accent)
                        }
                    }
                }
                Text("快照更新 · " + status.updated(asOf: loaded))
                    .font(Design.caption).foregroundStyle(Design.secondaryText)
            }
            .accessibilityElement(children: .combine)
            .animation(reduceMotion ? nil : .easeInOut(duration: Design.refreshDuration), value: status.energy)
            StatusBadge(text: "无感解锁 · 未接通", color: Design.warning)
            Image(systemName: "car.side.fill")
                .resizable().scaledToFit().foregroundStyle(Design.vehicleFinish)
                .padding(.horizontal, Design.small)
                .frame(maxWidth: Design.vehicleWidth)
                .background(Design.vehicleGlow)
                .accessibilityHidden(true)
            Text("当前门锁未知").font(Design.title)
            if let historicalLock = status.historicalLock {
                Text(historicalLock).font(Design.body).foregroundStyle(Design.secondaryText)
            }
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Design.gap))
                : AnyLayout(HStackLayout(spacing: Design.large * 2))
            layout {
                control("上锁", "lock.fill")
                control("解锁", "lock.open.fill")
            }.padding(.vertical, Design.small)
            Text("车控未接通 · 尚未验证数字钥匙开通状态。请使用官方钥匙并现场确认门锁。")
                .font(Design.body).foregroundStyle(Design.secondaryText)
        }.multilineTextAlignment(.center)
    }

    private func control(_ title: String, _ icon: String) -> some View {
        Button(action: {}) {
            VStack(spacing: Design.small) {
                Image(systemName: icon).font(Design.title)
                    .frame(minWidth: Design.target * 2, minHeight: Design.target * 2)
                    .background(Design.panel, in: Circle())
                    .overlay(Circle().stroke(Design.unknown.opacity(0.5)))
                Text(title).font(Design.headline)
            }
        }.buttonStyle(TouchActionStyle()).disabled(true)
            .accessibilityLabel(Text(title + "，车控未接通"))
    }
}

struct HomeOverview: View {
    @ObservedObject var parking: ParkingLocation
    let status: HomeStatus
    let sourceTitle: String
    let loaded: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VehicleHero(status: status, sourceTitle: sourceTitle, loaded: loaded)
        VStack(spacing: Design.small) {
            Text("快捷操作预览 · 未接通").font(Design.caption).foregroundStyle(Design.secondaryText)
            LazyVGrid(columns: actionColumns) {
                preview("寻车", "speaker.wave.2")
                preview("车窗", "arrow.up.arrow.down")
                preview("后备箱", "car.rear")
                preview("空调", "fanblades")
            }
        }.panel()
        let cards = status.cards(hasParkingPoint: parking.hasPoint)
        VStack(alignment: .leading, spacing: Design.small) {
            Text("车辆状态").font(Design.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: actionColumns, spacing: Design.small) {
                ForEach(cards.prefix(4), id: \.title) { card in
                    VStack(spacing: Design.compact) {
                        Image(systemName: card.attention ? "exclamationmark.triangle.fill" : card.icon)
                            .accessibilityHidden(true)
                        Text(card.title)
                        Text(card.summary).bold()
                    }
                    .font(Design.caption)
                    .foregroundStyle(card.attention ? Design.warning : Design.secondaryText)
                    .accessibilityElement(children: .combine)
                }
            }
        }.panel()
        LazyVGrid(columns: Design.columns(for: typeSize), spacing: Design.small) {
            ForEach(cards, id: \.title) { card in
                VStack(alignment: .leading, spacing: Design.small) {
                    Text(card.title)
                        .font(Design.headline)
                        .foregroundStyle(card.attention ? Design.warning : Design.primaryText)
                    if let source = card.source {
                        Text(source + " · 非实时").font(Design.caption).foregroundStyle(Design.accent)
                    }
                    Text(card.value).font(Design.body).monospacedDigit()
                        .foregroundStyle(card.attention ? Design.warning : Design.secondaryText)
                    if let detail = card.detail { Text(detail).font(Design.body) }
                }.foregroundStyle(Design.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .panel().accessibilityElement(children: .combine)
            }
        }
    }

    private var actionColumns: [GridItem] {
        let count = typeSize.isAccessibilitySize ? 1 : (typeSize >= .xLarge ? 2 : 4)
        return Array(repeating: GridItem(.flexible(minimum: Design.target), spacing: Design.small), count: count)
    }

    private func preview(_ title: String, _ icon: String) -> some View {
        Button(action: {}) {
            VStack(spacing: Design.small) {
                Image(systemName: icon).font(Design.headline)
                Text(title).font(Design.body)
            }
        }.buttonStyle(TouchActionStyle()).disabled(true)
            .accessibilityLabel(Text(title + "，预览，未接通"))
    }
}
