import Foundation
import Observation

/// Garden beds (topics) and the one new tomatoes are planted into.
@Observable
final class TopicLibrary {
    private(set) var topics: [GardenTopic]
    /// `nil` = tomatoes are not tied to any bed.
    private(set) var selectedID: UUID?

    @ObservationIgnored private let store: PersistenceStore

    init(store: PersistenceStore) {
        self.store = store
        topics = store.load([GardenTopic].self, forKey: .topics) ?? []
        selectedID = store.load(UUID.self, forKey: .selectedTopic)
        if let selectedID, topic(withID: selectedID) == nil {
            self.selectedID = nil
        }
    }

    var selected: GardenTopic? { selectedID.flatMap(topic(withID:)) }

    func topic(withID id: UUID) -> GardenTopic? {
        topics.first { $0.id == id }
    }

    func select(_ id: UUID?) {
        guard id != selectedID else { return }
        if let id, topic(withID: id) == nil { return }
        selectedID = id
        if let id {
            store.save(id, forKey: .selectedTopic)
        } else {
            store.remove(forKey: .selectedTopic)
        }
    }

    /// Creates or updates a bed from the editor draft and returns it.
    @discardableResult
    func save(_ draft: TopicDraft) -> GardenTopic? {
        guard draft.isValid else { return nil }
        let topic: GardenTopic
        if let index = topics.firstIndex(where: { $0.id == draft.id }) {
            topics[index].name = draft.trimmedName
            topics[index].symbol = draft.symbol
            topic = topics[index]
        } else {
            topic = GardenTopic(id: draft.id, name: draft.trimmedName, symbol: draft.symbol)
            topics.append(topic)
        }
        store.save(topics, forKey: .topics)
        return topic
    }

    /// Removes the bed. Its tomatoes stay in the garden, just without a bed.
    func delete(_ id: UUID) {
        topics.removeAll { $0.id == id }
        store.save(topics, forKey: .topics)
        if selectedID == id { select(nil) }
    }
}
