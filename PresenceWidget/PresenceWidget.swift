import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PresenceWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: KeyPresenceAttributes.self) { context in
            HStack(spacing: 14) {
                Image(systemName: "car.side").font(.title).foregroundStyle(.teal)
                VStack(alignment: .leading, spacing: 4) {
                    Text("无感验证 · 蓝牙扫描").font(.headline)
                    Text(context.isStale ? "广播记录已过期" : context.state.status).font(.subheadline)
                }
                Spacer()
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("无感验证", systemImage: "car.side")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.isStale ? "广播记录已过期" : context.state.status)
                }
            } compactLeading: {
                Image(systemName: "car.side")
            } compactTrailing: {
                Image(systemName: context.isStale ? "clock" : "antenna.radiowaves.left.and.right")
            } minimal: {
                Image(systemName: context.isStale ? "clock" : "car.side")
            }
        }
    }
}
