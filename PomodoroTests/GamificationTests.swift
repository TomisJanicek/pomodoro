import Foundation
import Testing
@testable import Pomodoro

/// Fixed calendar and "now" so day boundaries don't depend on the machine.
private enum Fixed {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }()

    /// Noon, so ± a few hours never crosses midnight.
    static let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 12))!

    static func day(_ offset: Int, hour: Int = 0) -> Date {
        calendar.date(byAdding: .day, value: offset, to: now)!.addingTimeInterval(TimeInterval(hour * 3_600))
    }

    static func session(
        daysAgo: Int = 0,
        hour: Int = 0,
        topic: UUID? = nil,
        preset: TimerPreset = .classic,
        round: Int? = 1
    ) -> FocusSession {
        let end = day(-daysAgo, hour: hour)
        return FocusSession(
            startDate: end.addingTimeInterval(-TimeInterval(preset.focusMinutes * 60)),
            endDate: end,
            focusDuration: TimeInterval(preset.focusMinutes * 60),
            presetName: preset.name,
            presetID: preset.id,
            roundInCycle: round,
            topicID: topic
        )
    }

    static func badges(_ sessions: [FocusSession], dailyGoal: Int = 8) -> [BadgeKind: BadgeStatus] {
        let statuses = BadgeEngine.evaluate(sessions: sessions, dailyGoal: dailyGoal, now: now, calendar: calendar)
        return Dictionary(uniqueKeysWithValues: statuses.map { ($0.kind, $0) })
    }
}

// MARK: - Garden

@Suite("Zahrada")
struct GardenTests {
    @Test("Fáze zahrady roste se sérií dní", arguments: [
        (0, GardenStage.sprouting), (1, .growing), (2, .growing),
        (3, .blooming), (6, .blooming), (7, .fruiting), (40, .fruiting)
    ])
    func stageThresholds(streak: Int, expected: GardenStage) {
        #expect(GardenStage.forStreak(streak) == expected)
        #expect(expected.requiredStreak <= max(streak, 0))
    }

    @Test("Série počítá i se včerejškem, mezera ji přeruší")
    func currentStreak() {
        let sessions = [1, 2, 3, 5].map { Fixed.session(daysAgo: $0) }
        #expect(HarvestAnalytics.currentStreak(sessions, now: Fixed.now, calendar: Fixed.calendar) == 3)
        #expect(HarvestAnalytics.currentStreak([Fixed.session(daysAgo: 2)], now: Fixed.now, calendar: Fixed.calendar) == 0)
        #expect(HarvestAnalytics.longestStreak(sessions, calendar: Fixed.calendar) == 3)
    }

    @Test("Více rajčat za den se do série počítá jednou")
    func streakCountsDaysNotTomatoes() {
        let sessions = (0..<5).map { Fixed.session(daysAgo: 0, hour: -$0) }
        #expect(HarvestAnalytics.currentStreak(sessions, now: Fixed.now, calendar: Fixed.calendar) == 1)
    }

    @Test("Filtr záhonu ukazuje jen jeho rostliny a jeho sérii")
    func gardenFiltersByTopic() throws {
        let store = InMemoryStore()
        let topics = TopicLibrary(store: store)
        let thesis = try #require(topics.save(TopicDraft(id: UUID(), name: "Státnice", symbol: "book.fill", isNew: true)))
        let log = SessionLog(store: store)
        for daysAgo in 0..<3 { log.add(Fixed.session(daysAgo: daysAgo, topic: thesis.id)) }
        log.add(Fixed.session(daysAgo: 0))
        let settings = SettingsStore(store: store)
        let viewModel = GardenViewModel(
            log: log, topics: topics,
            achievements: AchievementCenter(log: log, settings: settings, store: store, calendar: Fixed.calendar, clock: { Fixed.now }),
            calendar: Fixed.calendar, clock: { Fixed.now }
        )

        #expect(viewModel.plantCount == 4)
        viewModel.filterTopicID = thesis.id
        #expect(viewModel.plantCount == 3)
        #expect(viewModel.streak == 3)
        #expect(viewModel.stage == .blooming)
        #expect(viewModel.plantCount(for: thesis) == 3)
    }
}

// MARK: - Badges

@Suite("Odznaky")
struct BadgeEngineTests {
    @Test("Bez úrody je vše zamčené")
    func emptyHistory() {
        let badges = Fixed.badges([])
        #expect(badges.count == BadgeKind.allCases.count)
        #expect(badges.values.allSatisfy { !$0.isUnlocked && $0.progress == 0 })
    }

    @Test("První sklizeň si pamatuje datum prvního rajčete")
    func firstHarvest() {
        let first = Fixed.session(daysAgo: 3)
        let badges = Fixed.badges([Fixed.session(daysAgo: 1), first])
        #expect(badges[.firstHarvest]?.unlockedAt == first.endDate)
    }

    @Test("Týden v řadě chce 7 navazujících dní")
    func weekStreak() {
        let six = (0..<6).map { Fixed.session(daysAgo: $0) }
        #expect(Fixed.badges(six)[.weekStreak]?.isUnlocked == false)
        #expect(Fixed.badges(six)[.weekStreak]?.progressText == "6 / 7 dní")

        let broken = six + [Fixed.session(daysAgo: 7)]
        #expect(Fixed.badges(broken)[.weekStreak]?.isUnlocked == false)

        let week = six + [Fixed.session(daysAgo: 6)]
        #expect(Fixed.badges(week)[.weekStreak]?.unlockedAt == Fixed.day(0))
    }

    @Test("Týden v řadě zůstane, i když se série později přeruší")
    func weekStreakIsPermanent() {
        let oldWeek = (20..<27).map { Fixed.session(daysAgo: $0) }
        #expect(Fixed.badges(oldWeek)[.weekStreak]?.isUnlocked == true)
    }

    @Test("Stovka se odemkne stým rajčetem")
    func hundred() {
        let ninetyNine = (0..<99).map { Fixed.session(daysAgo: $0 / 10, hour: -($0 % 10)) }
        #expect(Fixed.badges(ninetyNine)[.hundred]?.isUnlocked == false)
        #expect(Fixed.badges(ninetyNine)[.hundred]?.progress == 0.99)
        #expect(Fixed.badges(ninetyNine + [Fixed.session()])[.hundred]?.isUnlocked == true)
    }

    @Test("Plný košík = denní cíl splněný v jednom dni")
    func fullBasket() {
        let spread = (0..<3).map { Fixed.session(daysAgo: $0) }
        #expect(Fixed.badges(spread, dailyGoal: 3)[.fullBasket]?.isUnlocked == false)
        let oneDay = (0..<3).map { Fixed.session(hour: -$0) }
        #expect(Fixed.badges(oneDay, dailyGoal: 3)[.fullBasket]?.isUnlocked == true)
    }

    @Test("Pilný zahradník chce 25 rajčat na jednom záhonu")
    func gardener() {
        let thesis = UUID()
        let app = UUID()
        let split = (0..<30).map { Fixed.session(hour: -$0 % 12, topic: $0.isMultiple(of: 2) ? thesis : app) }
        #expect(Fixed.badges(split)[.gardener]?.isUnlocked == false)
        #expect(Fixed.badges(split)[.gardener]?.progressText == "15 / 25")

        let focused = (0..<25).map { _ in Fixed.session(topic: thesis) }
        #expect(Fixed.badges(focused)[.gardener]?.isUnlocked == true)
    }

    @Test("Volské srdce chce dokončit všechna kola odrůdy")
    func oxheart() {
        let firstRound = Fixed.session(hour: -3, preset: .oxheart, round: 1)
        #expect(Fixed.badges([firstRound])[.oxheart]?.progress == 0.5)

        let lastRound = Fixed.session(preset: .oxheart, round: TimerPreset.oxheart.roundsUntilLongBreak)
        #expect(Fixed.badges([firstRound, lastRound])[.oxheart]?.unlockedAt == lastRound.endDate)

        let otherVariety = Fixed.session(preset: .classic, round: 4)
        #expect(Fixed.badges([otherVariety])[.oxheart]?.isUnlocked == false)
    }

    @Test("Starší záznamy bez odrůdy a kola nic nerozbijí")
    func legacySessions() throws {
        let json = #"[{"id":"\#(UUID())","startDate":0,"endDate":1500,"focusDuration":1500,"presetName":"Klasické"}]"#
        let sessions = try JSONDecoder().decode([FocusSession].self, from: Data(json.utf8))
        #expect(sessions.first?.topicID == nil)
        #expect(sessions.first?.roundInCycle == nil)
        #expect(Fixed.badges(sessions)[.firstHarvest]?.isUnlocked == true)
        #expect(Fixed.badges(sessions)[.oxheart]?.isUnlocked == false)
    }
}

// MARK: - Achievements & beds

@Suite("Oslavy a záhony")
struct AchievementTests {
    @Test("Každý nový odznak se oslaví právě jednou")
    func claimOnce() {
        let store = InMemoryStore()
        let log = SessionLog(store: store)
        let center = AchievementCenter(log: log, settings: SettingsStore(store: store), store: store,
                                       calendar: Fixed.calendar, clock: { Fixed.now })
        #expect(center.claimNewlyUnlocked().isEmpty)

        log.add(Fixed.session())
        #expect(center.claimNewlyUnlocked() == [.firstHarvest])
        #expect(center.claimNewlyUnlocked().isEmpty)

        // A relaunch remembers what was celebrated.
        let relaunched = AchievementCenter(log: SessionLog(store: store), settings: SettingsStore(store: store),
                                           store: store, calendar: Fixed.calendar, clock: { Fixed.now })
        #expect(relaunched.claimNewlyUnlocked().isEmpty)
    }

    @Test("Úroda sklizená před zavedením odznaků se neoslavuje")
    func existingHistoryIsNotCelebrated() {
        let store = InMemoryStore()
        store.save((0..<7).map { Fixed.session(daysAgo: $0) }, forKey: .sessions)
        let center = AchievementCenter(log: SessionLog(store: store), settings: SettingsStore(store: store),
                                       store: store, calendar: Fixed.calendar, clock: { Fixed.now })
        #expect(center.unlockedCount == 2)
        #expect(center.claimNewlyUnlocked().isEmpty)
    }

    @Test("Záhony se ukládají, výběr přežije restart a smazání ho zruší")
    func topicLibrary() throws {
        let store = InMemoryStore()
        let library = TopicLibrary(store: store)
        #expect(library.save(TopicDraft(id: UUID(), name: "   ", symbol: "book.fill", isNew: true)) == nil)

        let topic = try #require(library.save(TopicDraft(id: UUID(), name: "  Státnice ", symbol: "book.fill", isNew: true)))
        #expect(topic.name == "Státnice")
        library.select(topic.id)
        #expect(TopicLibrary(store: store).selected == topic)

        var draft = TopicDraft(topic: topic)
        draft.name = "Státnice z práva"
        library.save(draft)
        #expect(library.topics.map(\.name) == ["Státnice z práva"])

        library.delete(topic.id)
        #expect(library.selectedID == nil)
        #expect(TopicLibrary(store: store).topics.isEmpty)
    }
}

@Suite("Časovač a zahrada")
struct TimerGardenTests {
    @Test("Sklizené rajče si nese záhon, odrůdu i kolo")
    func harvestRecordsContext() throws {
        let fixture = TimerFixture()
        let topic = try #require(fixture.topics.save(TopicDraft(id: UUID(), name: "Aplikace", symbol: "laptopcomputer", isNew: true)))
        fixture.viewModel.selectTopic(topic.id)

        fixture.completeCurrentPhase()   // focus
        fixture.completeCurrentPhase()   // short break
        fixture.completeCurrentPhase()   // focus

        let sessions = fixture.sessions.sessions
        #expect(sessions.map(\.roundInCycle) == [1, 2])
        #expect(sessions.allSatisfy { $0.topicID == topic.id && $0.presetID == TimerPreset.classic.id })
    }

    @Test("Nový záhon z časovače se rovnou vybere")
    func newTopicFromTimerGetsSelected() throws {
        let fixture = TimerFixture()
        fixture.viewModel.newTopic()
        var draft = try #require(fixture.viewModel.topicDraft)
        draft.name = "Státnice"
        fixture.viewModel.saveTopic(draft)

        #expect(fixture.viewModel.topicDraft == nil)
        #expect(fixture.viewModel.selectedTopic?.name == "Státnice")
    }

    @Test("Celé Volské srdce = oslava první sklizně a pak Volského srdce")
    func oxheartCelebrations() {
        let fixture = TimerFixture(preset: .oxheart)

        fixture.completeCurrentPhase()   // focus 1
        #expect(fixture.viewModel.celebratedBadge == .firstHarvest)

        fixture.completeCurrentPhase()   // short break
        fixture.completeCurrentPhase()   // focus 2 – the whole cycle
        #expect(fixture.viewModel.celebratedBadge == .firstHarvest)

        fixture.viewModel.dismissCelebration()
        #expect(fixture.viewModel.celebratedBadge == .oxheart)
        fixture.viewModel.dismissCelebration()
        #expect(fixture.viewModel.celebratedBadge == nil)
    }
}

@Suite("Počet rajčat na časovači")
struct TimerTopicCountTests {
    @Test("Počet rajčat se mění podle vybraného záhonu")
    func countFollowsSelectedTopic() throws {
        let fixture = TimerFixture()
        let thesis = try #require(fixture.topics.save(TopicDraft(id: UUID(), name: "Státnice", symbol: "book.fill", isNew: true)))
        let app = try #require(fixture.topics.save(TopicDraft(id: UUID(), name: "Aplikace", symbol: "laptopcomputer", isNew: true)))
        fixture.sessions.add(Fixed.session(topic: thesis.id))
        fixture.sessions.add(Fixed.session(topic: thesis.id))
        fixture.sessions.add(Fixed.session(topic: app.id))
        fixture.sessions.add(Fixed.session())

        #expect(fixture.viewModel.gardenTomatoCount == 4)
        fixture.viewModel.selectTopic(thesis.id)
        #expect(fixture.viewModel.gardenTomatoCount == 2)
        fixture.viewModel.selectTopic(app.id)
        #expect(fixture.viewModel.gardenTomatoCount == 1)
    }
}

@Suite("Přesazování rajčat")
struct TransplantTests {
    private func makeGarden(_ store: InMemoryStore, log: SessionLog, topics: TopicLibrary) -> GardenViewModel {
        GardenViewModel(
            log: log, topics: topics,
            achievements: AchievementCenter(log: log, settings: SettingsStore(store: store), store: store,
                                            calendar: Fixed.calendar, clock: { Fixed.now }),
            calendar: Fixed.calendar, clock: { Fixed.now }
        )
    }

    @Test("Rajčata bez záhonu i ze smazaného záhonu se přesadí, ostatní zůstanou")
    func transplantUnassigned() throws {
        let store = InMemoryStore()
        let topics = TopicLibrary(store: store)
        let thesis = try #require(topics.save(TopicDraft(id: UUID(), name: "Státnice", symbol: "book.fill", isNew: true)))
        let app = try #require(topics.save(TopicDraft(id: UUID(), name: "Aplikace", symbol: "laptopcomputer", isNew: true)))
        let log = SessionLog(store: store)
        log.add(Fixed.session())                          // no bed
        log.add(Fixed.session(daysAgo: 1))                // no bed
        log.add(Fixed.session(topic: UUID()))             // deleted bed
        log.add(Fixed.session(topic: app.id))             // stays
        let garden = makeGarden(store, log: log, topics: topics)

        #expect(garden.unassignedCount == 3)
        garden.requestTransplant(to: thesis)
        garden.confirmTransplant()

        #expect(garden.unassignedCount == 0)
        #expect(garden.transplantTarget == nil)
        #expect(garden.filterTopicID == thesis.id)
        #expect(garden.plantCount(for: thesis) == 3)
        #expect(garden.plantCount(for: app) == 1)
        // Persisted.
        #expect(SessionLog(store: store).sessions.filter { $0.topicID == thesis.id }.count == 3)
    }

    @Test("Jedno rajče jde přesunout do jiného záhonu i zpět bez záhonu")
    func moveSingleTomato() throws {
        let store = InMemoryStore()
        let topics = TopicLibrary(store: store)
        let thesis = try #require(topics.save(TopicDraft(id: UUID(), name: "Státnice", symbol: "book.fill", isNew: true)))
        let log = SessionLog(store: store)
        let session = Fixed.session()
        log.add(session)
        let stats = StatsViewModel(log: log, topics: topics, settings: SettingsStore(store: store))

        stats.move(session, to: thesis.id)
        #expect(stats.topicName(for: log.sessions[0]) == "Státnice")
        stats.move(log.sessions[0], to: nil)
        #expect(log.sessions[0].topicID == nil)
    }
}
