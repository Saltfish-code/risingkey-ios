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
                    Text(context.state.status).font(.subheadline)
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
                    Text(context.state.status)
                }
            } compactLeading: {
                Image(systemName: "car.side")
            } compactTrailing: {
                Image(systemName: "antenna.radiowaves.left.and.right")
            } minimal: {
                Image(systemName: "car.side")
            }
        }
    }
}
