import Foundation
import Observation

@Observable
final class SettingsViewModel {
    private(set) var notificationPermission: NotificationPermission = .unknown
    var isResetConfirmationPresented = false

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let sessions: SessionLog
    @ObservationIgnored private let notifications: NotificationScheduling

    init(settings: SettingsStore, sessions: SessionLog, notifications: NotificationScheduling) {
        self.settings = settings
        self.sessions = sessions
        self.notifications = notifications
    }

    // MARK: - Bindable preferences

    var autoStartBreaks: Bool {
        get { settings.current.autoStartBreaks }
        set { settings.current.autoStartBreaks = newValue }
    }

    var autoStartFocus: Bool {
        get { settings.current.autoStartFocus }
        set { settings.current.autoStartFocus = newValue }
    }

    var dailyGoal: Int {
        get { settings.current.dailyGoal }
        set { settings.current.dailyGoal = newValue }
    }

    var hapticsEnabled: Bool {
        get { settings.current.hapticsEnabled }
        set { settings.current.hapticsEnabled = newValue }
    }

    var soundEnabled: Bool {
        get { settings.current.soundEnabled }
        set { settings.current.soundEnabled = newValue }
    }

    // MARK: - History

    var harvestCount: Int { sessions.sessions.count }

    func resetHistory() {
        sessions.removeAll()
    }

    // MARK: - Notifications

    var notificationStatusText: String {
        switch notificationPermission {
        case .granted: "Povoleno"
        case .denied: "Zakázáno"
        case .unknown: "Nenastaveno"
        }
    }

    func refreshPermission() async {
        notificationPermission = await notifications.permission()
    }

    func requestNotifications() async {
        await notifications.requestAuthorization()
        await refreshPermission()
    }

    /// Asks for permission on the first launch only.
    func requestNotificationsIfNeeded() async {
        await refreshPermission()
        if notificationPermission == .unknown {
            await requestNotifications()
        }
    }
}
