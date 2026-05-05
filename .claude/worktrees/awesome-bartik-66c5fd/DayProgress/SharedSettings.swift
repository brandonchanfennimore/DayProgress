import Foundation

// MARK: - App Group Identifier
// Change this to match your actual App Group ID from Xcode entitlements
let appGroupID = "group.com.brandonchanfennimore.dayprogress"
// MARK: - Display Mode
enum DisplayMode: String, CaseIterable, Codable {
    case percentageOnly = "percentage"
    case timeRemaining = "timeRemaining"
    case both = "both"
    
    var label: String {
        switch self {
        case .percentageOnly: return "Percentage Only"
        case .timeRemaining: return "Time Remaining"
        case .both: return "Both"
        }
    }
}

// MARK: - Day Boundaries
struct DayBoundaries: Codable {
    var startHour: Int      // 0-23
    var startMinute: Int    // 0-59
    var endHour: Int        // 0-23
    var endMinute: Int      // 0-59
    
    static let `default` = DayBoundaries(
        startHour: 0, startMinute: 0,
        endHour: 23, endMinute: 59
    )
    
    var startTotalMinutes: Int { startHour * 60 + startMinute }
    var endTotalMinutes: Int { endHour * 60 + endMinute }
    var totalDayMinutes: Int { endTotalMinutes - startTotalMinutes }
}

// MARK: - Shared Settings
class SharedSettings {
    static let shared = SharedSettings()
    
    private let defaults: UserDefaults?
    
    private init() {
        defaults = UserDefaults(suiteName: appGroupID)
    }
    
    // MARK: Display Mode
    var displayMode: DisplayMode {
        get {
            guard let raw = defaults?.string(forKey: "displayMode"),
                  let mode = DisplayMode(rawValue: raw) else {
                return .both
            }
            return mode
        }
        set {
            defaults?.set(newValue.rawValue, forKey: "displayMode")
        }
    }
    
    // MARK: Day Boundaries
    var dayBoundaries: DayBoundaries {
        get {
            guard let data = defaults?.data(forKey: "dayBoundaries"),
                  let boundaries = try? JSONDecoder().decode(DayBoundaries.self, from: data) else {
                return .default
            }
            return boundaries
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults?.set(data, forKey: "dayBoundaries")
            }
        }
    }
    
    // MARK: Accent Color
    var accentColorName: String {
        get { defaults?.string(forKey: "accentColor") ?? "green" }
        set { defaults?.set(newValue, forKey: "accentColor") }
    }

    // MARK: Custom Color (RGB components, each 0.0–1.0)
    var customColorComponents: (red: Double, green: Double, blue: Double)? {
        get {
            guard defaults?.object(forKey: "customColorRed") != nil else { return nil }
            let r = defaults?.double(forKey: "customColorRed") ?? 1.0
            let g = defaults?.double(forKey: "customColorGreen") ?? 0.0
            let b = defaults?.double(forKey: "customColorBlue") ?? 0.0
            return (r, g, b)
        }
        set {
            if let c = newValue {
                defaults?.set(c.red, forKey: "customColorRed")
                defaults?.set(c.green, forKey: "customColorGreen")
                defaults?.set(c.blue, forKey: "customColorBlue")
            } else {
                defaults?.removeObject(forKey: "customColorRed")
                defaults?.removeObject(forKey: "customColorGreen")
                defaults?.removeObject(forKey: "customColorBlue")
            }
        }
    }
    
    // MARK: - Computed Progress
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
        guard totalDaySeconds > 0 else {
            return DayProgress(percentage: 0, timeRemainingSeconds: 0)
        }
        
        let elapsed = currentTotalSeconds - startTotalSeconds
        let clamped = max(0, min(elapsed, totalDaySeconds))
        let percentage = Double(clamped) / Double(totalDaySeconds)
        let remaining = max(0, totalDaySeconds - clamped)
        
        return DayProgress(percentage: percentage, timeRemainingSeconds: remaining)
    }
}

// MARK: - Progress Data
struct DayProgress {
    let percentage: Double          // 0.0 ... 1.0
    let timeRemainingSeconds: Int
    
    var percentageText: String {
        String(format: "%.1f%%", percentage * 100)
    }
    
    var timeRemainingText: String {
        let hours = timeRemainingSeconds / 3600
        let minutes = (timeRemainingSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m left"
        } else {
            return "\(minutes)m left"
        }
    }
    
    var shortTimeText: String {
        let hours = timeRemainingSeconds / 3600
        let minutes = (timeRemainingSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}
