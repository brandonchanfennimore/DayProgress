import SwiftUI

// Shared by the app and the widget extension.

/// A color theme. System / Light / Dark use native iOS colors; the rest are palettes
/// taken from popular VS Code themes (editor background, sidebar/panel surface, foreground, accent).
nonisolated struct Theme: Identifiable, Hashable, Sendable {
    struct Palette: Hashable, Sendable {
        let background: UInt32
        let surface: UInt32
        let text: UInt32
        let accent: UInt32
    }

    let id: String
    let name: String
    /// nil = follow the phone's light/dark setting
    let scheme: ColorScheme?
    /// nil = native iOS colors
    let palette: Palette?

    static let system = Theme(id: "system", name: "System", scheme: nil, palette: nil)

    static let all: [Theme] = [
        system,
        Theme(id: "light", name: "Light", scheme: .light, palette: nil),
        Theme(id: "dark", name: "Dark", scheme: .dark, palette: nil),
        Theme(id: "darkModern", name: "Dark Modern", scheme: .dark,
              palette: .init(background: 0x1F1F1F, surface: 0x2B2B2B, text: 0xCCCCCC, accent: 0x4DAAFC)),
        Theme(id: "lightModern", name: "Light Modern", scheme: .light,
              palette: .init(background: 0xF8F8F8, surface: 0xFFFFFF, text: 0x3B3B3B, accent: 0x005FB8)),
        Theme(id: "monokai", name: "Monokai", scheme: .dark,
              palette: .init(background: 0x272822, surface: 0x3E3D32, text: 0xF8F8F2, accent: 0xA6E22E)),
        Theme(id: "dracula", name: "Dracula", scheme: .dark,
              palette: .init(background: 0x282A36, surface: 0x44475A, text: 0xF8F8F2, accent: 0xBD93F9)),
        Theme(id: "oneDarkPro", name: "One Dark Pro", scheme: .dark,
              palette: .init(background: 0x282C34, surface: 0x323842, text: 0xABB2BF, accent: 0x61AFEF)),
        Theme(id: "solarizedDark", name: "Solarized Dark", scheme: .dark,
              palette: .init(background: 0x002B36, surface: 0x073642, text: 0x93A1A1, accent: 0x268BD2)),
        Theme(id: "solarizedLight", name: "Solarized Light", scheme: .light,
              palette: .init(background: 0xFDF6E3, surface: 0xEEE8D5, text: 0x586E75, accent: 0x268BD2)),
        Theme(id: "nord", name: "Nord", scheme: .dark,
              palette: .init(background: 0x2E3440, surface: 0x3B4252, text: 0xECEFF4, accent: 0x88C0D0)),
        Theme(id: "githubDark", name: "GitHub Dark", scheme: .dark,
              palette: .init(background: 0x0D1117, surface: 0x161B22, text: 0xE6EDF3, accent: 0x4493F8)),
        Theme(id: "githubLight", name: "GitHub Light", scheme: .light,
              palette: .init(background: 0xFFFFFF, surface: 0xF6F8FA, text: 0x1F2328, accent: 0x0969DA)),
        Theme(id: "tokyoNight", name: "Tokyo Night", scheme: .dark,
              palette: .init(background: 0x1A1B26, surface: 0x24283B, text: 0xC0CAF5, accent: 0x7AA2F7)),
        Theme(id: "catppuccinMocha", name: "Catppuccin Mocha", scheme: .dark,
              palette: .init(background: 0x1E1E2E, surface: 0x313244, text: 0xCDD6F4, accent: 0xCBA6F7)),
        Theme(id: "nightOwl", name: "Night Owl", scheme: .dark,
              palette: .init(background: 0x011627, surface: 0x0B2942, text: 0xD6DEEB, accent: 0x82AAFF)),
        Theme(id: "gruvboxDark", name: "Gruvbox Dark", scheme: .dark,
              palette: .init(background: 0x282828, surface: 0x3C3836, text: 0xEBDBB2, accent: 0xFABD2F)),
    ]

    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? system }

    /// Page background (grouped lists, Progress tab)
    var background: Color { palette.map { Color(hex: $0.background) } ?? Color(.systemGroupedBackground) }
    /// Full-screen background (running timer)
    var screenBackground: Color { palette.map { Color(hex: $0.background) } ?? Color(.systemBackground) }
    /// Cards and list rows
    var surface: Color { palette.map { Color(hex: $0.surface) } ?? Color(.secondarySystemGroupedBackground) }
    var text: Color { palette.map { Color(hex: $0.text) } ?? .primary }
    var accent: Color { palette.map { Color(hex: $0.accent) } ?? .green }
    /// App-wide tint; native themes keep the system blue
    var tint: Color? { palette.map { Color(hex: $0.accent) } }
    /// List row background; nil keeps the native one
    var rowBackground: Color? { palette.map { Color(hex: $0.surface) } }
}

extension Color {
    nonisolated init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// Forces a theme's light/dark mode, text color, and tint on a subtree.
struct ThemedModifier: ViewModifier {
    let theme: Theme
    @Environment(\.colorScheme) private var current

    func body(content: Content) -> some View {
        content
            .environment(\.colorScheme, theme.scheme ?? current)
            .foregroundStyle(theme.text)
            .tint(theme.accent)
    }
}

extension View {
    func themed(_ theme: Theme) -> some View { modifier(ThemedModifier(theme: theme)) }

    /// Palette themes replace the List's grouped background and text color; native themes leave it alone.
    @ViewBuilder func themedList(_ theme: Theme) -> some View {
        if theme.palette != nil {
            self.scrollContentBackground(.hidden)
                .background(theme.background.ignoresSafeArea())
                .foregroundStyle(theme.text)
        } else {
            self
        }
    }
}

/// Dropdown of every theme.
struct ThemePicker: View {
    let title: String
    @Binding var selection: String

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(Theme.all) { Text($0.name).tag($0.id) }
        }
        .pickerStyle(.menu)
    }
}
