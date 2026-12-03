import ActivityKit
import SwiftUI
import WidgetKit

struct PomodoroLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PomodoroActivityAttributes.self) { context in
            LockScreenActivityView(context: context)
                .activityBackgroundTint(Theme.background.opacity(0.92))
                .activitySystemActionForegroundColor(Theme.tomatoDeep)
        } dynamicIsland: { context in
            let model = ActivityModel(context: context)

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TomatoView(color: Theme.tomato, showsDewDrop: false)
                        .frame(width: 46, height: 46)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownText(model: model)
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(model.accent)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120, alignment: .trailing)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Label(model.state.phase.title, systemImage: model.state.phase.systemImage)
                            .font(.headline)
                            .foregroundStyle(model.accent)
                        Text(model.statusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        PhaseProgressBar(model: model)
                        HStack {
                            Text(context.attributes.presetName)
                            Spacer()
                            RoundTomatoes(completed: model.state.completedRounds, total: context.attributes.totalRounds)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                }
            } compactLeading: {
                TomatoView(color: Theme.tomato, showsDewDrop: false)
                    .frame(width: 22, height: 22)
            } compactTrailing: {
                CountdownText(model: model)
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundStyle(model.accent)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 52)
            } minimal: {
                MinimalProgress(model: model)
            }
            .keylineTint(model.accent)
        }
    }
}

// MARK: - Model

/// Derived presentation values shared by all Live Activity layouts.
struct ActivityModel {
    let state: PomodoroActivityAttributes.ContentState
    let isStale: Bool

    init(context: ActivityViewContext<PomodoroActivityAttributes>) {
        state = context.state
        isStale = context.isStale
    }

    init(state: PomodoroActivityAttributes.ContentState, isStale: Bool = false) {
        self.state = state
        self.isStale = isStale
    }

    var isFinished: Bool {
        state.status == .running && (isStale || state.endDate <= .now)
    }

    var accent: Color { state.phase.isBreak ? Theme.leaf : Theme.tomato }

    var statusText: String {
        if isFinished {
            return state.phase == .focus ? "Rajče je zralé – čas na pauzu" : "Pauza skončila – další rajče?"
        }
        switch state.status {
        case .running: return state.phase == .focus ? "Rajče zraje…" : "Odpočívej, rajče počká"
        case .paused: return "Pozastaveno"
        case .waiting: return state.phase == .focus ? "Připraveno k zasazení" : "Rajče je zralé – dej si pauzu"
        }
    }
}

// MARK: - Lock Screen

struct LockScreenActivityView: View {
    let context: ActivityViewContext<PomodoroActivityAttributes>

    var body: some View {
        let model = ActivityModel(context: context)

        VStack(spacing: 12) {
            HStack(spacing: 14) {
                TomatoView(color: Theme.tomato)
                    .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 0) {
                    Label(model.state.phase.title, systemImage: model.state.phase.systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(model.accent)
                    CountdownText(model: model)
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(.primary)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 6) {
                    Text(context.attributes.presetName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.tomatoDeep)
                    RoundTomatoes(completed: model.state.completedRounds, total: context.attributes.totalRounds)
                    Text(model.statusText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }

            PhaseProgressBar(model: model)
        }
        .padding(16)
    }
}

// MARK: - Building blocks

struct CountdownText: View {
    let model: ActivityModel

    var body: some View {
        if model.isFinished {
            Text("00:00")
                .monospacedDigit()
        } else if model.state.status == .running {
            Text(timerInterval: model.state.timerRange, countsDown: true)
                .monospacedDigit()
        } else {
            Text(model.state.remainingText)
                .monospacedDigit()
        }
    }
}

struct PhaseProgressBar: View {
    let model: ActivityModel

    var body: some View {
        Group {
            if model.state.status == .running && !model.isFinished {
                ProgressView(timerInterval: model.state.timerRange, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            } else {
                ProgressView(value: model.isFinished ? 1 : model.state.progress)
            }
        }
        .progressViewStyle(.linear)
        .tint(model.accent)
    }
}

struct MinimalProgress: View {
    let model: ActivityModel

    var body: some View {
        if model.state.status == .running && !model.isFinished {
            ProgressView(timerInterval: model.state.timerRange, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                TomatoView(color: Theme.tomato, showsDewDrop: false)
                    .padding(3)
            }
            .progressViewStyle(.circular)
            .tint(model.accent)
        } else {
            TomatoView(color: Theme.tomato, showsDewDrop: false)
                .padding(2)
        }
    }
}

struct RoundTomatoes: View {
    let completed: Int
    let total: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<total, id: \.self) { index in
                TomatoView(color: index < completed ? Theme.tomato : Theme.unripe, showsDewDrop: false)
                    .frame(width: 14, height: 14)
                    .opacity(index < completed ? 1 : 0.4)
            }
        }
    }
}

// MARK: - Previews

extension PomodoroActivityAttributes {
    static let preview = PomodoroActivityAttributes(presetName: "Klasické", totalRounds: 4)
}

extension PomodoroActivityAttributes.ContentState {
    static let focusRunning = Self(
        phase: .focus, status: .running,
        startDate: .now.addingTimeInterval(-600), endDate: .now.addingTimeInterval(900),
        remaining: 900, duration: 1500, completedRounds: 1
    )
    static let breakWaiting = Self(
        phase: .shortBreak, status: .waiting,
        startDate: .now, endDate: .now.addingTimeInterval(300),
        remaining: 300, duration: 300, completedRounds: 2
    )
}

#Preview("Zamčená obrazovka", as: .content, using: PomodoroActivityAttributes.preview) {
    PomodoroLiveActivity()
} contentStates: {
    PomodoroActivityAttributes.ContentState.focusRunning
    PomodoroActivityAttributes.ContentState.breakWaiting
}

#Preview("Dynamic Island", as: .dynamicIsland(.expanded), using: PomodoroActivityAttributes.preview) {
    PomodoroLiveActivity()
} contentStates: {
    PomodoroActivityAttributes.ContentState.focusRunning
}
