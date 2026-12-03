import Foundation
import Testing
@testable import Pomodoro

@Suite("Časovač")
struct TimerViewModelTests {

    // MARK: - Basics

    @Test("Na začátku čeká soustředění s plnou délkou odrůdy")
    func initialState() {
        let fixture = TimerFixture()
        let viewModel = fixture.viewModel

        #expect(viewModel.phase == .focus)
        #expect(viewModel.isIdle)
        #expect(viewModel.remaining == 25 * 60)
        #expect(viewModel.timeText == "25:00")
        #expect(viewModel.progress == 0)
        #expect(viewModel.completedRounds == 0)
        #expect(!viewModel.canReset)
    }

    @Test("Start rozběhne odpočet a naplánuje oznámení na konec fáze")
    func startSchedulesNotification() {
        let fixture = TimerFixture()
        let start = fixture.clock.now

        fixture.viewModel.start()

        #expect(fixture.viewModel.isRunning)
        #expect(fixture.notifications.scheduled == [
            .init(finished: .focus, next: .shortBreak, date: start.addingTimeInterval(1500))
        ])
    }

    @Test("Zbývající čas a postup sledují hodiny")
    func progressFollowsClock() {
        let fixture = TimerFixture()
        fixture.viewModel.start()

        fixture.clock.advance(by: 750)
        fixture.viewModel.reconcile()

        #expect(fixture.viewModel.remaining == 750)
        #expect(fixture.viewModel.progress == 0.5)
        #expect(fixture.viewModel.timeText == "12:30")
    }

    @Test("Pauza zmrazí čas, pokračování dopočítá nový konec")
    func pauseAndResume() {
        let fixture = TimerFixture()
        let viewModel = fixture.viewModel
        viewModel.start()
        fixture.clock.advance(by: 300)

        viewModel.pause()
        fixture.clock.advance(by: 1_000)

        #expect(viewModel.runState == .paused(remaining: 1_200))
        #expect(viewModel.remaining == 1_200)
        #expect(fixture.notifications.cancelCount >= 1)

        viewModel.toggle()

        #expect(viewModel.runState == .running(endDate: fixture.clock.now.addingTimeInterval(1_200)))
        #expect(fixture.notifications.scheduled.last?.date == fixture.clock.now.addingTimeInterval(1_200))
    }

    // MARK: - Finishing phases

    @Test("Dokončené soustředění sklidí rajče a přejde na krátkou pauzu")
    func completingFocusHarvestsTomato() throws {
        let fixture = TimerFixture()
        let start = fixture.clock.now

        fixture.completeCurrentPhase()

        let session = try #require(fixture.sessions.sessions.first)
        #expect(fixture.sessions.sessions.count == 1)
        #expect(session.focusDuration == 1500)
        #expect(session.presetName == "Klasické")
        #expect(session.startDate == start)
        #expect(session.endDate == start.addingTimeInterval(1500))

        let viewModel = fixture.viewModel
        #expect(viewModel.completedRounds == 1)
        #expect(viewModel.phase == .shortBreak)
        #expect(viewModel.isIdle)
        #expect(viewModel.remaining == 5 * 60)
        #expect(viewModel.completionCount == 1)
        #expect(fixture.sound.playCount == 1)
    }

    @Test("Historie sklizně se uloží a přežije nový start aplikace")
    func harvestIsPersisted() {
        let fixture = TimerFixture()
        fixture.completeCurrentPhase()

        #expect(SessionLog(store: fixture.store).sessions.count == 1)
    }

    @Test("V popředí se pauza spustí sama, když je to zapnuté")
    func autoStartsBreakInForeground() {
        let fixture = TimerFixture(settings: AppSettings(autoStartBreaks: true, autoStartFocus: false))

        fixture.completeCurrentPhase()

        #expect(fixture.viewModel.phase == .shortBreak)
        #expect(fixture.viewModel.isRunning)
        #expect(fixture.viewModel.remaining == 300)
    }

    @Test("Fáze dokončená na pozadí se nespouští řetězově a nehraje zvuk")
    func backgroundCompletionDoesNotChain() {
        let fixture = TimerFixture(settings: AppSettings(autoStartBreaks: true, autoStartFocus: true))
        fixture.viewModel.start()

        fixture.clock.advance(by: 1500 + 600)
        fixture.viewModel.reconcile()

        #expect(fixture.sessions.sessions.count == 1)
        #expect(fixture.viewModel.phase == .shortBreak)
        #expect(fixture.viewModel.isIdle)
        #expect(fixture.sound.playCount == 0)
    }

    @Test("Po nastaveném počtu kol přijde dlouhá pauza a pak nový cyklus")
    func longBreakAfterRounds() {
        let fixture = TimerFixture()
        let viewModel = fixture.viewModel

        for round in 1...3 {
            fixture.completeCurrentPhase()
            #expect(viewModel.phase == .shortBreak)
            #expect(viewModel.completedRounds == round)
            fixture.completeCurrentPhase()
            #expect(viewModel.phase == .focus)
        }

        fixture.completeCurrentPhase()
        #expect(viewModel.phase == .longBreak)
        #expect(viewModel.completedRounds == 4)
        #expect(viewModel.remaining == 15 * 60)

        fixture.completeCurrentPhase()
        #expect(viewModel.phase == .focus)
        #expect(viewModel.completedRounds == 0)
        #expect(fixture.sessions.sessions.count == 4)
    }

    @Test("Oznámení ohlásí dlouhou pauzu u posledního kola")
    func notificationAnnouncesLongBreak() {
        let fixture = TimerFixture(preset: .oxheart)

        fixture.completeCurrentPhase()
        fixture.completeCurrentPhase()
        fixture.viewModel.start()

        #expect(fixture.notifications.scheduled.last?.next == .longBreak)
    }

    // MARK: - Skip & reset

    @Test("Přeskočené soustředění se nepočítá do sklizně")
    func skippingFocusDoesNotHarvest() {
        let fixture = TimerFixture()
        fixture.viewModel.start()
        fixture.clock.advance(by: 100)

        fixture.viewModel.skip()

        #expect(fixture.sessions.sessions.isEmpty)
        #expect(fixture.viewModel.completedRounds == 0)
        #expect(fixture.viewModel.phase == .shortBreak)
        #expect(fixture.viewModel.isIdle)
    }

    @Test("Přeskočená dlouhá pauza začne nový cyklus")
    func skippingLongBreakResetsRounds() {
        let fixture = TimerFixture(preset: .oxheart)
        fixture.completeCurrentPhase()
        fixture.completeCurrentPhase()
        fixture.completeCurrentPhase()
        #expect(fixture.viewModel.phase == .longBreak)

        fixture.viewModel.skip()

        #expect(fixture.viewModel.phase == .focus)
        #expect(fixture.viewModel.completedRounds == 0)
    }

    @Test("Reset vrátí fázi na začátek, druhý reset celý cyklus")
    func resetPhaseThenCycle() {
        let fixture = TimerFixture()
        let viewModel = fixture.viewModel
        fixture.completeCurrentPhase()
        viewModel.start()
        fixture.clock.advance(by: 60)

        viewModel.reset()
        #expect(viewModel.phase == .shortBreak)
        #expect(viewModel.isIdle)
        #expect(viewModel.remaining == 300)
        #expect(viewModel.completedRounds == 1)

        viewModel.reset()
        #expect(viewModel.phase == .focus)
        #expect(viewModel.completedRounds == 0)
    }

    // MARK: - Persistence

    @Test("Běžící časovač se obnoví po restartu aplikace")
    func restoresRunningTimer() {
        let fixture = TimerFixture()
        fixture.viewModel.start()
        fixture.clock.advance(by: 600)

        let restored = fixture.relaunch()

        #expect(restored.isRunning)
        #expect(restored.phase == .focus)
        #expect(restored.remaining == 900)
    }

    @Test("Fáze, která doběhla při zavřené aplikaci, se po spuštění dokončí")
    func finishesPhaseThatEndedWhileClosed() {
        let fixture = TimerFixture()
        fixture.viewModel.start()
        fixture.clock.advance(by: 3_600)

        let restored = fixture.relaunch()

        #expect(restored.phase == .shortBreak)
        #expect(restored.isIdle)
        #expect(restored.completedRounds == 1)
        #expect(SessionLog(store: fixture.store).sessions.count == 1)
    }

    // MARK: - Presets

    @Test("V klidu se odrůda přepne hned, bez potvrzení")
    func presetSwitchesImmediatelyWhenPristine() {
        let fixture = TimerFixture()

        fixture.viewModel.requestPresetChange(.cherry)

        #expect(fixture.viewModel.pendingPreset == nil)
        #expect(fixture.library.selectedID == TimerPreset.cherry.id)
        #expect(fixture.viewModel.remaining == 15 * 60)
    }

    @Test("Za běhu se změna odrůdy nejdřív potvrdí a pak vynuluje časovač")
    func presetChangeWhileRunningNeedsConfirmation() async {
        let fixture = TimerFixture()
        fixture.viewModel.start()

        fixture.viewModel.requestPresetChange(.sanMarzano)
        #expect(fixture.viewModel.pendingPreset == .sanMarzano)
        #expect(fixture.library.selectedID == TimerPreset.classic.id)

        fixture.viewModel.confirmPresetChange()
        await Task.yield()
        await Task.yield()

        #expect(fixture.library.selectedID == TimerPreset.sanMarzano.id)
        #expect(fixture.viewModel.isIdle)
        #expect(fixture.viewModel.remaining == 50 * 60)
    }

    // MARK: - Live Activity

    @Test("Live Activity běží s časovačem a zmizí po úplném resetu")
    func liveActivityFollowsTimer() throws {
        let fixture = TimerFixture()
        fixture.viewModel.start()

        let running = try #require(fixture.liveActivity.last)
        #expect(running.state.status == .running)
        #expect(running.state.phase == .focus)
        #expect(running.state.endDate == fixture.clock.now.addingTimeInterval(1500))
        #expect(running.staleDate == running.state.endDate)
        #expect(running.attributes == PomodoroActivityAttributes(presetName: "Klasické", totalRounds: 4))

        fixture.clock.advance(by: 500)
        fixture.viewModel.pause()
        let paused = try #require(fixture.liveActivity.last)
        #expect(paused.state.status == .paused)
        #expect(paused.state.remaining == 1000)

        fixture.viewModel.reset()
        #expect(fixture.liveActivity.snapshots.last == .some(nil))
    }

    @Test("Po dozrání rajčete ukazuje Live Activity čekající pauzu")
    func liveActivityShowsWaitingBreak() throws {
        let fixture = TimerFixture()

        fixture.completeCurrentPhase()

        let waiting = try #require(fixture.liveActivity.last)
        #expect(waiting.state.status == .waiting)
        #expect(waiting.state.phase == .shortBreak)
        #expect(waiting.state.completedRounds == 1)
        #expect(waiting.state.remainingText == "05:00")
    }
}
