import Foundation

/// How grown the garden is – driven by the streak of days with a harvest.
nonisolated enum GardenStage: Int, CaseIterable, Comparable, Sendable {
    case sprouting
    case growing
    case blooming
    case fruiting

    static func forStreak(_ days: Int) -> GardenStage {
        switch days {
        case ..<1: .sprouting
        case 1...2: .growing
        case 3...6: .blooming
        default: .fruiting
        }
    }

    /// Streak (in days) needed to reach this stage.
    var requiredStreak: Int {
        switch self {
        case .sprouting: 0
        case .growing: 1
        case .blooming: 3
        case .fruiting: 7
        }
    }

    var next: GardenStage? { GardenStage(rawValue: rawValue + 1) }

    var title: String {
        switch self {
        case .sprouting: "Klíčení"
        case .growing: "Růst"
        case .blooming: "Kvetení"
        case .fruiting: "Úroda"
        }
    }

    var symbol: String {
        switch self {
        case .sprouting: "leaf"
        case .growing: "leaf.fill"
        case .blooming: "camera.macro"
        case .fruiting: "basket.fill"
        }
    }

    static func < (lhs: GardenStage, rhs: GardenStage) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// One plant in the garden – one harvested tomato.
nonisolated struct GardenPlant: Identifiable, Hashable, Sendable {
    let id: UUID
    let plantedAt: Date
    /// Stable 0…1 value derived from the id, used for natural-looking variation.
    let seed: Double

    init(session: FocusSession) {
        id = session.id
        plantedAt = session.endDate
        let bytes = session.id.uuid
        seed = Double(Int(bytes.0) &* 31 &+ Int(bytes.5) &* 7 &+ Int(bytes.11)) .truncatingRemainder(dividingBy: 256) / 255
    }
}
