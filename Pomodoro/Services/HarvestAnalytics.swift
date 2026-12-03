import Foundation

/// Pure calculations over harvested tomatoes, shared by statistics, garden and badges.
nonisolated enum HarvestAnalytics {
    /// Consecutive days with a harvest ending today – or yesterday, so a streak
    /// doesn't look broken before today's first tomato.
    static func currentStreak(_ sessions: [FocusSession], now: Date, calendar: Calendar) -> Int {
        let days = harvestDays(sessions, calendar: calendar)
        var day = calendar.startOfDay(for: now)
        if !days.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        var streak = 0
        while days.contains(day) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    /// The longest run of consecutive harvest days ever.
    static func longestStreak(_ sessions: [FocusSession], calendar: Calendar) -> Int {
        let days = harvestDays(sessions, calendar: calendar).sorted()
        var longest = 0
        var current = 0
        var previous: Date?
        for day in days {
            if let previous, calendar.dateComponents([.day], from: previous, to: day).day == 1 {
                current += 1
            } else {
                current = 1
            }
            longest = max(longest, current)
            previous = day
        }
        return longest
    }

    static func count(_ sessions: [FocusSession], on day: Date, calendar: Calendar) -> Int {
        sessions.filter { calendar.isDate($0.endDate, inSameDayAs: day) }.count
    }

    private static func harvestDays(_ sessions: [FocusSession], calendar: Calendar) -> Set<Date> {
        Set(sessions.map { calendar.startOfDay(for: $0.endDate) })
    }
}
