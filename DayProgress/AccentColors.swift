import SwiftUI

struct AccentColorOption: Identifiable, Hashable {
    let id: String
    let label: String
    let color: Color
}

// 7 presets used in the edit sheet color grid
let accentColorOptions: [AccentColorOption] = [
    .init(id: "green",  label: "Green",  color: .green),
    .init(id: "blue",   label: "Blue",   color: .blue),
    .init(id: "orange", label: "Orange", color: .orange),
    .init(id: "cyan",   label: "Cyan",   color: .cyan),
    .init(id: "purple", label: "Purple", color: .purple),
    .init(id: "red",    label: "Red",    color: .red),
    .init(id: "yellow", label: "Yellow", color: .yellow),
]

/// Resolves a widget accent name (supports legacy "custom_N" format from the widget).
func widgetAccent(for name: String) -> Color {
    if name.hasPrefix("custom_"), let index = Int(name.dropFirst(7)) {
        let colors = SharedSettings.shared.customColors
        if index < colors.count {
            let c = colors[index]
            return Color(red: c.red, green: c.green, blue: c.blue)
        }
        return .green
    }
    return accentColorOptions.first(where: { $0.id == name })?.color ?? .green
}

/// Resolves a timer's accent color. Custom timers store their color directly.
func timerAccentColor(colorName: String, customColor: CustomColor?) -> Color {
    if colorName == "custom", let c = customColor {
        return Color(red: c.red, green: c.green, blue: c.blue)
    }
    return accentColorOptions.first(where: { $0.id == colorName })?.color ?? .blue
}

/// For dark accent colors, boost track brightness so it doesn't blend into backgrounds.
func progressTrackColor(for color: Color) -> Color {
    let uiColor = UIColor(color)
    var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    uiColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
    if b < 0.35 {
        return Color(hue: Double(h), saturation: Double(s) * 0.7, brightness: 1.0).opacity(0.3)
    }
    return color.opacity(0.2)
}
