import SwiftUI

enum Design {
    static let background = R7Theme.bgCanvas
    static let panel = R7Theme.bgSurface1
    static let accent = R7Theme.accentPrimary
    static let primaryText = R7Theme.textPrimary
    static let success = R7Theme.stateLocked
    static let vehicleFinish = LinearGradient(colors: [primaryText, accent], startPoint: .top, endPoint: .bottom)
    static let vehicleGlow = EllipticalGradient(colors: [accent.opacity(0.25), background])
    static let warning = R7Theme.warning
    static let danger = R7Theme.danger
    static let unknown = R7Theme.secondary
    static let secondaryText = R7Theme.secondary

    static let target: CGFloat = 44
    static let metric = Font.largeTitle.bold()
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
            .foregroundStyle(enabled ? tint : R7Theme.tertiary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: Design.target, minHeight: Design.target)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    func microLabel() -> some View {
        font(.caption.weight(.medium)).tracking(0.4)
            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
    }

    func panel() -> some View {
        padding(Design.gap).frame(maxWidth: .infinity, alignment: .leading)
            .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
            .overlay(RoundedRectangle(cornerRadius: Design.radius).strokeBorder(R7Theme.rim, lineWidth: 0.5))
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

struct EnergySummary: View {
    let status: HomeStatus
    let sourceTitle: String
    let loaded: Date
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        VStack(spacing: Design.small) {
            LazyVGrid(columns: Design.columns(for: size), spacing: Design.small) {
                reading("电量", "bolt.circle", status.energy.first { $0.hasSuffix("%") })
                reading("续航", "road.lanes", status.energy.first { $0.hasSuffix("km") })
            }
            Text("快照更新 · " + status.updated(asOf: loaded))
                .font(Design.caption).foregroundStyle(Design.secondaryText)
        }
        .accessibilityHint(Text(sourceTitle))
        .animation(reduced ? nil : .easeInOut(duration: Design.refreshDuration), value: status.energy)
    }

    @Environment(\.dynamicTypeSize) private var size

    private func reading(_ title: String, _ icon: String, _ value: String?) -> some View {
        VStack(spacing: Design.compact) {
            Label(title, systemImage: icon).font(Design.caption).foregroundStyle(Design.secondaryText)
            Text(value ?? "—").font(Design.metric).monospacedDigit().foregroundStyle(Design.accent)
                .contentTransition(.numericText())
        }.accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(title + "，" + (value ?? "暂无数据") + "，" + sourceTitle))
    }
}

private struct HotspotStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        Circle().fill(pressed ? Design.accent : Design.background)
            .frame(width: 12, height: 12)
            .overlay(Circle().stroke(Design.primaryText, lineWidth: 2))
            .padding(7)
            .background(Design.accent.opacity(pressed ? 0.8 : 0.35), in: Circle())
            .scaleEffect(pressed ? 1.35 : 1)
            .frame(width: Design.target, height: Design.target)
            .contentShape(Rectangle())
    }
}

private struct VehicleModel: View {
    let open: (ControlGroup) -> Void

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            ZStack {
                Ellipse().fill(.black.opacity(0.85))
                    .frame(width: w * 0.95, height: h * 0.14)
                    .blur(radius: 6).position(x: w / 2, y: h * 0.84)
                Image(systemName: "car.side.fill")
                    .resizable().foregroundStyle(Design.vehicleFinish)
                    .frame(width: w * 0.96, height: h * 0.74)
                    .position(x: w / 2, y: h * 0.46)
                    .accessibilityHidden(true)
                spot("车灯", .locate).position(x: w * 0.11, y: h * 0.51)
                spot("车窗", .bodywork).position(x: w * 0.45, y: h * 0.26)
                spot("车门", .locks).position(x: w * 0.49, y: h * 0.61)
                spot("充电口", .charging).position(x: w * 0.71, y: h * 0.49)
                spot("尾门", .bodywork).position(x: w * 0.90, y: h * 0.35)
            }
        }
        .frame(height: 148).frame(maxWidth: 350)
        .background(Design.vehicleGlow)
    }

    private func spot(_ title: String, _ group: ControlGroup) -> some View {
        Button(title) { open(group) }.buttonStyle(HotspotStyle())
            .accessibilityLabel(Text(title + "，打开" + group.rawValue + "预览"))
    }
}

struct VehicleHero: View {
    let open: (ControlGroup) -> Void
    let status: HomeStatus
    let sourceTitle: String
    let loaded: Date

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Design.small) {
            EnergySummary(status: status, sourceTitle: sourceTitle, loaded: loaded)
            VehicleModel(open: open)
            Label("当前门锁未知", systemImage: "questionmark.circle").font(Design.headline)
            if let historicalLock = status.historicalLock {
                Text(historicalLock).font(Design.body).foregroundStyle(Design.secondaryText)
            }
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Design.gap))
                : AnyLayout(HStackLayout(spacing: Design.large * 2))
            layout {
                control("上锁", "lock")
                control("解锁", "lock.open")
            }.padding(.vertical, Design.small)
            Text("车控与无感解锁未接通，请使用官方钥匙并现场确认。")
                .font(Design.caption).foregroundStyle(Design.secondaryText)
        }.multilineTextAlignment(.center)
    }

    private func control(_ title: String, _ icon: String) -> some View {
        Button { open(.locks) } label: {
            Image(systemName: icon).font(Design.title)
                .frame(minWidth: Design.target * 2, minHeight: Design.target * 2)
                .background(R7Theme.bgSurface2, in: Circle())
        }.buttonStyle(TouchActionStyle())
            .accessibilityLabel(Text(title + "，车控未接通"))
    }
}

struct HomeOverview: View {
    @State private var activeGroup: ControlGroup?
    @ObservedObject var parking: ParkingLocation
    let status: HomeStatus
    let sourceTitle: String
    let loaded: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let cards = status.cards(hasParkingPoint: parking.hasPoint)
        VStack(alignment: .leading, spacing: Design.small) {
            Text(sourceTitle).font(Design.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns(4), spacing: Design.small) {
                ForEach(cards.prefix(4), id: \.title) { card in
                    VStack(spacing: Design.compact) {
                        Image(systemName: card.attention ? "exclamationmark.triangle.fill" : card.icon)
                            .accessibilityHidden(true)
                        Text(card.title).microLabel()
                            .foregroundStyle(card.attention ? Design.warning : R7Theme.tertiary)
                        Text(card.summary).bold()
                    }
                    .font(Design.caption)
                    .foregroundStyle(card.attention ? Design.warning : Design.secondaryText)
                    .accessibilityElement(children: .combine)
                }
            }
        }.panel()
        VehicleHero(open: { activeGroup = $0 }, status: status, sourceTitle: sourceTitle, loaded: loaded)
        VStack(spacing: Design.small) {
            Text("快捷操作预览 · 未接通").font(Design.caption).foregroundStyle(Design.secondaryText)
            LazyVGrid(columns: columns(4), spacing: Design.gap) {
                preview("空调", "fanblades", .climate)
                preview("尾门", "car.rear", .bodywork)
                preview("寻车", "location", .locate)
                preview("车窗", "arrow.up.arrow.down", .bodywork)
                ForEach([ControlGroup.climate, .bodywork, .locate, .charging]) { group in
                    preview(group.rawValue, group.icon, group)
                }
            }
        }
        .sheet(item: $activeGroup) { group in
            LocalControls(group: group)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func columns(_ normal: Int) -> [GridItem] {
        let count = typeSize.isAccessibilitySize ? 1 : (typeSize >= .xLarge ? 2 : normal)
        return Array(repeating: GridItem(.flexible(minimum: Design.target), spacing: Design.small), count: count)
    }

    private func preview(_ title: String, _ icon: String, _ group: ControlGroup) -> some View {
        Button { activeGroup = group } label: {
            VStack(spacing: Design.compact) {
                Image(systemName: icon).font(Design.headline)
                    .frame(width: Design.target, height: Design.target)
                    .background(Design.accent.opacity(0.09), in: Circle())
                Text(title).microLabel()
            }
        }.buttonStyle(TouchActionStyle())
            .accessibilityHint("打开本地预览，不发送指令")
    }
}

struct InfoCards: View {
    @ObservedObject var parking: ParkingLocation
    let status: HomeStatus
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let cards = status.cards(hasParkingPoint: parking.hasPoint)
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

}
