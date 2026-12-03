import Foundation

/// A garden bed – the topic you grow tomatoes for (e.g. "Státnice", "Moje aplikace").
nonisolated struct GardenTopic: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var symbol: String
    var createdAt = Date.now

    /// Symbols offered when creating a bed.
    static let symbols = [
        "graduationcap.fill", "book.fill", "laptopcomputer", "hammer.fill",
        "paintpalette.fill", "briefcase.fill", "pencil.and.scribble", "music.note",
        "dumbbell.fill", "globe.europe.africa.fill", "brain.head.profile", "leaf.fill"
    ]
}

/// Editable copy of a topic for the editor sheet.
nonisolated struct TopicDraft: Identifiable, Sendable {
    var id: UUID
    var name: String
    var symbol: String
    var isNew: Bool

    static func blank() -> TopicDraft {
        TopicDraft(id: UUID(), name: "", symbol: GardenTopic.symbols[0], isNew: true)
    }

    init(id: UUID, name: String, symbol: String, isNew: Bool) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.isNew = isNew
    }

    init(topic: GardenTopic) {
        self.init(id: topic.id, name: topic.name, symbol: topic.symbol, isNew: false)
    }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isValid: Bool { !trimmedName.isEmpty }
}
