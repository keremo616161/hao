import ActivityKit
import SwiftUI
import WidgetKit

@main
struct FocusWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: Focus.self) { context in
            HStack {
                Image(systemName: context.attributes.symbol).foregroundStyle(.mint)
                Text(context.attributes.title).lineLimit(1)
                Spacer()
                Countdown(context: context)
            }
            .padding()
            .activityBackgroundTint(.black)
            .foregroundStyle(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.attributes.symbol).foregroundStyle(.mint)
                }
                DynamicIslandExpandedRegion(.trailing) { Countdown(context: context) }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.attributes.title).lineLimit(1)
                    ProgressView(timerInterval: context.attributes.start...context.state.end, countsDown: false)
                        .labelsHidden().tint(.mint)
                }
            } compactLeading: {
                Image(systemName: context.attributes.symbol).foregroundStyle(.mint)
            } compactTrailing: {
                Countdown(context: context)
            } minimal: {
                Image(systemName: context.isStale ? "checkmark" : context.attributes.symbol)
            }
        }
    }
}

struct Countdown: View {
    let context: ActivityViewContext<Focus>
    var body: some View {
        if context.isStale {
            Image(systemName: "checkmark.circle.fill")
        } else {
            Text(timerInterval: context.attributes.start...context.state.end, countsDown: true)
                .monospacedDigit().font(.caption).frame(width: 58)
        }
    }
}
