import WidgetKit
import SwiftUI

// MARK: - Timeline Provider
struct DayProgressProvider: TimelineProvider {

    func placeholder(in context: Context) -> DayProgressEntry {
        DayProgressEntry(
            date: Date(),
            progress: DayProgress(percentage: 0.5, timeRemainingSeconds: 43200),
            displayMode: .both,
            accentColorName: "green"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DayProgressEntry) -> Void) {
        completion(makeEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayProgressEntry>) -> Void) {
        var entries: [DayProgressEntry] = []
        let now = Date()
        for minuteOffset in 0..<30 {
            let entryDate = Calendar.current.date(byAdding: .minute, value: minuteOffset, to: now)!
            entries.append(makeEntry(for: entryDate))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func makeEntry(for date: Date) -> DayProgressEntry {
        let progress = SharedSettings.currentProgress(at: date)
        let settings = SharedSettings.shared
        return DayProgressEntry(
            date: date,
            progress: progress,
            displayMode: settings.displayMode,
            accentColorName: settings.accentColorName
        )
    }
}

// MARK: - Timeline Entry
struct DayProgressEntry: TimelineEntry {
    let date: Date
    let progress: DayProgress
    let displayMode: DisplayMode
    let accentColorName: String
}

// MARK: - Shared Progress Bar
struct WidgetProgressBar: View {
    let percentage: Double
    let color: Color
    let height: CGFloat
    let cornerRadius: CGFloat

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(progressTrackColor(for: color))
                Rectangle()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(percentage))
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        }
        .frame(height: height)
    }
}

// MARK: - Small Widget View
struct SmallWidgetView: View {
    let entry: DayProgressEntry
    var color: Color { widgetAccent(for: entry.accentColorName) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Day")
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(.secondary)

            Spacer()

            HStack {
                Spacer()
                ZStack {
                    Circle()
                        .stroke(progressTrackColor(for: color), lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: CGFloat(entry.progress.percentage))
                        .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 1) {
                        if entry.displayMode == .timeRemaining {
                            Text(entry.progress.shortTimeText)
                                .font(.system(.subheadline, design: .monospaced))
                                .fontWeight(.bold)
                                .minimumScaleFactor(0.6)
                        } else {
                            Text(entry.progress.percentageText)
                                .font(.system(.title2, design: .monospaced))
                                .fontWeight(.bold)
                                .minimumScaleFactor(0.6)
                        }
                        if entry.displayMode == .both {
                            Text(entry.progress.shortTimeText)
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundColor(.secondary)
                                .minimumScaleFactor(0.6)
                        }
                    }
                }
                Spacer()
            }

            Spacer()
        }
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }
}

// MARK: - Medium Widget View
struct MediumWidgetView: View {
    let entry: DayProgressEntry
    var color: Color { widgetAccent(for: entry.accentColorName) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Day Progress")
                    .font(.headline)
                Spacer()
                Text(entry.date, style: .time)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            WidgetProgressBar(
                percentage: entry.progress.percentage,
                color: color,
                height: 24,
                cornerRadius: 8
            )

            HStack {
                if entry.displayMode == .percentageOnly || entry.displayMode == .both {
                    Text(entry.progress.percentageText)
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                }
                Spacer()
                if entry.displayMode == .timeRemaining || entry.displayMode == .both {
                    Text(entry.progress.timeRemainingText)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }
}

// MARK: - Large Widget View
struct LargeWidgetView: View {
    let entry: DayProgressEntry
    var color: Color { widgetAccent(for: entry.accentColorName) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Day Progress")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text(entry.date.formatted(date: .complete, time: .omitted))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(entry.date, style: .time)
                    .font(.system(.title3, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack {
                Spacer()
                ZStack {
                    Circle()
                        .stroke(progressTrackColor(for: color), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: CGFloat(entry.progress.percentage))
                        .stroke(color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 4) {
                        Text(entry.progress.percentageText)
                            .font(.system(.title, design: .monospaced))
                            .fontWeight(.bold)
                        Text(entry.progress.timeRemainingText)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(width: 160, height: 160)
                Spacer()
            }

            Spacer()

            WidgetProgressBar(
                percentage: entry.progress.percentage,
                color: color,
                height: 12,
                cornerRadius: 6
            )
        }
        .padding()
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }
}

// MARK: - Widget Configuration
struct DayProgressWidget: Widget {
    let kind: String = "DayProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DayProgressProvider()) { entry in
            DayProgressWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Day Progress")
        .description("See how much of your day has passed.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Entry View Router
struct DayProgressWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: DayProgressEntry

    var body: some View {
        switch family {
        case .systemSmall:  SmallWidgetView(entry: entry)
        case .systemMedium: MediumWidgetView(entry: entry)
        case .systemLarge:  LargeWidgetView(entry: entry)
        default:            MediumWidgetView(entry: entry)
        }
    }
}

#Preview("Small", as: .systemSmall) {
    DayProgressWidget()
} timeline: {
    DayProgressEntry(date: .now, progress: DayProgress(percentage: 0.007, timeRemainingSeconds: 86100), displayMode: .both, accentColorName: "green")
}

#Preview("Medium", as: .systemMedium) {
    DayProgressWidget()
} timeline: {
    DayProgressEntry(date: .now, progress: DayProgress(percentage: 0.007, timeRemainingSeconds: 86100), displayMode: .both, accentColorName: "green")
}

/// Widget background: system white in light mode, #141413 in dark mode.
private let widgetBackground = Color(UIColor { traits in
    traits.userInterfaceStyle == .dark
        ? UIColor(red: 0x14 / 255, green: 0x14 / 255, blue: 0x13 / 255, alpha: 1)
        : .systemBackground
})
