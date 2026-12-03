import Foundation
import Observation

/// History of harvested tomatoes (completed focus sessions).
@Observable
final class SessionLog {
    private(set) var sessions: [FocusSession]

    @ObservationIgnored private let store: PersistenceStore

    init(store: PersistenceStore) {
        self.store = store
        sessions = store.load([FocusSession].self, forKey: .sessions) ?? []
    }

    func add(_ session: FocusSession) {
        sessions.append(session)
        store.save(sessions, forKey: .sessions)
    }

    /// Moves tomatoes to another garden bed (`nil` = no bed).
    func assign(_ ids: Set<UUID>, to topicID: UUID?) {
        var changed = false
        for index in sessions.indices where ids.contains(sessions[index].id) && sessions[index].topicID != topicID {
            sessions[index].topicID = topicID
            changed = true
        }
        if changed { store.save(sessions, forKey: .sessions) }
    }

    func removeAll() {
        sessions.removeAll()
        store.remove(forKey: .sessions)
    }
}
