import WidgetKit
import SwiftUI

// MARK: - Lock Screen Widget
struct LockScreenWidget: Widget {
    let kind: String = "DayProgressLockScreen"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DayProgressProvider()) { entry in
            LockScreenWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Day Progress (Lock Screen)")
        .description("Day progress for your lock screen.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

// MARK: - Lock Screen Entry View Router
struct LockScreenWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: DayProgressEntry
    
    var body: some View {
        switch family {
        case .accessoryCircular:
            AccessoryCircularView(entry: entry)
        case .accessoryRectangular:
            AccessoryRectangularView(entry: entry)
        case .accessoryInline:
            AccessoryInlineView(entry: entry)
        default:
            AccessoryCircularView(entry: entry)
        }
    }
}

// MARK: - Circular (lock screen gauge)
struct AccessoryCircularView: View {
    let entry: DayProgressEntry
    
    var body: some View {
        Gauge(value: entry.progress.percentage) {
            Text("Day")
                .font(.system(.caption2, design: .monospaced))
        } currentValueLabel: {
            Text("\(Int(entry.progress.percentage * 100))%")
                .font(.system(.body, design: .monospaced))
                .fontWeight(.bold)
        }
        .gaugeStyle(.accessoryCircular)
        .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - Rectangular (lock screen bar)
struct AccessoryRectangularView: View {
    let entry: DayProgressEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Day Progress")
                    .font(.headline)
                    .widgetAccentable()
                Spacer()
                Text(entry.progress.percentageText)
                    .font(.system(.caption, design: .monospaced))
            }
            
            Gauge(value: entry.progress.percentage) {
                EmptyView()
            }
            .gaugeStyle(.accessoryLinear)
            
            if entry.displayMode == .timeRemaining || entry.displayMode == .both {
                Text(entry.progress.timeRemainingText)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundColor(.secondary)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - Inline (single line on lock screen)
struct AccessoryInlineView: View {
    let entry: DayProgressEntry
    
    var body: some View {
        switch entry.displayMode {
        case .percentageOnly:
            Text("Day: \(entry.progress.percentageText)")
        case .timeRemaining:
            Text("Day: \(entry.progress.shortTimeText) left")
        case .both:
            Text("Day: \(entry.progress.percentageText) · \(entry.progress.shortTimeText)")
        }
    }
}

#Preview("Circular", as: .accessoryCircular) {
    LockScreenWidget()
} timeline: {
    DayProgressEntry(date: .now, progress: DayProgress(percentage: 0.63, timeRemainingSeconds: 26640), displayMode: .both, accentColorName: "green")
}

#Preview("Rectangular", as: .accessoryRectangular) {
    LockScreenWidget()
} timeline: {
    DayProgressEntry(date: .now, progress: DayProgress(percentage: 0.63, timeRemainingSeconds: 26640), displayMode: .both, accentColorName: "green")
}
