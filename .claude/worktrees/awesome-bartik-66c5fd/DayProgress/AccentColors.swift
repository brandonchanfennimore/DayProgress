import SwiftUI

struct AccentColorOption: Identifiable, Hashable {
    let id: String
    let label: String
    let color: Color
}

let accentColorOptions: [AccentColorOption] = [
    .init(id: "green", label: "Green", color: .green),
    .init(id: "blue", label: "Blue", color: .blue),
    .init(id: "orange", label: "Orange", color: .orange),
    .init(id: "pink", label: "Pink", color: .pink),
    .init(id: "purple", label: "Purple", color: .purple),
    .init(id: "cyan", label: "Cyan", color: .cyan),
    .init(id: "yellow", label: "Yellow", color: .yellow),
    .init(id: "red", label: "Red", color: .red),
    .init(id: "mint", label: "Mint", color: .mint),
    .init(id: "indigo", label: "Indigo", color: .indigo),
]

func widgetAccent(for name: String) -> Color {
    if name == "custom" {
        if let c = SharedSettings.shared.customColorComponents {
            return Color(red: c.red, green: c.green, blue: c.blue)
        }
        return .green
    }
    return accentColorOptions.first(where: { $0.id == name })?.color ?? .green
}
