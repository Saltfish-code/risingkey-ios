import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PresenceWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: KeyPresenceAttributes.self) { context in
            VStack(alignment: .leading, spacing: 8) {
                Label(context.attributes.mode, systemImage: "car.side")
                Text(context.state.status).font(.headline)
                if let start = context.state.guideStart {
                    Text(timerInterval: start...start.addingTimeInterval(45), countsDown: true)
                        .font(.title.bold()).monospacedDigit()
                }
            }.padding().activityBackgroundTint(.black).foregroundStyle(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) { Text(context.state.status) }
            } compactLeading: {
                Image(systemName: "car.side")
            } compactTrailing: {
                Text("BLE")
            } minimal: {
                Image(systemName: "car.side")
            }
        }
    }
}
