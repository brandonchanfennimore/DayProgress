import Foundation

let appGroupID = "group.com.brandonchanfennimore.dayprogress"

// MARK: - Display Mode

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

    var shortLabel: String {
        switch self {
        case .percentageOnly: return "%"
        case .timeRemaining: return "Time"
        case .both: return "Both"
        }
    }
}

// MARK: - App Appearance

enum AppAppearance: String, CaseIterable, Codable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

// MARK: - Day Boundaries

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

// MARK: - Custom Color

struct CustomColor: Codable {
    var red: Double
    var green: Double
    var blue: Double
}

// MARK: - Progress Timer

struct ProgressTimer: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    var startDate: Date
    var endDate: Date
    var accentColorName: String = "blue"
    var customColor: CustomColor? = nil
    var displayMode: DisplayMode = .both

    func dayProgress(at date: Date = Date()) -> DayProgress {
        let total = endDate.timeIntervalSince(startDate)
        guard total > 0 else { return DayProgress(percentage: 0, timeRemainingSeconds: 0) }
        let elapsed = date.timeIntervalSince(startDate)
        let clamped = max(0, min(elapsed, total))
        let remaining = max(0, Int(endDate.timeIntervalSince(date)))
        return DayProgress(percentage: clamped / total, timeRemainingSeconds: remaining)
    }
}

// MARK: - Shared Settings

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

    // Index 0 holds the default Day Progress timer's custom color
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

    var customTimers: [ProgressTimer] {
        get {
            guard let data = defaults?.data(forKey: "customTimers"),
                  let timers = try? JSONDecoder().decode([ProgressTimer].self, from: data) else { return [] }
            return timers
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults?.set(data, forKey: "customTimers")
            }
        }
    }

    var appearance: AppAppearance {
        get {
            guard let raw = defaults?.string(forKey: "appearance"),
                  let a = AppAppearance(rawValue: raw) else { return .system }
            return a
        }
        set { defaults?.set(newValue.rawValue, forKey: "appearance") }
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

// MARK: - Day Progress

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
