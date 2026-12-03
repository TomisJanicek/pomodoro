import SwiftUI
import Observation

/// Drives the pomodoro timer: phases, rounds, ticking, persistence and notifications.
@Observable
final class TimerViewModel {
    // MARK: - State

    private(set) var phase: PomodoroPhase = .focus
    private(set) var runState: TimerRunState = .idle
    /// Focus rounds finished in the current cycle.
    private(set) var completedRounds = 0
    /// Increments on every finished phase – used as a trigger for haptics/animations.
    private(set) var completionCount = 0
    /// Clock used to derive remaining time; refreshed by the ticker.
    private(set) var now = Date.now
    /// Preset waiting for a confirmation because the timer is in progress.
    var pendingPreset: TimerPreset?
    /// Badge being celebrated right now (sheet).
    var celebratedBadge: BadgeKind?
    /// Garden bed being created or edited (sheet).
    var topicDraft: TopicDraft?

    @ObservationIgnored private var activePresetID: UUID
    @ObservationIgnored private var focusStartedAt: Date?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var celebrationQueue: [BadgeKind] = []

    // MARK: - Dependencies

    @ObservationIgnored private let library: PresetLibrary
    @ObservationIgnored private let sessions: SessionLog
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let notifications: NotificationScheduling
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let store: PersistenceStore
    @ObservationIgnored private let topicLibrary: TopicLibrary
    @ObservationIgnored private let achievements: AchievementCenter
    @ObservationIgnored private let liveActivity: LiveActivityControlling
    @ObservationIgnored private let clock: () -> Date

    init(
        library: PresetLibrary,
        sessions: SessionLog,
        settings: SettingsStore,
        notifications: NotificationScheduling,
        sound: SoundPlaying,
        store: PersistenceStore,
        topics: TopicLibrary,
        achievements: AchievementCenter,
        liveActivity: LiveActivityControlling = NoLiveActivity(),
        clock: @escaping () -> Date = { .now }
    ) {
        self.library = library
        self.sessions = sessions
        self.settings = settings
        self.notifications = notifications
        self.sound = sound
        self.store = store
        self.topicLibrary = topics
        self.achievements = achievements
        self.liveActivity = liveActivity
        self.clock = clock
        now = clock()
        activePresetID = library.selectedID
        restore()
        observePresetSelection()
    }

    // MARK: - Derived values

    var preset: TimerPreset { library.selected }
    var presets: [TimerPreset] { library.all }
    var duration: TimeInterval { preset.duration(for: phase) }
    var topics: [GardenTopic] { topicLibrary.topics }
    var selectedTopic: GardenTopic? { topicLibrary.selected }

    /// Tomatoes harvested so far in the selected bed – or in the whole garden without a bed.
    var gardenTomatoCount: Int {
        guard let id = topicLibrary.selectedID else { return sessions.sessions.count }
        return sessions.sessions.filter { $0.topicID == id }.count
    }

    var remaining: TimeInterval {
        switch runState {
        case .idle: duration
        case .paused(let remaining): remaining
        case .running(let endDate): max(0, endDate.timeIntervalSince(now))
        }
    }

    var progress: Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, 1 - remaining / duration))
    }

    var isRunning: Bool {
        if case .running = runState { true } else { false }
    }

    var isIdle: Bool { runState == .idle }

    var canReset: Bool { !isIdle || completedRounds > 0 || phase != .focus }

    var timeText: String {
        let total = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    /// During focus the tomato ripens from green to red.
    var tomatoColor: Color {
        phase == .focus ? Theme.ripeColor(progress) : Theme.tomato
    }

    var accentColor: Color { phase.isBreak ? Theme.leaf : Theme.tomato }

    var caption: String {
        switch runState {
        case .idle: phase == .focus ? "připraveno" : "čas na pauzu"
        case .paused: "pozastaveno"
        case .running: phase.caption
        }
    }

    var roundsTotal: Int { preset.roundsUntilLongBreak }

    var roundsText: String {
        let current = min(completedRounds + (phase == .focus ? 1 : 0), roundsTotal)
        return "Kolo \(max(current, 1)) z \(roundsTotal)"
    }

    var hapticsEnabled: Bool { settings.current.hapticsEnabled }

    var nextPhase: PomodoroPhase {
        phaseFollowing(phase, rounds: phase == .focus ? completedRounds + 1 : completedRounds)
    }

    // MARK: - Intents

    func toggle() {
        switch runState {
        case .idle: start()
        case .running: pause()
        case .paused(let remaining): run(for: remaining)
        }
    }

    func start() {
        if phase == .focus, focusStartedAt == nil {
            focusStartedAt = clock()
        }
        run(for: remaining)
    }

    func pause() {
        guard case .running(let endDate) = runState else { return }
        stopTicking()
        notifications.cancelPending()
        runState = .paused(remaining: max(0, endDate.timeIntervalSince(clock())))
        persist()
    }

    /// Resets the current phase. When already idle, resets the whole cycle.
    func reset() {
        let wasIdle = isIdle
        stopTicking()
        notifications.cancelPending()
        runState = .idle
        focusStartedAt = nil
        if wasIdle {
            phase = .focus
            completedRounds = 0
        }
        persist()
    }

    func skip() {
        stopTicking()
        notifications.cancelPending()
        let next: PomodoroPhase
        switch phase {
        case .focus:
            focusStartedAt = nil
            next = .shortBreak
        case .shortBreak:
            next = .focus
        case .longBreak:
            completedRounds = 0
            next = .focus
        }
        transition(to: next, autoStart: false)
    }

    func requestPresetChange(_ preset: TimerPreset) {
        guard preset.id != library.selectedID else { return }
        if isIdle && phase == .focus && completedRounds == 0 {
            library.select(preset.id)
        } else {
            pendingPreset = preset
        }
    }

    func confirmPresetChange() {
        guard let preset = pendingPreset else { return }
        pendingPreset = nil
        library.select(preset.id)
    }

    // MARK: Garden beds & badges

    func selectTopic(_ id: UUID?) {
        topicLibrary.select(id)
    }

    func newTopic() {
        topicDraft = .blank()
    }

    /// Saves the edited bed and plants future tomatoes into the new bed.
    func saveTopic(_ draft: TopicDraft) {
        guard let topic = topicLibrary.save(draft) else { return }
        topicDraft = nil
        if draft.isNew { topicLibrary.select(topic.id) }
    }

    /// Closes the current celebration and shows the next one, if any.
    func dismissCelebration() {
        celebratedBadge = celebrationQueue.isEmpty ? nil : celebrationQueue.removeFirst()
    }

    /// Call when the app returns to the foreground.
    func reconcile() {
        now = clock()
        // Also (re)creates the Live Activity, which can only be started in the foreground.
        defer { liveActivity.sync(liveActivitySnapshot()) }
        guard case .running(let endDate) = runState else { return }
        if endDate <= now {
            finishPhase(endedAt: endDate)
        } else {
            startTicking()
        }
    }

    // MARK: - Engine

    private func run(for seconds: TimeInterval) {
        now = clock()
        let endDate = now.addingTimeInterval(seconds)
        runState = .running(endDate: endDate)
        notifications.schedulePhaseEnd(
            finished: phase,
            next: nextPhase,
            at: endDate,
            withSound: settings.current.soundEnabled
        )
        startTicking()
        persist()
    }

    private func startTicking() {
        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.tick()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
    }

    private func tick() {
        now = clock()
        if case .running(let endDate) = runState, endDate <= now {
            finishPhase(endedAt: endDate)
        }
    }

    private func finishPhase(endedAt endDate: Date) {
        stopTicking()
        // If the phase ended a while ago, the app was in the background:
        // the notification already informed the user, so don't chain phases.
        let inForeground = clock().timeIntervalSince(endDate) < 2
        let finished = phase

        if finished == .focus {
            sessions.add(FocusSession(
                startDate: focusStartedAt ?? endDate.addingTimeInterval(-duration),
                endDate: endDate,
                focusDuration: duration,
                presetName: preset.name,
                presetID: activePresetID,
                roundInCycle: completedRounds + 1,
                topicID: topicLibrary.selectedID
            ))
            completedRounds += 1
            focusStartedAt = nil
            celebrate(achievements.claimNewlyUnlocked())
        }

        let next = phaseFollowing(finished, rounds: completedRounds)
        if finished == .longBreak { completedRounds = 0 }

        completionCount += 1
        if inForeground && settings.current.soundEnabled {
            sound.playPhaseEnd()
        }

        let autoStart = next.isBreak ? settings.current.autoStartBreaks : settings.current.autoStartFocus
        transition(to: next, autoStart: autoStart && inForeground)
    }

    private func celebrate(_ badges: [BadgeKind]) {
        celebrationQueue.append(contentsOf: badges)
        if celebratedBadge == nil, !celebrationQueue.isEmpty {
            celebratedBadge = celebrationQueue.removeFirst()
        }
    }

    private func transition(to next: PomodoroPhase, autoStart: Bool) {
        phase = next
        runState = .idle
        if autoStart {
            start()
        } else {
            persist()
        }
    }

    private func phaseFollowing(_ phase: PomodoroPhase, rounds: Int) -> PomodoroPhase {
        guard phase == .focus else { return .focus }
        return rounds >= preset.roundsUntilLongBreak ? .longBreak : .shortBreak
    }

    // MARK: - Preset changes

    private func observePresetSelection() {
        withObservationTracking {
            _ = library.selectedID
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.presetSelectionChanged()
                self?.observePresetSelection()
            }
        }
    }

    private func presetSelectionChanged() {
        guard library.selectedID != activePresetID else { return }
        activePresetID = library.selectedID
        stopTicking()
        notifications.cancelPending()
        phase = .focus
        completedRounds = 0
        runState = .idle
        focusStartedAt = nil
        persist()
    }

    // MARK: - Persistence

    private func persist() {
        store.save(
            TimerSnapshot(
                phase: phase,
                runState: runState,
                completedRounds: completedRounds,
                presetID: activePresetID,
                focusStartedAt: focusStartedAt
            ),
            forKey: .timerSnapshot
        )
        liveActivity.sync(liveActivitySnapshot())
    }

    /// Live Activity content for the current state; `nil` when there is nothing in progress.
    func liveActivitySnapshot() -> LiveActivitySnapshot? {
        if isIdle && phase == .focus && completedRounds == 0 {
            return nil
        }

        let current = clock()
        let status: PomodoroActivityAttributes.ContentState.Status
        let left: TimeInterval
        var staleDate: Date?

        switch runState {
        case .running(let endDate):
            status = .running
            left = max(0, endDate.timeIntervalSince(current))
            staleDate = endDate
        case .paused(let remaining):
            status = .paused
            left = remaining
        case .idle:
            status = .waiting
            left = duration
        }

        let endDate = current.addingTimeInterval(left)
        return LiveActivitySnapshot(
            attributes: PomodoroActivityAttributes(
                presetName: preset.name,
                totalRounds: preset.roundsUntilLongBreak
            ),
            state: PomodoroActivityAttributes.ContentState(
                phase: phase,
                status: status,
                startDate: endDate.addingTimeInterval(-duration),
                endDate: endDate,
                remaining: left,
                duration: duration,
                completedRounds: completedRounds
            ),
            staleDate: staleDate
        )
    }

    private func restore() {
        guard
            let snapshot = store.load(TimerSnapshot.self, forKey: .timerSnapshot),
            snapshot.presetID == library.selectedID
        else { return }

        phase = snapshot.phase
        runState = snapshot.runState
        completedRounds = snapshot.completedRounds
        focusStartedAt = snapshot.focusStartedAt
        reconcile()
    }
}
