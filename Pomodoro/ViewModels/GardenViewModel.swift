import Foundation
import Observation

/// The garden: one plant per harvested tomato, growing with the streak; badges; garden beds.
@Observable
final class GardenViewModel {
    /// Shown bed; `nil` = the whole garden.
    var filterTopicID: UUID?
    /// Bed being created or edited (sheet).
    var topicDraft: TopicDraft?
    /// Bed waiting for delete confirmation.
    var topicPendingDeletion: GardenTopic?
    /// Bed the tomatoes without a bed are about to be transplanted to (confirmation).
    var transplantTarget: GardenTopic?

    /// More plants than this would just be a green blur – the rest is shown as "+N".
    static let maxVisiblePlants = 120

    @ObservationIgnored private let log: SessionLog
    @ObservationIgnored private let topicLibrary: TopicLibrary
    @ObservationIgnored private let achievements: AchievementCenter
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let clock: () -> Date

    init(
        log: SessionLog,
        topics: TopicLibrary,
        achievements: AchievementCenter,
        calendar: Calendar = .current,
        clock: @escaping () -> Date = { .now }
    ) {
        self.log = log
        self.topicLibrary = topics
        self.achievements = achievements
        self.calendar = calendar
        self.clock = clock
    }

    // MARK: - Beds

    var topics: [GardenTopic] { topicLibrary.topics }

    /// The filtered bed, if it still exists.
    var filterTopic: GardenTopic? { filterTopicID.flatMap(topicLibrary.topic(withID:)) }

    var title: String { filterTopic?.name ?? "Celá zahrada" }

    func plantCount(for topic: GardenTopic) -> Int {
        log.sessions.filter { $0.topicID == topic.id }.count
    }

    // MARK: - Plants

    private var sessions: [FocusSession] {
        guard let topic = filterTopic else { return log.sessions }
        return log.sessions.filter { $0.topicID == topic.id }
    }

    var plantCount: Int { sessions.count }

    /// The newest plants, oldest first, so the garden fills row by row.
    var visiblePlants: [GardenPlant] {
        sessions
            .sorted { $0.endDate < $1.endDate }
            .suffix(Self.maxVisiblePlants)
            .map(GardenPlant.init(session:))
    }

    var hiddenPlantCount: Int { max(0, plantCount - Self.maxVisiblePlants) }

    var streak: Int { HarvestAnalytics.currentStreak(sessions, now: clock(), calendar: calendar) }
    var longestStreak: Int { HarvestAnalytics.longestStreak(sessions, calendar: calendar) }
    var stage: GardenStage { .forStreak(streak) }

    var stageHint: String {
        guard let next = stage.next else {
            return "Plná úroda! Drž sérii a zahrada zůstane obsypaná rajčaty."
        }
        let missing = next.requiredStreak - streak
        return "Ještě \(CzechPlural.days(missing)) v řadě do fáze \(next.title)."
    }

    /// 0…1 between the current and the next stage.
    var stageProgress: Double {
        guard let next = stage.next else { return 1 }
        let span = Double(next.requiredStreak - stage.requiredStreak)
        return Double(streak - stage.requiredStreak) / span
    }

    // MARK: - Tomatoes without a bed

    /// Tomatoes with no bed – including those whose bed was deleted.
    private var unassignedSessions: [FocusSession] {
        log.sessions.filter { $0.topicID.flatMap(topicLibrary.topic(withID:)) == nil }
    }

    var unassignedCount: Int { unassignedSessions.count }

    func requestTransplant(to topic: GardenTopic) { transplantTarget = topic }

    /// Plants every tomato without a bed into the chosen bed and shows that bed.
    func confirmTransplant() {
        guard let topic = transplantTarget else { return }
        transplantTarget = nil
        log.assign(Set(unassignedSessions.map(\.id)), to: topic.id)
        filterTopicID = topic.id
    }

    // MARK: - Badges

    var badges: [BadgeStatus] { achievements.statuses }
    var unlockedBadgeCount: Int { badges.filter(\.isUnlocked).count }

    // MARK: - Intents

    func newTopic() { topicDraft = .blank() }

    func edit(_ topic: GardenTopic) { topicDraft = TopicDraft(topic: topic) }

    func saveTopic(_ draft: TopicDraft) {
        guard let topic = topicLibrary.save(draft) else { return }
        topicDraft = nil
        if draft.isNew { filterTopicID = topic.id }
    }

    func requestDelete(_ topic: GardenTopic) { topicPendingDeletion = topic }

    func confirmDelete() {
        guard let topic = topicPendingDeletion else { return }
        topicPendingDeletion = nil
        topicLibrary.delete(topic.id)
        if filterTopicID == topic.id { filterTopicID = nil }
    }
}
