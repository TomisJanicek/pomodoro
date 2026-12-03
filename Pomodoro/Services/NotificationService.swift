import Foundation
import UserNotifications

enum NotificationPermission {
    case unknown
    case granted
    case denied
}

protocol NotificationScheduling {
    func permission() async -> NotificationPermission
    @discardableResult func requestAuthorization() async -> Bool
    func schedulePhaseEnd(finished: PomodoroPhase, next: PomodoroPhase, at date: Date, withSound: Bool)
    func cancelPending()
}

/// Local notification announcing the end of a phase while the app is in the background.
final class NotificationService: NotificationScheduling {
    private let center = UNUserNotificationCenter.current()
    private let identifier = "pomodoro.phase.end"

    func permission() async -> NotificationPermission {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: .granted
        case .denied: .denied
        default: .unknown
        }
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func schedulePhaseEnd(finished: PomodoroPhase, next: PomodoroPhase, at date: Date, withSound: Bool) {
        cancelPending()

        let content = UNMutableNotificationContent()
        switch finished {
        case .focus:
            content.title = "🍅 Rajče je zralé!"
            content.body = next == .longBreak
                ? "Skvělá práce – dopřej si dlouhou pauzu."
                : "Soustředění hotovo. Čas na krátkou pauzu."
        case .shortBreak, .longBreak:
            content.title = "🌱 Pauza skončila"
            content.body = "Pojďme zasadit další rajče."
        }
        content.sound = withSound ? .default : nil
        content.interruptionLevel = .active

        let interval = max(1, date.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    func cancelPending() {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}

/// No-op implementation for previews.
struct SilentNotificationService: NotificationScheduling {
    func permission() async -> NotificationPermission { .granted }
    func requestAuthorization() async -> Bool { true }
    func schedulePhaseEnd(finished: PomodoroPhase, next: PomodoroPhase, at date: Date, withSound: Bool) {}
    func cancelPending() {}
}
