import SwiftUI
import CoreText

// Paper Mono (SIL OFL, see Fonts/PaperMono-OFL.txt). Shared by the app and the widget extension.

nonisolated enum PaperMono {
    /// Registers the bundled .otf files for this process. Call once at launch (app and widget).
    static func register() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "otf", subdirectory: nil) ?? []
        CTFontManagerRegisterFontURLs(urls as CFArray, .process, true, nil)
    }

    /// UIKit version, for system bars that SwiftUI fonts don't reach.
    /// Pass a text style to scale with Dynamic Type.
    /// `maxSize` caps growth where text can't wrap (navigation titles).
    static func uiFont(_ weight: Font.Weight, size: CGFloat, relativeTo style: UIFont.TextStyle? = nil,
                       maxSize: CGFloat = .greatestFiniteMagnitude) -> UIFont {
        let font = UIFont(name: name(for: weight), size: size) ?? .systemFont(ofSize: size)
        return style.map { UIFontMetrics(forTextStyle: $0).scaledFont(for: font, maximumPointSize: maxSize) } ?? font
    }

    static func name(for weight: Font.Weight) -> String {
        switch weight {
        case .bold, .heavy, .black: return "PaperMono-Bold"
        case .semibold:             return "PaperMono-SemiBold"
        case .medium:               return "PaperMono-Medium"
        default:                    return "PaperMono-Regular"
        }
    }

    /// Apple's default point sizes per text style; Dynamic Type scales from these.
    static func size(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle:  return 34
        case .title:       return 28
        case .title2:      return 22
        case .title3:      return 20
        case .callout:     return 16
        case .subheadline: return 15
        case .footnote:    return 13
        case .caption:     return 12
        case .caption2:    return 11
        default:           return 17 // body, headline
        }
    }
}

extension Font {
    /// Paper Mono at a text style's size, scaling with Dynamic Type. Headline defaults to semibold like the system.
    static func paperMono(_ style: TextStyle, weight: Weight? = nil) -> Font {
        let w = weight ?? (style == .headline ? .semibold : .regular)
        return .custom(PaperMono.name(for: w), size: PaperMono.size(for: style), relativeTo: style)
    }

    /// Paper Mono at a fixed size (big timer digits).
    static func paperMono(size: CGFloat, weight: Weight = .regular) -> Font {
        .custom(PaperMono.name(for: weight), fixedSize: size)
    }
}
