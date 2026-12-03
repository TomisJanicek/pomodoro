import Foundation
import Observation

/// Manages the list of time frames ("varieties") and the editor.
@Observable
final class PresetsViewModel {
    /// Draft presented in the editor sheet.
    var draft: PresetDraft?

    @ObservationIgnored private let library: PresetLibrary

    init(library: PresetLibrary) {
        self.library = library
    }

    var builtIns: [TimerPreset] { library.builtInPresets }
    var customs: [TimerPreset] { library.customPresets }
    var selectedID: UUID { library.selectedID }

    func isSelected(_ preset: TimerPreset) -> Bool { preset.id == selectedID }

    func select(_ preset: TimerPreset) {
        library.select(preset.id)
    }

    func createNew() {
        draft = .blank()
    }

    func edit(_ preset: TimerPreset) {
        draft = PresetDraft(preset: preset, isNew: false)
    }

    func duplicate(_ preset: TimerPreset) {
        var copy = PresetDraft(preset: preset, isNew: true)
        copy.id = UUID()
        copy.name = "\(preset.name) – moje"
        draft = copy
    }

    func save(_ draft: PresetDraft) {
        guard draft.isValid else { return }
        library.upsert(draft.makePreset())
        if draft.isNew {
            library.select(draft.id)
        }
        self.draft = nil
    }

    func cancelEditing() {
        draft = nil
    }

    func delete(_ preset: TimerPreset) {
        guard !preset.isBuiltIn else { return }
        library.delete(preset.id)
    }

    func deleteCustom(at offsets: IndexSet) {
        offsets.map { customs[$0] }.forEach(delete)
    }
}
