import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// Tomato palette – ripe reds with fresh leaf greens.
/// Shared by the app and the widget extension.
/// `nonisolated`: colours are resolved and drawn by SwiftUI's async renderer, off the main thread.
nonisolated enum Theme {
    static let tomato = Color(red: 0.90, green: 0.22, blue: 0.20)
    static let tomatoDeep = Color(red: 0.68, green: 0.10, blue: 0.12)
    static let orange = Color(red: 0.97, green: 0.56, blue: 0.20)
    static let unripe = Color(red: 0.56, green: 0.77, blue: 0.30)
    static let leaf = Color(red: 0.33, green: 0.65, blue: 0.30)
    static let leafDeep = Color(red: 0.18, green: 0.46, blue: 0.21)

    static let background = dynamic(light: (1.00, 0.975, 0.96), dark: (0.08, 0.06, 0.06))
    static let card = dynamic(light: (1, 1, 1), dark: (0.15, 0.12, 0.12))
    static let leafSoft = dynamic(light: (0.90, 0.96, 0.87), dark: (0.12, 0.20, 0.12))

    /// Colour of a ripening tomato: green → orange → red.
    static func ripeColor(_ ripeness: Double) -> Color {
        let r = min(max(ripeness, 0), 1)
        if r < 0.5 {
            return unripe.mix(with: orange, by: r * 2)
        }
        return orange.mix(with: tomato, by: (r - 0.5) * 2)
    }

    typealias RGB = (Double, Double, Double)

    private static func dynamic(light: RGB, dark: RGB) -> Color {
        #if canImport(UIKit)
        Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
        #else
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let c = isDark ? dark : light
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: 1)
        })
        #endif
    }
}
