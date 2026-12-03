import Foundation

/// Running state of the timer. Time is tracked by end date, so it survives
/// backgrounding and app restarts.
nonisolated enum TimerRunState: Codable, Equatable, Sendable {
    case idle
    case running(endDate: Date)
    case paused(remaining: TimeInterval)
}

/// Persisted state of the timer, restored on launch.
nonisolated struct TimerSnapshot: Codable, Sendable {
    var phase: PomodoroPhase
    var runState: TimerRunState
    var completedRounds: Int
    var presetID: UUID
    var focusStartedAt: Date?
}

/// User preferences.
nonisolated struct AppSettings: Codable, Equatable, Sendable {
    var autoStartBreaks = true
    var autoStartFocus = false
    var dailyGoal = 8
    var hapticsEnabled = true
    var soundEnabled = true
}

/// Editable copy of a preset used by the editor form.
nonisolated struct PresetDraft: Identifiable, Sendable {
    var id: UUID
    var name: String
    var tagline: String
    var focusMinutes: Int
    var shortBreakMinutes: Int
    var longBreakMinutes: Int
    var rounds: Int
    var isNew: Bool

    init(preset: TimerPreset, isNew: Bool) {
        id = preset.id
        name = preset.name
        tagline = preset.tagline
        focusMinutes = preset.focusMinutes
        shortBreakMinutes = preset.shortBreakMinutes
        longBreakMinutes = preset.longBreakMinutes
        rounds = preset.roundsUntilLongBreak
        self.isNew = isNew
    }

    static func blank() -> PresetDraft {
        var draft = PresetDraft(preset: .classic, isNew: true)
        draft.id = UUID()
        draft.name = ""
        draft.tagline = ""
        return draft
    }

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func makePreset() -> TimerPreset {
        TimerPreset(
            id: id,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            tagline: tagline.trimmingCharacters(in: .whitespacesAndNewlines),
            focusMinutes: focusMinutes,
            shortBreakMinutes: shortBreakMinutes,
            longBreakMinutes: longBreakMinutes,
            roundsUntilLongBreak: rounds
        )
    }
}
