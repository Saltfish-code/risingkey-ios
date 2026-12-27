import SwiftUI

enum Design {
    static let background = R7Theme.bgCanvas
    static let panel = R7Theme.bgSurface1
    static let accent = R7Theme.accentPrimary
    static let primaryText = R7Theme.textPrimary
    static let success = R7Theme.stateLocked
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
                // Keep the rendered model independent of the interactive overlay.
                Image("R7").resizable().scaledToFit().frame(width: w, height: h)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                spot("车灯", .locate).position(x: w * 0.11, y: h * 0.51)
                spot("车窗", .bodywork).position(x: w * 0.45, y: h * 0.26)
                spot("车门", .locks).position(x: w * 0.49, y: h * 0.61)
                spot("充电口", .charging).position(x: w * 0.75, y: h * 0.43)
                spot("尾门", .bodywork).position(x: w * 0.92, y: h * 0.40)
            }
        }
        .aspectRatio(2172.0 / 715.0, contentMode: .fit).frame(maxWidth: 350)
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

    private func reading(_ title: String, _ icon: String, _ value: String?) -> some View {
        Label(value ?? "—", systemImage: icon)
            .font(Design.caption.bold()).monospacedDigit()
            .accessibilityLabel(Text(title + "，" + (value ?? "未知")))
    }

    var body: some View {
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(spacing: Design.small))
            : AnyLayout(HStackLayout(spacing: Design.small))
        let period = status.snapshot?.period
        VStack(spacing: Design.small) {
            layout {
                reading("电量", "battery.75", status.energy.first { $0.hasSuffix("%") })
                reading("续航", "road.lanes", status.energy.first { $0.hasSuffix("km") })
                reading("车内", "thermometer.medium", status.temperature(period?.acInCarTemperature))
                reading("车外", "cloud", status.temperature(period?.outsideCarTemperature))
            }
            .padding(Design.small).frame(maxWidth: .infinity)
            .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
            VehicleModel(open: open)
            Text(sourceTitle + " · " + status.updated(asOf: loaded))
                .microLabel().foregroundStyle(Design.secondaryText)
            Button { open(.locks) } label: {
                Image(systemName: "lock.fill").font(Design.title)
                    .frame(width: 86, height: 86)
                    .background(R7Theme.bgSurface2, in: Circle())
                    .padding(7).overlay(Circle().stroke(Design.accent.opacity(0.35), lineWidth: 1.5))
            }.buttonStyle(.plain).accessibilityLabel("上锁与解锁预览，当前门锁未知")
            Text("门锁未知 · 车控与无感解锁未接通")
                .microLabel().foregroundStyle(Design.warning)
            if let historicalLock = status.historicalLock {
                Text(historicalLock).microLabel().foregroundStyle(Design.secondaryText)
            }
        }.multilineTextAlignment(.center)
    }
}

private enum Shortcut: String, CaseIterable, Identifiable {
    case climate = "空调", window = "透气", trunk = "尾门", locate = "闪灯寻车", charge = "充电"
    var id: String { rawValue }

    var group: ControlGroup {
        switch self {
        case .climate: return .climate
        case .window, .trunk: return .bodywork
        case .locate: return .locate
        case .charge: return .charging
        }
    }

    var symbol: String {
        switch self {
        case .window: return "arrow.up.arrow.down"
        case .trunk: return "car.rear"
        case .locate: return "headlight.high.beam"
        default: return group.icon
        }
    }
}

struct HomeOverview: View {
    @State private var activeGroup: ControlGroup?
    let status: HomeStatus
    let sourceTitle: String
    let loaded: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    @AppStorage("garage.shortcuts") private var order = "空调,透气,尾门,闪灯寻车"
    @State private var editing = false
    @State private var pendingGroup: ControlGroup?
    @State private var simulated: Set<Shortcut> = []
    @AppStorage("preview.target") private var target = 22
    @AppStorage("preview.recirc") private var recirc = false

    private var shortcuts: [Shortcut] {
        let items = order.split(separator: ",").compactMap { Shortcut(rawValue: String($0)) }
        return items.isEmpty ? [.climate] : Array(items.prefix(4))
    }

    private func simulate(_ item: Shortcut) {
        var feedback: String
        if item == .locate {
            feedback = "模拟闪灯寻车"
        } else {
            if simulated.contains(item) { simulated.remove(item) }
            else { simulated.insert(item) }
            feedback = "模拟" + item.rawValue + (simulated.contains(item) ? "开" : "关")
        }
        if item == .climate && simulated.contains(item) {
            feedback = "模拟空调 " + String(target) + "° " + (recirc ? "内循环" : "外循环")
        }
        UIAccessibility.post(notification: .announcement, argument: feedback + "，未发送指令")
    }

    private var editor: some View {
        NavigationStack {
            List {
                Section("按选择顺序排列 · 最多四个") {
                    ForEach(Shortcut.allCases) { item in
                        let index = shortcuts.firstIndex(of: item)
                        Button {
                            var items = shortcuts
                            if let index { items.remove(at: index) }
                            else { items.append(item) }
                            order = items.map(\.rawValue).joined(separator: ",")
                        } label: {
                            HStack {
                                Label(item.rawValue, systemImage: item.symbol)
                                Spacer()
                                if let index { Text(String(index + 1)) }
                            }
                        }.disabled(index == nil ? shortcuts.count >= 4 : shortcuts.count == 1)
                    }
                }
                Section("更多操作") {
                    ForEach([ControlGroup.climate, .bodywork, .locate, .charging]) { group in
                        Button(group.rawValue) { pendingGroup = group; editing = false }
                    }
                }
            }.navigationTitle("快捷操作")
                .toolbar { Button("完成") { editing = false } }
        }
    }

    var body: some View {
        VStack(spacing: Design.small) {
            VehicleHero(open: { activeGroup = $0 }, status: status, sourceTitle: sourceTitle, loaded: loaded)
            HStack(alignment: .top, spacing: Design.small) {
                LazyVGrid(columns: columns(shortcuts.count), spacing: Design.small) {
                    ForEach(shortcuts) { item in
                        preview(item)
                    }
                }
                Button { editing = true } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Design.secondaryText)
                        .frame(width: Design.target, height: Design.target)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("编辑快捷操作")
            }
            .sheet(isPresented: $editing, onDismiss: {
                activeGroup = pendingGroup
                pendingGroup = nil
            }) { editor }
            LazyVGrid(columns: columns(2), spacing: Design.small) {
                summary(.climate, "车内温度", status.temperature(status.snapshot?.period?.acInCarTemperature))
                summary(.charging, "电池电量", status.energy.first { $0.hasSuffix("%") })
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

    private func summary(_ group: ControlGroup, _ title: String, _ value: String?) -> some View {
        Button { activeGroup = group } label: {
            VStack(alignment: .leading, spacing: Design.small) {
                Image(systemName: group.icon).foregroundStyle(Design.secondaryText)
                Text(value ?? "—").font(Design.headline).monospacedDigit()
                Text(title).microLabel().foregroundStyle(Design.secondaryText)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(Design.small)
                .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
        }.buttonStyle(.plain).accessibilityHint("查看" + group.rawValue + "预览")
    }

    private func preview(_ item: Shortcut) -> some View {
        VStack(spacing: Design.compact) {
            Image(systemName: item.symbol).font(Design.headline)
                .frame(width: Design.target, height: Design.target)
                .background(R7Theme.bgSurface2, in: Circle())
            Text(item.rawValue).microLabel()
        }
        .foregroundStyle(simulated.contains(item) ? Design.accent : Design.primaryText)
        .frame(maxWidth: .infinity).contentShape(Rectangle())
        .gesture(LongPressGesture(minimumDuration: 0.5).exclusively(before: TapGesture())
            .onEnded { result in
                switch result {
                case .first: activeGroup = item.group
                case .second: simulate(item)
                }
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(item.rawValue + "，本地模拟"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { simulate(item) }
        .accessibilityAction(named: Text("打开" + item.group.rawValue)) { activeGroup = item.group }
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
                    .padding(Design.small).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Design.panel, in: RoundedRectangle(cornerRadius: Design.radius))
                    .accessibilityElement(children: .combine)
            }
        }
    }

}
