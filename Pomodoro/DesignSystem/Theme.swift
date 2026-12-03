import SwiftUI

/// Tomato palette – ripe reds with fresh leaf greens.
enum Theme {
    static let tomato = Color(red: 0.90, green: 0.22, blue: 0.20)
    static let tomatoDeep = Color(red: 0.68, green: 0.10, blue: 0.12)
    static let orange = Color(red: 0.97, green: 0.56, blue: 0.20)
    static let unripe = Color(red: 0.56, green: 0.77, blue: 0.30)
    static let leaf = Color(red: 0.33, green: 0.65, blue: 0.30)
    static let leafDeep = Color(red: 0.18, green: 0.46, blue: 0.21)

    static let background = dynamic(
        light: UIColor(red: 1.00, green: 0.975, blue: 0.96, alpha: 1),
        dark: UIColor(red: 0.08, green: 0.06, blue: 0.06, alpha: 1)
    )
    static let card = dynamic(
        light: .white,
        dark: UIColor(red: 0.15, green: 0.12, blue: 0.12, alpha: 1)
    )
    static let leafSoft = dynamic(
        light: UIColor(red: 0.90, green: 0.96, blue: 0.87, alpha: 1),
        dark: UIColor(red: 0.12, green: 0.20, blue: 0.12, alpha: 1)
    )

    /// Colour of a ripening tomato: green → orange → red.
    static func ripeColor(_ ripeness: Double) -> Color {
        let r = min(max(ripeness, 0), 1)
        if r < 0.5 {
            return unripe.mix(with: orange, by: r * 2)
        }
        return orange.mix(with: tomato, by: (r - 0.5) * 2)
    }

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

// MARK: - Card style

struct CardModifier: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: .rect(cornerRadius: 26, style: .continuous))
            .shadow(color: Theme.tomatoDeep.opacity(0.08), radius: 14, y: 6)
    }
}

extension View {
    func card(padding: CGFloat = 18) -> some View {
        modifier(CardModifier(padding: padding))
    }
}
