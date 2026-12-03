import SwiftUI

struct PresetEditorView: View {
    @State private var draft: PresetDraft
    let onSave: (PresetDraft) -> Void
    let onCancel: () -> Void

    init(draft: PresetDraft, onSave: @escaping (PresetDraft) -> Void, onCancel: @escaping () -> Void) {
        _draft = State(initialValue: draft)
        self.onSave = onSave
        self.onCancel = onCancel
    }

    private var preview: TimerPreset { draft.makePreset() }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 8) {
                        TomatoView()
                            .frame(width: 110 * preview.fruitScale, height: 110 * preview.fruitScale)
                            .frame(height: 110)
                            .animation(.spring(bounce: 0.5), value: draft.focusMinutes)
                        Text("Celý cyklus ≈ \(DurationText.minutes(preview.cycleMinutes))")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .contentTransition(.numericText())
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                Section("Název") {
                    TextField("Např. Rajče ze zahrádky", text: $draft.name)
                    TextField("Krátký popis (nepovinné)", text: $draft.tagline)
                }

                Section {
                    DurationStepperRow(
                        title: "Soustředění", systemImage: "brain.head.profile", tint: Theme.tomato,
                        value: $draft.focusMinutes, range: 5...180, step: 5
                    )
                    DurationStepperRow(
                        title: "Krátká pauza", systemImage: "cup.and.saucer.fill", tint: Theme.leaf,
                        value: $draft.shortBreakMinutes, range: 1...30, step: 1
                    )
                    DurationStepperRow(
                        title: "Dlouhá pauza", systemImage: "sun.max.fill", tint: Theme.orange,
                        value: $draft.longBreakMinutes, range: 5...60, step: 5
                    )
                } header: {
                    Text("Časy")
                }

                Section {
                    Stepper(value: $draft.rounds, in: 1...10) {
                        StepperLabel(
                            title: "Do dlouhé pauzy",
                            systemImage: "repeat",
                            tint: Theme.tomatoDeep,
                            value: CzechPlural.rounds(draft.rounds)
                        )
                    }
                } footer: {
                    Text("Po tolika rajčatech si dopřeješ dlouhou pauzu.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(draft.isNew ? "Nová odrůda" : "Upravit odrůdu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit", role: .cancel, action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit", systemImage: "checkmark") { onSave(draft) }
                        .disabled(!draft.isValid)
                        .tint(Theme.tomato)
                }
            }
        }
    }
}

#Preview {
    PresetEditorView(draft: .blank(), onSave: { _ in }, onCancel: {})
}
