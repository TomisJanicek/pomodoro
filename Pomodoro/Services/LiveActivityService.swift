import ActivityKit
import Foundation

/// What the timer wants the Live Activity to show; `nil` ends it.
struct LiveActivitySnapshot: Equatable {
    var attributes: PomodoroActivityAttributes
    var state: PomodoroActivityAttributes.ContentState
    /// After this date the system marks the activity as stale ("phase finished").
    var staleDate: Date?
}

protocol LiveActivityControlling {
    func sync(_ snapshot: LiveActivitySnapshot?)
}

/// Starts, updates and ends the pomodoro Live Activity.
/// Updates are applied one after another so they can't overtake each other.
final class LiveActivityService: LiveActivityControlling {
    private typealias PomodoroActivity = Activity<PomodoroActivityAttributes>

    private var activityID: String?
    private var activityAttributes: PomodoroActivityAttributes?
    private var lastSnapshot: LiveActivitySnapshot?
    private var pending: Task<Void, Never>?

    init() {
        // Re-attach to an activity that survived an app relaunch.
        if let existing = PomodoroActivity.activities.first {
            activityID = existing.id
            activityAttributes = existing.attributes
        }
    }

    func sync(_ snapshot: LiveActivitySnapshot?) {
        guard snapshot != lastSnapshot else { return }
        lastSnapshot = snapshot
        let previous = pending
        pending = Task {
            await previous?.value
            await apply(snapshot)
        }
    }

    private func apply(_ snapshot: LiveActivitySnapshot?) async {
        guard let snapshot else {
            await Self.endAll()
            activityID = nil
            activityAttributes = nil
            return
        }

        if activityID != nil, activityAttributes != snapshot.attributes {
            await Self.endAll()
            activityID = nil
        }

        let content = ActivityContent(state: snapshot.state, staleDate: snapshot.staleDate, relevanceScore: 100)
        if let activityID, await Self.update(id: activityID, with: content) {
            return
        }

        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let activity = try? PomodoroActivity.request(attributes: snapshot.attributes, content: content, pushType: nil)
        activityID = activity?.id
        activityAttributes = activity == nil ? nil : snapshot.attributes
    }

    /// Returns `false` when the activity no longer exists (e.g. dismissed by the user).
    private nonisolated static func update(
        id: String,
        with content: ActivityContent<PomodoroActivityAttributes.ContentState>
    ) async -> Bool {
        guard
            let activity = PomodoroActivity.activities.first(where: { $0.id == id }),
            activity.activityState == .active
        else { return false }
        await activity.update(content)
        return true
    }

    private nonisolated static func endAll() async {
        for activity in PomodoroActivity.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

struct NoLiveActivity: LiveActivityControlling {
    func sync(_ snapshot: LiveActivitySnapshot?) {}
}
