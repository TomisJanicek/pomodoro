import Foundation
import Observation

/// Statistics of the harvest – today, streak, week overview.
@Observable
final class StatsViewModel {
    @ObservationIgnored private let log: SessionLog
    @ObservationIgnored private let topicLibrary: TopicLibrary
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let calendar: Calendar

    init(log: SessionLog, topics: TopicLibrary, settings: SettingsStore, calendar: Calendar = .current) {
        self.log = log
        self.topicLibrary = topics
        self.settings = settings
        self.calendar = calendar
    }

    private var sessions: [FocusSession] { log.sessions }
    private var today: [FocusSession] { sessions.filter { calendar.isDateInToday($0.endDate) } }

    var hasHistory: Bool { !sessions.isEmpty }
    var todayCount: Int { today.count }
    var todayMinutes: Int { today.reduce(0) { $0 + $1.minutes } }
    var totalCount: Int { sessions.count }
    var totalMinutes: Int { sessions.reduce(0) { $0 + $1.minutes } }
    var dailyGoal: Int { settings.current.dailyGoal }

    var goalProgress: Double {
        min(1, Double(todayCount) / Double(max(1, dailyGoal)))
    }

    var headline: String {
        switch todayCount {
        case 0:
            "Záhonek čeká na první rajče"
        case ..<dailyGoal:
            "Ještě \(CzechPlural.tomatoes(dailyGoal - todayCount)) do cíle"
        default:
            "Denní cíl splněn – skvělá úroda! 🎉"
        }
    }

    /// Consecutive days (ending today or yesterday) with at least one harvested tomato.
    var streakDays: Int {
        HarvestAnalytics.currentStreak(sessions, now: .now, calendar: calendar)
    }

    var weeklyHarvest: [DailyHarvest] {
        let start = calendar.startOfDay(for: .now)
        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: start) else { return nil }
            let count = sessions.filter { calendar.isDate($0.endDate, inSameDayAs: day) }.count
            return DailyHarvest(date: day, count: count)
        }
    }

    var topics: [GardenTopic] { topicLibrary.topics }

    /// Moves one tomato to another bed (`nil` = no bed).
    func move(_ session: FocusSession, to topicID: UUID?) {
        log.assign([session.id], to: topicID)
    }

    /// Bed of a tomato, if it still exists.
    func topicID(of session: FocusSession) -> UUID? {
        session.topicID.flatMap(topicLibrary.topic(withID:))?.id
    }

    /// Name of the garden bed a tomato was grown for.
    func topicName(for session: FocusSession) -> String? {
        session.topicID.flatMap(topicLibrary.topic(withID:))?.name
    }

    var recentSessions: [FocusSession] {
        Array(sessions.sorted { $0.endDate > $1.endDate }.prefix(8))
    }
}
