import Foundation

/// Decides which badges are earned. Pure – the whole history in, statuses out.
nonisolated enum BadgeEngine {
    static let streakGoal = 7
    static let hundredGoal = 100
    static let gardenerGoal = 25

    static func evaluate(
        sessions: [FocusSession],
        dailyGoal: Int,
        now: Date,
        calendar: Calendar
    ) -> [BadgeStatus] {
        let goal = max(1, dailyGoal)
        let oxheart = TimerPreset.oxheart
        var unlocked: [BadgeKind: Date] = [:]

        var total = 0
        var perDay: [Date: Int] = [:]
        var perTopic: [UUID: Int] = [:]
        var streak = 0
        var lastDay: Date?
        var bestOxheartRound = 0

        func unlock(_ kind: BadgeKind, at date: Date) {
            if unlocked[kind] == nil { unlocked[kind] = date }
        }

        // Replay the history in order, so each badge remembers the tomato that earned it.
        for session in sessions.sorted(by: { $0.endDate < $1.endDate }) {
            let date = session.endDate
            let day = calendar.startOfDay(for: date)

            total += 1
            unlock(.firstHarvest, at: date)
            if total >= hundredGoal { unlock(.hundred, at: date) }

            perDay[day, default: 0] += 1
            if perDay[day, default: 0] >= goal { unlock(.fullBasket, at: date) }

            if day != lastDay {
                if let lastDay, calendar.dateComponents([.day], from: lastDay, to: day).day == 1 {
                    streak += 1
                } else {
                    streak = 1
                }
                lastDay = day
            }
            if streak >= streakGoal { unlock(.weekStreak, at: date) }

            if let topicID = session.topicID {
                perTopic[topicID, default: 0] += 1
                if perTopic[topicID, default: 0] >= gardenerGoal { unlock(.gardener, at: date) }
            }

            if session.presetID == oxheart.id, let round = session.roundInCycle {
                bestOxheartRound = max(bestOxheartRound, round)
                if round >= oxheart.roundsUntilLongBreak { unlock(.oxheart, at: date) }
            }
        }

        let currentStreak = HarvestAnalytics.currentStreak(sessions, now: now, calendar: calendar)
        let today = perDay[calendar.startOfDay(for: now)] ?? 0
        let bestTopic = perTopic.values.max() ?? 0
        let oxheartRounds = oxheart.roundsUntilLongBreak

        return BadgeKind.allCases.map { kind in
            let (value, target): (Int, Int) = switch kind {
            case .firstHarvest: (total, 1)
            case .fullBasket: (today, goal)
            case .weekStreak: (currentStreak, streakGoal)
            case .gardener: (bestTopic, gardenerGoal)
            case .oxheart: (bestOxheartRound, oxheartRounds)
            case .hundred: (total, hundredGoal)
            }
            let clamped = min(value, target)
            let text = switch kind {
            case .weekStreak: "\(clamped) / \(target) dní"
            case .oxheart: "\(clamped) / \(target) kol"
            default: "\(clamped) / \(target)"
            }
            return BadgeStatus(
                kind: kind,
                unlockedAt: unlocked[kind],
                progress: unlocked[kind] != nil ? 1 : Double(clamped) / Double(target),
                progressText: unlocked[kind] != nil ? "Získáno" : text
            )
        }
    }
}
