import Foundation

/// Composition root – builds services and view models and wires dependencies.
final class AppContainer {
    let settings: SettingsStore
    let presets: PresetLibrary
    let sessions: SessionLog

    let timerViewModel: TimerViewModel
    let statsViewModel: StatsViewModel
    let presetsViewModel: PresetsViewModel
    let settingsViewModel: SettingsViewModel

    init(
        store: PersistenceStore = UserDefaultsStore(),
        notifications: NotificationScheduling = NotificationService(),
        sound: SoundPlaying = SystemSoundPlayer()
    ) {
        settings = SettingsStore(store: store)
        presets = PresetLibrary(store: store)
        sessions = SessionLog(store: store)

        timerViewModel = TimerViewModel(
            library: presets,
            sessions: sessions,
            settings: settings,
            notifications: notifications,
            sound: sound,
            store: store
        )
        statsViewModel = StatsViewModel(log: sessions, settings: settings)
        presetsViewModel = PresetsViewModel(library: presets)
        settingsViewModel = SettingsViewModel(
            settings: settings,
            sessions: sessions,
            notifications: notifications
        )
    }
}

// MARK: - Preview

extension AppContainer {
    static let preview: AppContainer = {
        let store = InMemoryStore()
        let calendar = Calendar.current
        let now = Date.now
        var sample: [FocusSession] = []
        for (dayOffset, count) in [(0, 3), (1, 6), (2, 8), (3, 4), (5, 9), (6, 2)] {
            for index in 0..<count {
                let end = calendar.date(byAdding: .day, value: -dayOffset, to: now)!
                    .addingTimeInterval(TimeInterval(-index * 1_800))
                sample.append(FocusSession(
                    startDate: end.addingTimeInterval(-1_500),
                    endDate: end,
                    focusDuration: 1_500,
                    presetName: "Klasické"
                ))
            }
        }
        store.save(sample, forKey: .sessions)
        return AppContainer(
            store: store,
            notifications: SilentNotificationService(),
            sound: MutedSoundPlayer()
        )
    }()
}
