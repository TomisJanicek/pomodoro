import Foundation

/// One phase of the pomodoro cycle.
nonisolated enum PomodoroPhase: String, Codable, CaseIterable, Sendable {
    case focus
    case shortBreak
    case longBreak

    var title: String {
        switch self {
        case .focus: "Soustředění"
        case .shortBreak: "Krátká pauza"
        case .longBreak: "Dlouhá pauza"
        }
    }

    /// Short caption shown inside the tomato while the phase runs.
    var caption: String {
        switch self {
        case .focus: "rajče zraje"
        case .shortBreak: "protáhni se"
        case .longBreak: "odpočívej"
        }
    }

    var systemImage: String {
        switch self {
        case .focus: "brain.head.profile"
        case .shortBreak: "cup.and.saucer.fill"
        case .longBreak: "sun.max.fill"
        }
    }

    var isBreak: Bool { self != .focus }
}
