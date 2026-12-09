import SwiftUI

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

/// The accent made readable on the light background: in light mode it's darkened until it reaches
/// `minContrast` against white (3:1 = large text and graphics, 4.5:1 = body text).
/// Dark mode keeps the accent as-is; light colors already stand out on black.
func readableAccent(_ color: Color, for scheme: ColorScheme, minContrast: CGFloat = 3) -> Color {
    guard scheme == .light else { return color }
    var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        .getHue(&h, saturation: &s, brightness: &b, alpha: &a)
    while b > 0.05, 1.05 / (relativeLuminance(UIColor(hue: h, saturation: s, brightness: b, alpha: 1)) + 0.05) < minContrast {
        b -= 0.02
    }
    return Color(hue: Double(h), saturation: Double(s), brightness: Double(b))
}

/// Black or white, whichever reads better on a fill of this color (labels on accent-filled buttons).
func labelColor(onFill color: Color) -> Color {
    let l = relativeLuminance(UIColor(color))
    let onWhite = 1.05 / (l + 0.05), onBlack = (l + 0.05) / 0.05
    return onBlack > onWhite ? .black : .white
}

private func relativeLuminance(_ color: UIColor) -> CGFloat {
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    color.getRed(&r, green: &g, blue: &b, alpha: &a)
    func linear(_ c: CGFloat) -> CGFloat { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
    return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
}
