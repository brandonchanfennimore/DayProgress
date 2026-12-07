import ActivityKit
import SwiftUI

// Shared by the app (starts/updates the Live Activity) and the widget extension (draws it).

nonisolated struct TimerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var endDate: Date
        /// Non-nil while paused; the lock screen shows this frozen value instead of counting down.
        var pausedRemaining: TimeInterval?
    }

    var red: Double
    var green: Double
    var blue: Double
    var showMilliseconds: Bool
    var showProgressBar: Bool
    /// Full timer length, so the progress bar knows where it started.
    var duration: TimeInterval

    var color: Color { Color(red: red, green: green, blue: blue) }
}

/// Splits a countdown into display units: ["1", "05", "09"] (hours only when > 0)
/// plus hundredths ("42") when milliseconds are shown.
nonisolated func countdownUnits(_ t: TimeInterval, milliseconds: Bool) -> (units: [String], fraction: String?) {
    let t = max(0, t)
    // Without milliseconds, round up so "00:01" stays until the very end, like the Clock app.
    let hundredths = milliseconds ? Int(t * 100) : Int(t.rounded(.up)) * 100
    let total = hundredths / 100
    var units = [String(format: "%02d", total / 60 % 60), String(format: "%02d", total % 60)]
    if total >= 3600 { units.insert(String(total / 3600), at: 0) }
    return (units, milliseconds ? String(format: "%02d", hundredths % 100) : nil)
}

/// "1:05:09" or "05:09.42"
nonisolated func countdownString(_ t: TimeInterval, milliseconds: Bool) -> String {
    let parts = countdownUnits(t, milliseconds: milliseconds)
    return parts.units.joined(separator: ":") + (parts.fraction.map { "." + $0 } ?? "")
}
