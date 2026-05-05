import Foundation

let appGroupID = "group.com.brandonchanfennimore.dayprogress"

enum DisplayMode: String, CaseIterable, Codable {
    case percentageOnly = "percentage"
    case timeRemaining = "timeRemaining"
    case both = "both"

    var label: String {
        switch self {
        case .percentageOnly: return "Percentage"
        case .timeRemaining: return "Time Remaining"
        case .both: return "Both"
        }
    }
}

struct DayBoundaries: Codable {
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int

    static let `default` = DayBoundaries(startHour: 0, startMinute: 0, endHour: 23, endMinute: 59)

    var startTotalMinutes: Int { startHour * 60 + startMinute }
    var endTotalMinutes: Int { endHour * 60 + endMinute }
    var totalDayMinutes: Int { endTotalMinutes - startTotalMinutes }
}

struct CustomColor: Codable {
    var red: Double
    var green: Double
    var blue: Double
}

class SharedSettings {
    static let shared = SharedSettings()
    private let defaults: UserDefaults?

    private init() {
        defaults = UserDefaults(suiteName: appGroupID)
    }

    var displayMode: DisplayMode {
        get {
            guard let raw = defaults?.string(forKey: "displayMode"),
                  let mode = DisplayMode(rawValue: raw) else { return .both }
            return mode
        }
        set { defaults?.set(newValue.rawValue, forKey: "displayMode") }
    }

    var dayBoundaries: DayBoundaries {
        get {
            guard let data = defaults?.data(forKey: "dayBoundaries"),
                  let b = try? JSONDecoder().decode(DayBoundaries.self, from: data) else { return .default }
            return b
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults?.set(data, forKey: "dayBoundaries")
            }
        }
    }

    var accentColorName: String {
        get { defaults?.string(forKey: "accentColor") ?? "green" }
        set { defaults?.set(newValue, forKey: "accentColor") }
    }

    var customColors: [CustomColor] {
        get {
            guard let data = defaults?.data(forKey: "customColors"),
                  let colors = try? JSONDecoder().decode([CustomColor].self, from: data) else { return [] }
            return colors
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults?.set(data, forKey: "customColors")
            }
        }
    }

    static func currentProgress(at date: Date = Date()) -> DayProgress {
        let settings = SharedSettings.shared
        let boundaries = settings.dayBoundaries
        let calendar = Calendar.current

        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let second = calendar.component(.second, from: date)

        let currentTotalSeconds = (hour * 3600) + (minute * 60) + second
        let startTotalSeconds = boundaries.startTotalMinutes * 60
        let endTotalSeconds = boundaries.endTotalMinutes * 60

        let totalDaySeconds = endTotalSeconds - startTotalSeconds
        guard totalDaySeconds > 0 else { return DayProgress(percentage: 0, timeRemainingSeconds: 0) }

        let elapsed = currentTotalSeconds - startTotalSeconds
        let clamped = max(0, min(elapsed, totalDaySeconds))
        let percentage = Double(clamped) / Double(totalDaySeconds)
        let remaining = max(0, totalDaySeconds - clamped)

        return DayProgress(percentage: percentage, timeRemainingSeconds: remaining)
    }
}

struct DayProgress {
    let percentage: Double
    let timeRemainingSeconds: Int

    var percentageText: String { String(format: "%.1f%%", percentage * 100) }

    var timeRemainingText: String {
        let hours = timeRemainingSeconds / 3600
        let minutes = (timeRemainingSeconds % 3600) / 60
        return hours > 0 ? "\(hours)h \(minutes)m left" : "\(minutes)m left"
    }

    var shortTimeText: String {
        let hours = timeRemainingSeconds / 3600
        let minutes = (timeRemainingSeconds % 3600) / 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }
}
