import SwiftUI

struct TimerScreen: View {
    @Bindable var viewModel: TimerViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PresetPickerBar(
                    presets: viewModel.presets,
                    selectedID: viewModel.preset.id,
                    onSelect: viewModel.requestPresetChange
                )
                .padding(.top, 8)

                TopicMenu(
                    topics: viewModel.topics,
                    selected: viewModel.selectedTopic,
                    tomatoCount: viewModel.gardenTomatoCount,
                    onSelect: viewModel.selectTopic,
                    onCreate: viewModel.newTopic
                )
                .padding(.top, 10)

                Spacer(minLength: 12)

                PhaseBadge(phase: viewModel.phase, tint: viewModel.accentColor)

                TomatoTimerView(
                    progress: viewModel.progress,
                    tomatoColor: viewModel.tomatoColor,
                    ringColor: viewModel.accentColor,
                    timeText: viewModel.timeText,
                    caption: viewModel.caption,
                    isRunning: viewModel.isRunning
                )
                .frame(maxWidth: 340)
                .padding(.horizontal, 28)
                .padding(.vertical, 16)

                VStack(spacing: 8) {
                    RoundIndicatorView(completed: viewModel.completedRounds, total: viewModel.roundsTotal)
                    Text(viewModel.roundsText)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }

                Spacer(minLength: 12)

                TimerControlBar(
                    isRunning: viewModel.isRunning,
                    tint: viewModel.accentColor,
                    canReset: viewModel.canReset,
                    onReset: viewModel.reset,
                    onToggle: viewModel.toggle,
                    onSkip: viewModel.skip
                )
                .padding(.bottom, 24)
            }
            .background(PhaseBackground(tint: viewModel.accentColor))
            .navigationTitle("Rajčátko")
            .navigationBarTitleDisplayMode(.inline)
            .animation(.smooth, value: viewModel.phase)
            .sensoryFeedback(trigger: viewModel.completionCount) { _, _ in
                viewModel.hapticsEnabled ? .success : nil
            }
            .sensoryFeedback(trigger: viewModel.isRunning) { _, _ in
                viewModel.hapticsEnabled ? .impact(weight: .medium) : nil
            }
            .sheet(item: $viewModel.topicDraft) { draft in
                TopicEditorView(
                    draft: draft,
                    onSave: { viewModel.saveTopic($0) },
                    onCancel: { viewModel.topicDraft = nil }
                )
            }
            .sheet(item: $viewModel.celebratedBadge, onDismiss: viewModel.dismissCelebration) { badge in
                BadgeCelebrationView(badge: badge) { viewModel.celebratedBadge = nil }
            }
            .confirmationDialog(
                "Změnit odrůdu?",
                isPresented: Binding(
                    get: { viewModel.pendingPreset != nil },
                    set: { if !$0 { viewModel.pendingPreset = nil } }
                ),
                titleVisibility: .visible,
                presenting: viewModel.pendingPreset
            ) { preset in
                Button("Přepnout na \(preset.name)", role: .destructive) {
                    viewModel.confirmPresetChange()
                }
                Button("Pokračovat v rozdělaném", role: .cancel) {}
            } message: { _ in
                Text("Rozpracované rajče i počítání kol se vynuluje.")
            }
        }
    }
}

#Preview {
    TimerScreen(viewModel: AppContainer.preview.timerViewModel)
}
