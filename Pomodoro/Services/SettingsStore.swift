import Foundation
import Observation

@Observable
final class SettingsStore {
    var current: AppSettings {
        didSet { store.save(current, forKey: .settings) }
    }

    @ObservationIgnored private let store: PersistenceStore

    init(store: PersistenceStore) {
        self.store = store
        current = store.load(AppSettings.self, forKey: .settings) ?? AppSettings()
    }
}
