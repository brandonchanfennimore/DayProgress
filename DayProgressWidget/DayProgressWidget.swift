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
    @Environment(\.colorScheme) private var colorScheme
    var color: Color { readableAccent(widgetAccent(for: entry.accentColorName), for: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Day")
                .font(.paperMono(.caption2))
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
                                .font(.paperMono(.subheadline, weight: .bold))
                                .minimumScaleFactor(0.6)
                        } else {
                            Text(entry.progress.percentageText)
                                .font(.paperMono(.title2, weight: .bold))
                                .minimumScaleFactor(0.6)
                        }
                        if entry.displayMode == .both {
                            Text(entry.progress.shortTimeText)
                                .font(.paperMono(.caption2))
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
    @Environment(\.colorScheme) private var colorScheme
    var color: Color { readableAccent(widgetAccent(for: entry.accentColorName), for: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Day Progress")
                    .font(.paperMono(.headline))
                Spacer()
                Text(entry.date, style: .time)
                    .font(.paperMono(.caption))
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
                        .font(.paperMono(.body, weight: .semibold))
                }
                Spacer()
                if entry.displayMode == .timeRemaining || entry.displayMode == .both {
                    Text(entry.progress.timeRemainingText)
                        .font(.paperMono(.body))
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
    @Environment(\.colorScheme) private var colorScheme
    var color: Color { readableAccent(widgetAccent(for: entry.accentColorName), for: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Day Progress")
                        .font(.paperMono(.title2, weight: .bold))
                    Text(entry.date.formatted(date: .complete, time: .omitted))
                        .font(.paperMono(.subheadline))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(entry.date, style: .time)
                    .font(.paperMono(.title3))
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
                            .font(.paperMono(.title, weight: .bold))
                        Text(entry.progress.timeRemainingText)
                            .font(.paperMono(.caption))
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

/// Widget background from Assets: white in light mode, black in dark mode.
/// Asset colors survive WidgetKit's view archiving; closure-based UIColors don't.
private let widgetBackground = Color("WidgetBackground")
