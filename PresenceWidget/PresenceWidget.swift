import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PresenceWidgets: WidgetBundle {
    var body: some Widget {
        GarageWidget()
        PresenceWidget()
    }
}

struct PresenceWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: KeyPresenceAttributes.self) { context in
            let phase = displayPhase(context)
            VStack(alignment: .leading, spacing: 6) {
                Label(context.attributes.mode + " · 车控未接通", systemImage: "car.side")
                details(context, phase: phase)
            }.padding().activityBackgroundTint(.black).foregroundStyle(.white)
        } dynamicIsland: { context in
            let phase = displayPhase(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.center) { Text("BLE · 车控未接通").font(.caption) }
                DynamicIslandExpandedRegion(.bottom) { details(context, phase: phase) }
            } compactLeading: {
                symbol(phase)
            } compactTrailing: {
                Group {
                    switch phase {
                    case .countdown(let interval):
                        Text(timerInterval: interval, countsDown: true, showsHours: false)
                            .monospacedDigit()
                            .frame(maxWidth: 48)
                    case .interrupted: Text("中断")
                    case .finished: Text("到时")
                    case .stale: Text("过期")
                    case .status: Text("BLE")
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            } minimal: {
                symbol(phase)
            }
        }
    }

    private func displayPhase(_ context: ActivityViewContext<KeyPresenceAttributes>) -> PresenceDisplay.Phase {
        PresenceDisplay.phase(stale: context.isStale, start: context.state.guideStart,
                              now: Date(), status: context.state.status)
    }

    private func symbol(_ phase: PresenceDisplay.Phase) -> some View {
        let name: String
        switch phase {
        case .stale: name = "clock.fill"
        case .finished: name = "timer"
        case .interrupted: name = "exclamationmark.triangle.fill"
        case .countdown, .status: name = "car.side"
        }
        return Image(systemName: name).resizable().scaledToFit().frame(width: 20, height: 18)
    }

    @ViewBuilder
    private func details(_ context: ActivityViewContext<KeyPresenceAttributes>, phase: PresenceDisplay.Phase) -> some View {
        switch phase {
        case .interrupted:
            Text(PresenceDisplay.statusText(context.state.status)).lineLimit(2)
        case .stale:
            Text("信息已过期 · 请打开应用核对")
        case .finished:
            Text("计时结束 · 请返回应用核对")
        case .status:
            Text(PresenceDisplay.statusText(context.state.status)).font(.headline).lineLimit(2)
        case .countdown(let interval):
            VStack(alignment: .leading, spacing: 2) {
                Text(PresenceDisplay.statusText(context.state.status)).lineLimit(2)
                Text(timerInterval: interval, countsDown: true, showsHours: false)
                    .font(.title2.bold()).monospacedDigit()
            }
        }
    }
}
