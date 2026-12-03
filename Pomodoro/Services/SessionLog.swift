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

    func removeAll() {
        sessions.removeAll()
        store.remove(forKey: .sessions)
    }
}
