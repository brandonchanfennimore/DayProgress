import ActivityKit
import SwiftUI
import WidgetKit

// MARK: - Timer Live Activity (lock screen + Dynamic Island)

struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerActivityAttributes.self) { context in
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: context.state.pausedRemaining == nil ? "timer" : "pause.fill")
                        .font(.title2)
                    Spacer()
                    LiveCountdownText(state: context.state)
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                }
                if context.attributes.showProgressBar {
                    LiveProgressBar(attributes: context.attributes, state: context.state)
                }
            }
            .foregroundStyle(context.attributes.color)
            .tint(context.attributes.color)
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    LiveCountdownText(state: context.state)
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(context.attributes.color)
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(context.attributes.color)
            } compactTrailing: {
                LiveCountdownText(state: context.state)
                    .foregroundStyle(context.attributes.color)
                    .frame(maxWidth: 64)
            } minimal: {
                Image(systemName: "timer").foregroundStyle(context.attributes.color)
            }
        }
    }
}

/// iOS animates the running bar itself; paused shows a fixed value.
struct LiveProgressBar: View {
    let attributes: TimerActivityAttributes
    let state: TimerActivityAttributes.ContentState

    var body: some View {
        if let paused = state.pausedRemaining {
            ProgressView(value: 1 - paused / attributes.duration)
        } else {
            let start = state.endDate.addingTimeInterval(-attributes.duration)
            ProgressView(timerInterval: start...state.endDate, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
        }
    }
}

/// iOS counts the Live Activity down itself, but only to the second:
/// Live Activities can't redraw fast enough to show milliseconds.
struct LiveCountdownText: View {
    let state: TimerActivityAttributes.ContentState

    var body: some View {
        Group {
            if let paused = state.pausedRemaining {
                Text(countdownString(paused, milliseconds: false))
            } else {
                Text(timerInterval: min(Date(), state.endDate)...state.endDate, countsDown: true)
            }
        }
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
    }
}
