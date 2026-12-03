import Foundation

/// Achievements earned by harvesting tomatoes.
nonisolated enum BadgeKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case firstHarvest
    case fullBasket
    case weekStreak
    case gardener
    case oxheart
    case hundred

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstHarvest: "První sklizeň"
        case .fullBasket: "Plný košík"
        case .weekStreak: "Týden v řadě"
        case .gardener: "Pilný zahradník"
        case .oxheart: "Volské srdce"
        case .hundred: "Stovka"
        }
    }

    var detail: String {
        switch self {
        case .firstHarvest: "Sklidit první rajče."
        case .fullBasket: "Splnit denní cíl rajčat."
        case .weekStreak: "Sklízet 7 dní po sobě."
        case .gardener: "Vypěstovat 25 rajčat na jednom záhonu."
        case .oxheart: "Dokončit celý cyklus odrůdy Volské srdce."
        case .hundred: "Sklidit 100 rajčat."
        }
    }

    var symbol: String {
        switch self {
        case .firstHarvest: "sparkles"
        case .fullBasket: "basket.fill"
        case .weekStreak: "flame.fill"
        case .gardener: "camera.macro"
        case .oxheart: "heart.fill"
        case .hundred: "trophy.fill"
        }
    }
}

/// Current state of one badge.
nonisolated struct BadgeStatus: Identifiable, Hashable, Sendable {
    let kind: BadgeKind
    /// When the badge was earned (date of the deciding tomato), `nil` while locked.
    let unlockedAt: Date?
    /// 0…1 towards unlocking.
    let progress: Double
    let progressText: String

    var id: BadgeKind { kind }
    var isUnlocked: Bool { unlockedAt != nil }
}
