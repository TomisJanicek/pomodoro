import Foundation
@testable import Pomodoro

/// Manually advanced clock.
final class TestClock {
    var now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}

final class SpyNotifications: NotificationScheduling {
    struct Scheduled: Equatable {
        let finished: PomodoroPhase
        let next: PomodoroPhase
        let date: Date
    }

    private(set) var scheduled: [Scheduled] = []
    private(set) var cancelCount = 0

    func permission() async -> NotificationPermission { .granted }
    func requestAuthorization() async -> Bool { true }

    func schedulePhaseEnd(finished: PomodoroPhase, next: PomodoroPhase, at date: Date, withSound: Bool) {
        scheduled.append(Scheduled(finished: finished, next: next, date: date))
    }

    func cancelPending() {
        cancelCount += 1
    }
}

final class SpySound: SoundPlaying {
    private(set) var playCount = 0
    func playPhaseEnd() { playCount += 1 }
}

final class SpyLiveActivity: LiveActivityControlling {
    private(set) var snapshots: [LiveActivitySnapshot?] = []
    var last: LiveActivitySnapshot? { snapshots.last ?? nil }
    func sync(_ snapshot: LiveActivitySnapshot?) { snapshots.append(snapshot) }
}

/// Everything a `TimerViewModel` test needs, wired to in-memory fakes.
final class TimerFixture {
    let store: InMemoryStore
    let clock: TestClock
    let settings: SettingsStore
    let library: PresetLibrary
    let sessions: SessionLog
    let topics: TopicLibrary
    let achievements: AchievementCenter
    let notifications = SpyNotifications()
    let sound = SpySound()
    let liveActivity = SpyLiveActivity()
    let viewModel: TimerViewModel

    init(
        settings appSettings: AppSettings = AppSettings(autoStartBreaks: false, autoStartFocus: false),
        preset: TimerPreset = .classic,
        store: InMemoryStore = InMemoryStore(),
        clock: TestClock = TestClock()
    ) {
        self.store = store
        self.clock = clock
        settings = SettingsStore(store: store)
        settings.current = appSettings
        library = PresetLibrary(store: store)
        library.select(preset.id)
        sessions = SessionLog(store: store)
        topics = TopicLibrary(store: store)
        achievements = AchievementCenter(
            log: sessions, settings: settings, store: store, calendar: .current, clock: { clock.now }
        )
        viewModel = TimerFixture.makeViewModel(
            store: store, clock: clock, settings: settings, library: library, sessions: sessions,
            topics: topics, achievements: achievements,
            notifications: notifications, sound: sound, liveActivity: liveActivity
        )
    }

    /// A second view model sharing the same storage – simulates an app relaunch.
    func relaunch() -> TimerViewModel {
        let settings = SettingsStore(store: store)
        let sessions = SessionLog(store: store)
        return TimerFixture.makeViewModel(
            store: store, clock: clock,
            settings: settings,
            library: PresetLibrary(store: store),
            sessions: sessions,
            topics: TopicLibrary(store: store),
            achievements: AchievementCenter(log: sessions, settings: settings, store: store, clock: { [clock] in clock.now }),
            notifications: SpyNotifications(), sound: SpySound(), liveActivity: SpyLiveActivity()
        )
    }

    /// Starts the current phase and lets it run to its end while the app is in the foreground.
    func completeCurrentPhase() {
        if !viewModel.isRunning { viewModel.start() }
        clock.advance(by: viewModel.remaining)
        viewModel.reconcile()
    }

    private static func makeViewModel(
        store: InMemoryStore, clock: TestClock, settings: SettingsStore, library: PresetLibrary,
        sessions: SessionLog, topics: TopicLibrary, achievements: AchievementCenter,
        notifications: SpyNotifications, sound: SpySound, liveActivity: SpyLiveActivity
    ) -> TimerViewModel {
        TimerViewModel(
            library: library,
            sessions: sessions,
            settings: settings,
            notifications: notifications,
            sound: sound,
            store: store,
            topics: topics,
            achievements: achievements,
            liveActivity: liveActivity,
            clock: { clock.now }
        )
    }
}
