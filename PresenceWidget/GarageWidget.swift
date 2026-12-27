import SwiftUI
import WidgetKit

private struct GarageEntry: TimelineEntry {
    let date = Date()
}

private struct GarageProvider: TimelineProvider {
    func placeholder(in context: Context) -> GarageEntry { GarageEntry() }

    func getSnapshot(in context: Context, completion: @escaping (GarageEntry) -> Void) {
        completion(GarageEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GarageEntry>) -> Void) {
        // No shared container in the sideload build. Polling cannot change the placeholder.
        completion(Timeline(entries: [GarageEntry()], policy: .never))
    }
}

struct GarageWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GarageStatus", provider: GarageProvider()) { _ in
            GarageWidgetView()
                .widgetURL(GarageRoute.status.url)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [Color(red: 0.06, green: 0.15, blue: 0.26), .black],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("飞凡 R7 · 车况")
        .description("车况待同步，点按查看导入记录。车控仅供预览。")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular,
                            .accessoryRectangular, .accessoryInline])
    }
}

private struct GarageWidgetView: View {
    @Environment(\.widgetFamily) private var family

    @ViewBuilder var body: some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Image(systemName: "lock.slash")
                Text("未知").font(.caption)
            }.accessibilityElement(children: .ignore).accessibilityLabel("车锁未知，打开车况文件")
        case .accessoryInline:
            Text("R7 续航未知 · 车锁未知")
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Text("R7 · 续航未知").font(.headline)
                Text("车锁未知 · 待同步").font(.caption)
            }.accessibilityElement(children: .combine)
        default:
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Label("飞凡 R7", systemImage: "car.side.fill").font(.headline).foregroundStyle(.cyan)
                    Text("续航 未知").font(.body.bold())
                    Text("车锁 未知").font(.subheadline)
                    Text("打开 App 刷新").font(.caption).foregroundStyle(.cyan)
                }
                .accessibilityElement(children: .combine)
                .accessibilityHint("打开车况文件，手动导入记录")
                if family == .systemMedium {
                    Spacer(minLength: 0)
                    VStack(spacing: 4) {
                        Text("车控未接通").font(.caption)
                        Grid(horizontalSpacing: 8, verticalSpacing: 4) {
                            GridRow { shortcut(.lock); shortcut(.unlock) }
                            GridRow { shortcut(.climate); shortcut(.locate) }
                        }
                    }
                }
            }
            .foregroundStyle(.white)
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func shortcut(_ route: GarageRoute) -> some View {
        Link(destination: route.url) {
            VStack(spacing: 2) {
                Image(systemName: route.symbol).foregroundStyle(.cyan)
                Text(route.title).font(.caption)
            }
            .frame(width: 60, height: 44)
            .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        }.accessibilityLabel(route.title + "，打开车控预览，未接通")
    }
}
