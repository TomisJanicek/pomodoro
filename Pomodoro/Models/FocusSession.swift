import Foundation

/// A completed focus phase – one "harvested tomato".
nonisolated struct FocusSession: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var startDate: Date
    var endDate: Date
    /// Pure focus time (pauses excluded).
    var focusDuration: TimeInterval
    var presetName: String

    var minutes: Int { Int((focusDuration / 60).rounded()) }
}

/// Number of tomatoes harvested on one day (for charts).
nonisolated struct DailyHarvest: Identifiable, Hashable, Sendable {
    let date: Date
    let count: Int
    var id: Date { date }
}
