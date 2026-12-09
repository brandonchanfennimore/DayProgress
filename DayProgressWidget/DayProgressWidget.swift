import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Configuration (which progress bar the widget shows)

struct ProgressBarEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Progress Bar"
    static let defaultQuery = ProgressBarQuery()
    static let today = ProgressBarEntity(id: "default", name: "Time Left Today")

    let id: String
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct ProgressBarQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ProgressBarEntity] {
        try await suggestedEntities().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [ProgressBarEntity] {
        [.today] + SharedSettings.shared.customTimers.map { ProgressBarEntity(id: $0.id.uuidString, name: $0.name) }
    }

    func defaultResult() async -> ProgressBarEntity? { .today }
}

struct SelectProgressBarIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose Progress Bar"
    static let description = IntentDescription("Pick which progress bar this widget shows.")

    @Parameter(title: "Progress Bar")
    var progressBar: ProgressBarEntity?
}

// MARK: - Timeline Provider
struct DayProgressProvider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> DayProgressEntry {
        DayProgressEntry(
            date: Date(),
            name: "Time Left Today",
            progress: DayProgress(percentage: 0.5, timeRemainingSeconds: 43200),
            displayMode: .both,
            themeID: Theme.system.id
        )
    }

    func snapshot(for configuration: SelectProgressBarIntent, in context: Context) async -> DayProgressEntry {
        makeEntry(for: Date(), barID: configuration.progressBar?.id)
    }

    func timeline(for configuration: SelectProgressBarIntent, in context: Context) async -> Timeline<DayProgressEntry> {
        let now = Date()
        let entries = (0..<30).map { makeEntry(for: now.addingTimeInterval(Double($0) * 60), barID: configuration.progressBar?.id) }
        return Timeline(entries: entries, policy: .atEnd)
    }

    /// Falls back to "Time Left Today" when nothing is picked or the picked bar was deleted.
    private func makeEntry(for date: Date, barID: String?) -> DayProgressEntry {
        let settings = SharedSettings.shared
        if let barID, let timer = settings.customTimers.first(where: { $0.id.uuidString == barID }) {
            return DayProgressEntry(date: date, name: timer.name, progress: timer.dayProgress(at: date),
                                    displayMode: timer.displayMode, themeID: timer.themeID)
        }
        return DayProgressEntry(date: date, name: ProgressBarEntity.today.name,
                                progress: SharedSettings.currentProgress(at: date),
                                displayMode: settings.displayMode, themeID: settings.defaultThemeID)
    }
}

// MARK: - Timeline Entry
struct DayProgressEntry: TimelineEntry {
    let date: Date
    let name: String
    let progress: DayProgress
    let displayMode: DisplayMode
    let themeID: String
    var theme: Theme { Theme.named(themeID) }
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
    var color: Color { readableAccent(entry.theme.accent, for: entry.theme.scheme ?? colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.name)
                .font(.paperMono(.caption2))
                .lineLimit(1)
                .foregroundStyle(.secondary)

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
                                .foregroundStyle(.secondary)
                                .minimumScaleFactor(0.6)
                        }
                    }
                }
                Spacer()
            }

            Spacer()
        }
        .themed(entry.theme)
        .containerBackground(for: .widget) {
            widgetBackground(entry.theme)
        }
    }
}

// MARK: - Medium Widget View
struct MediumWidgetView: View {
    let entry: DayProgressEntry
    @Environment(\.colorScheme) private var colorScheme
    var color: Color { readableAccent(entry.theme.accent, for: entry.theme.scheme ?? colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(entry.name)
                    .font(.paperMono(.headline))
                    .lineLimit(1)
                Spacer()
                Text(entry.date, style: .time)
                    .font(.paperMono(.caption))
                    .foregroundStyle(.secondary)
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
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(10)
        .themed(entry.theme)
        .containerBackground(for: .widget) {
            widgetBackground(entry.theme)
        }
    }
}

// MARK: - Large Widget View
struct LargeWidgetView: View {
    let entry: DayProgressEntry
    @Environment(\.colorScheme) private var colorScheme
    var color: Color { readableAccent(entry.theme.accent, for: entry.theme.scheme ?? colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.name)
                        .font(.paperMono(.title2, weight: .bold))
                        .lineLimit(1)
                    Text(entry.date.formatted(date: .complete, time: .omitted))
                        .font(.paperMono(.subheadline))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(entry.date, style: .time)
                    .font(.paperMono(.title3))
                    .foregroundStyle(.secondary)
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
                            .foregroundStyle(.secondary)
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
        .themed(entry.theme)
        .containerBackground(for: .widget) {
            widgetBackground(entry.theme)
        }
    }
}

// MARK: - Widget Configuration
struct DayProgressWidget: Widget {
    let kind: String = "DayProgressWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectProgressBarIntent.self, provider: DayProgressProvider()) { entry in
            DayProgressWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Day Progress")
        .description("Shows one of your progress bars in its theme. Touch and hold to pick which.")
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
    DayProgressEntry(date: .now, name: "Time Left Today", progress: DayProgress(percentage: 0.6, timeRemainingSeconds: 30000), displayMode: .both, themeID: "dracula")
}

#Preview("Medium", as: .systemMedium) {
    DayProgressWidget()
} timeline: {
    DayProgressEntry(date: .now, name: "Time Left Today", progress: DayProgress(percentage: 0.6, timeRemainingSeconds: 30000), displayMode: .both, themeID: "solarizedLight")
}

/// Palette themes use their editor background. Light/Dark force white/black;
/// System uses the asset color (white/black by phone setting), since asset colors survive
/// WidgetKit's view archiving and closure-based UIColors don't.
private func widgetBackground(_ theme: Theme) -> Color {
    if let palette = theme.palette { return Color(hex: palette.background) }
    switch theme.scheme {
    case .light: return .white
    case .dark: return .black
    default: return Color("WidgetBackground")
    }
}
