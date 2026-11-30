import ActivityKit
import SwiftUI
import WidgetKit

private let lime = Color(red: 0.84, green: 0.97, blue: 0.54)

private struct RestCountdown: View {
    let context: ActivityViewContext<RestAttributes>

    var body: some View {
        if context.isStale {
            Text("0:00").monospacedDigit()
        } else {
            Text(timerInterval: context.state.start...context.state.end, countsDown: true, showsHours: false)
                .monospacedDigit()
        }
    }
}

@main
struct RestWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { context in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("deadset").font(.headline.bold()).foregroundStyle(lime)
                    Text(context.isStale ? "Rest complete" : "Rest timer").font(.subheadline)
                }
                Spacer()
                RestCountdown(context: context)
                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.trailing)
            }
            .padding()
            .foregroundStyle(.white)
            .activityBackgroundTint(Color(red: 0.09, green: 0.12, blue: 0.10))
            .activitySystemActionForegroundColor(lime)
            .widgetURL(URL(string: "deadset://rest"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("deadset", systemImage: "timer").foregroundStyle(lime)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    RestCountdown(context: context).font(.title2).multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.isStale ? "Rest complete" : "Rest timer")
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(lime)
            } compactTrailing: {
                RestCountdown(context: context).frame(width: 42).multilineTextAlignment(.trailing)
            } minimal: {
                Image(systemName: context.isStale ? "checkmark" : "timer").foregroundStyle(lime)
            }
            .widgetURL(URL(string: "deadset://rest"))
            .keylineTint(lime)
        }
    }
}
