import ActivityKit
import Foundation

/// Data shown in the Live Activity on the Lock Screen and in the Dynamic Island.
nonisolated struct PomodoroActivityAttributes: ActivityAttributes, Hashable {
    nonisolated struct ContentState: Codable, Hashable, Sendable {
        enum Status: String, Codable, Hashable, Sendable {
            /// Counting down to `endDate`.
            case running
            /// Paused with `remaining` seconds left.
            case paused
            /// Previous phase finished, this one waits to be started.
            case waiting
        }

        var phase: PomodoroPhase
        var status: Status
        /// Effective start of the countdown (`endDate - duration`), keeps progress correct after pauses.
        var startDate: Date
        var endDate: Date
        var remaining: TimeInterval
        var duration: TimeInterval
        var completedRounds: Int

        var timerRange: ClosedRange<Date> { startDate...max(startDate, endDate) }

        var progress: Double {
            guard duration > 0 else { return 0 }
            return min(1, max(0, 1 - remaining / duration))
        }

        var remainingText: String {
            let total = Int(remaining.rounded(.up))
            return String(format: "%02d:%02d", total / 60, total % 60)
        }
    }

    var presetName: String
    var totalRounds: Int
}
