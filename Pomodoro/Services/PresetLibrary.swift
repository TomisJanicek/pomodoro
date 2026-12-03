import Foundation
import Observation

/// Source of truth for all time frames and the selected one.
@Observable
final class PresetLibrary {
    private(set) var customPresets: [TimerPreset]
    private(set) var selectedID: UUID

    @ObservationIgnored private let store: PersistenceStore

    init(store: PersistenceStore) {
        self.store = store
        customPresets = store.load([TimerPreset].self, forKey: .customPresets) ?? []
        selectedID = store.load(UUID.self, forKey: .selectedPreset) ?? TimerPreset.classic.id
        if preset(withID: selectedID) == nil {
            selectedID = TimerPreset.classic.id
        }
    }

    var builtInPresets: [TimerPreset] { TimerPreset.builtIns }
    var all: [TimerPreset] { builtInPresets + customPresets }
    var selected: TimerPreset { preset(withID: selectedID) ?? .classic }

    func preset(withID id: UUID) -> TimerPreset? {
        all.first { $0.id == id }
    }

    func select(_ id: UUID) {
        guard id != selectedID, preset(withID: id) != nil else { return }
        selectedID = id
        store.save(id, forKey: .selectedPreset)
    }

    func upsert(_ preset: TimerPreset) {
        var preset = preset
        preset.isBuiltIn = false
        if let index = customPresets.firstIndex(where: { $0.id == preset.id }) {
            customPresets[index] = preset
        } else {
            customPresets.append(preset)
        }
        store.save(customPresets, forKey: .customPresets)
    }

    func delete(_ id: UUID) {
        customPresets.removeAll { $0.id == id }
        store.save(customPresets, forKey: .customPresets)
        if selectedID == id {
            select(TimerPreset.classic.id)
        }
    }
}
