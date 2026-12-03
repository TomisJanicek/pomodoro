import Foundation
import Observation

/// Knows which badges are earned and which of them the user has already celebrated.
@Observable
final class AchievementCenter {
    @ObservationIgnored private let log: SessionLog
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let store: PersistenceStore
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private var seen: Set<BadgeKind>

    init(
        log: SessionLog,
        settings: SettingsStore,
        store: PersistenceStore,
        calendar: Calendar = .current,
        clock: @escaping () -> Date = { .now }
    ) {
        self.log = log
        self.settings = settings
        self.store = store
        self.calendar = calendar
        self.clock = clock
        if let stored = store.load(Set<BadgeKind>.self, forKey: .seenBadges) {
            seen = stored
        } else {
            // First launch with badges: don't throw a party for history earned before they existed.
            seen = []
            seen = Set(statuses.filter(\.isUnlocked).map(\.kind))
            store.save(seen, forKey: .seenBadges)
        }
    }

    var statuses: [BadgeStatus] {
        BadgeEngine.evaluate(
            sessions: log.sessions,
            dailyGoal: settings.current.dailyGoal,
            now: clock(),
            calendar: calendar
        )
    }

    var unlockedCount: Int { statuses.filter(\.isUnlocked).count }

    /// Badges unlocked since the last call – each one is returned exactly once.
    func claimNewlyUnlocked() -> [BadgeKind] {
        let fresh = statuses.filter { $0.isUnlocked && !seen.contains($0.kind) }.map(\.kind)
        guard !fresh.isEmpty else { return [] }
        seen.formUnion(fresh)
        store.save(seen, forKey: .seenBadges)
        return fresh
    }
}
