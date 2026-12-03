import Foundation
import Testing
@testable import Pomodoro

@Suite("Sklizeň a formátování")
struct StatsAndFormattingTests {

    private func makeStats(daysAgo: [Int], goal: Int = 3) -> StatsViewModel {
        let store = InMemoryStore()
        let calendar = Calendar.current
        let sessions = daysAgo.map { offset in
            let end = calendar.date(byAdding: .day, value: -offset, to: .now)!
            return FocusSession(startDate: end.addingTimeInterval(-1500), endDate: end, focusDuration: 1500, presetName: "Klasické")
        }
        store.save(sessions, forKey: .sessions)
        let settings = SettingsStore(store: store)
        settings.current.dailyGoal = goal
        return StatsViewModel(log: SessionLog(store: store), topics: TopicLibrary(store: store), settings: settings)
    }

    @Test("Dnešní sklizeň a minuty")
    func todayTotals() {
        let stats = makeStats(daysAgo: [0, 0, 1])

        #expect(stats.todayCount == 2)
        #expect(stats.todayMinutes == 50)
        #expect(stats.totalCount == 3)
        #expect(stats.goalProgress == 2.0 / 3.0)
        #expect(stats.headline == "Ještě 1 rajče do cíle")
    }

    @Test("Splněný cíl")
    func goalReached() {
        let stats = makeStats(daysAgo: [0, 0, 0], goal: 3)
        #expect(stats.goalProgress == 1)
        #expect(stats.headline.hasPrefix("Denní cíl splněn"))
    }

    @Test("Série počítá dny v řadě a toleruje, že dnes ještě nic není")
    func streak() {
        #expect(makeStats(daysAgo: [0, 1, 2, 4]).streakDays == 3)
        #expect(makeStats(daysAgo: [1, 2]).streakDays == 2)
        #expect(makeStats(daysAgo: [3]).streakDays == 0)
    }

    @Test("Týdenní graf má 7 dní a končí dneškem")
    func weeklyHarvest() {
        let week = makeStats(daysAgo: [0, 0, 6, 7]).weeklyHarvest

        #expect(week.count == 7)
        #expect(Calendar.current.isDateInToday(week.last!.date))
        #expect(week.last?.count == 2)
        #expect(week.first?.count == 1)
    }

    @Test("České tvary množného čísla", arguments: [
        (1, "1 rajče"), (2, "2 rajčata"), (4, "4 rajčata"), (5, "5 rajčat"), (0, "0 rajčat")
    ])
    func tomatoPlural(count: Int, expected: String) {
        #expect(CzechPlural.tomatoes(count) == expected)
    }

    @Test("Formát délky")
    func durationText() {
        #expect(DurationText.minutes(25) == "25 min")
        #expect(DurationText.minutes(60) == "1 h")
        #expect(DurationText.minutes(130) == "2 h 10 min")
    }
}
