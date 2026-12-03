import Foundation

enum StorageKey: String {
    case customPresets = "presets.custom"
    case selectedPreset = "presets.selected"
    case sessions = "sessions.log"
    case settings = "app.settings"
    case timerSnapshot = "timer.snapshot"
    case topics = "garden.topics"
    case selectedTopic = "garden.selectedTopic"
    case seenBadges = "badges.seen"
}

/// Abstraction over a key-value store so view models and stores are testable.
protocol PersistenceStore: AnyObject {
    func load<T: Decodable>(_ type: T.Type, forKey key: StorageKey) -> T?
    func save<T: Encodable>(_ value: T, forKey key: StorageKey)
    func remove(forKey key: StorageKey)
}

/// JSON encoded values in `UserDefaults`.
final class UserDefaultsStore: PersistenceStore {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load<T: Decodable>(_ type: T.Type, forKey key: StorageKey) -> T? {
        guard let data = defaults.data(forKey: key.rawValue) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    func save<T: Encodable>(_ value: T, forKey key: StorageKey) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key.rawValue)
    }

    func remove(forKey key: StorageKey) {
        defaults.removeObject(forKey: key.rawValue)
    }
}

/// Volatile store for previews and tests.
final class InMemoryStore: PersistenceStore {
    private var storage: [StorageKey: Data] = [:]

    func load<T: Decodable>(_ type: T.Type, forKey key: StorageKey) -> T? {
        storage[key].flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    func save<T: Encodable>(_ value: T, forKey key: StorageKey) {
        storage[key] = try? JSONEncoder().encode(value)
    }

    func remove(forKey key: StorageKey) {
        storage[key] = nil
    }
}
