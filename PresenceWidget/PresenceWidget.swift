import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PresenceWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: KeyPresenceAttributes.self) { context in
            VStack(alignment: .leading, spacing: 6) {
                Label(context.attributes.mode + " · 车控未接通", systemImage: "car.side")
                details(context)
            }.padding().activityBackgroundTint(.black).foregroundStyle(.white)
        } dynamicIsland: { context in
            let phase = PresenceDisplay.phase(stale: context.isStale, start: context.state.guideStart, now: Date())
            let icon = phase == .stale ? "clock.badge.exclamationmark" :
                (phase == .finished ? "timer" : "car.side")
            return DynamicIsland {
                DynamicIslandExpandedRegion(.center) { Text("BLE · 车控未接通").font(.caption) }
                DynamicIslandExpandedRegion(.bottom) { details(context) }
            } compactLeading: {
                Image(systemName: icon)
            } compactTrailing: {
                switch phase {
                case .countdown(let interval):
                    Text(timerInterval: interval, countsDown: true, showsHours: false)
                        .monospacedDigit().frame(width: 48)
                case .finished: Text("到时")
                case .stale: Text("过期")
                case .status: Text("BLE")
                }
            } minimal: {
                Image(systemName: icon)
            }
        }
    }

    @ViewBuilder
    private func details(_ context: ActivityViewContext<KeyPresenceAttributes>) -> some View {
        switch PresenceDisplay.phase(stale: context.isStale, start: context.state.guideStart, now: Date()) {
        case .stale:
            Text("信息已过期 · 请打开应用核对")
        case .finished:
            Text("计时结束 · 请返回应用核对")
        case .status:
            Text(context.state.status).font(.headline).lineLimit(2)
        case .countdown(let interval):
            VStack(alignment: .leading, spacing: 2) {
                Text(context.state.status).lineLimit(2)
                Text(timerInterval: interval, countsDown: true, showsHours: false)
                    .font(.title2.bold()).monospacedDigit()
            }
        }
    }
}
