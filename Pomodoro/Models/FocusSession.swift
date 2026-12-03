import Foundation

/// A completed focus phase – one "harvested tomato".
nonisolated struct FocusSession: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var startDate: Date
    var endDate: Date
    /// Pure focus time (pauses excluded).
    var focusDuration: TimeInterval
    var presetName: String
    /// Preset the tomato was grown with (used e.g. for the "Volské srdce" badge).
    var presetID: UUID? = nil
    /// Which focus round of the cycle this was (1-based).
    var roundInCycle: Int? = nil
    /// Garden bed (topic) the tomato belongs to.
    var topicID: UUID? = nil

    var minutes: Int { Int((focusDuration / 60).rounded()) }
}

/// Number of tomatoes harvested on one day (for charts).
nonisolated struct DailyHarvest: Identifiable, Hashable, Sendable {
    let date: Date
    let count: Int
    var id: Date { date }
}
