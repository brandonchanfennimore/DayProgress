import SwiftUI

struct AccentColorOption: Identifiable, Hashable {
    let id: String
    let label: String
    let color: Color
}

let accentColorOptions: [AccentColorOption] = [
    .init(id: "green",  label: "Green",  color: .green),
    .init(id: "blue",   label: "Blue",   color: .blue),
    .init(id: "orange", label: "Orange", color: .orange),
    .init(id: "pink",   label: "Pink",   color: .pink),
    .init(id: "purple", label: "Purple", color: .purple),
    .init(id: "cyan",   label: "Cyan",   color: .cyan),
    .init(id: "yellow", label: "Yellow", color: .yellow),
    .init(id: "red",    label: "Red",    color: .red),
    .init(id: "mint",   label: "Mint",   color: .mint),
    .init(id: "indigo", label: "Indigo", color: .indigo),
]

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

// For dark accent colors, transparent-dark blends into the background, so we
// boost brightness to the same hue's full brightness instead.
func progressTrackColor(for color: Color) -> Color {
    let uiColor = UIColor(color)
    var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    uiColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
    if b < 0.35 {
        return Color(hue: Double(h), saturation: Double(s) * 0.7, brightness: 1.0).opacity(0.3)
    }
    return color.opacity(0.2)
}
