import SwiftUI

struct PresetsScreen: View {
    @Bindable var viewModel: PresetsViewModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(viewModel.builtIns) { preset in
                        PresetRow(preset: preset, isSelected: viewModel.isSelected(preset)) {
                            viewModel.select(preset)
                        }
                        .contextMenu {
                            Button("Vypěstovat vlastní kopii", systemImage: "plus.square.on.square") {
                                viewModel.duplicate(preset)
                            }
                        }
                    }
                } header: {
                    Text("Klasické odrůdy")
                }

                Section {
                    if viewModel.customs.isEmpty {
                        Button {
                            viewModel.createNew()
                        } label: {
                            Label("Vypěstovat vlastní odrůdu", systemImage: "plus.circle.fill")
                                .foregroundStyle(Theme.leafDeep)
                        }
                    } else {
                        ForEach(viewModel.customs) { preset in
                            PresetRow(preset: preset, isSelected: viewModel.isSelected(preset)) {
                                viewModel.select(preset)
                            }
                            .swipeActions(edge: .leading) {
                                Button("Upravit", systemImage: "pencil") { viewModel.edit(preset) }
                                    .tint(Theme.leaf)
                            }
                            .contextMenu {
                                Button("Upravit", systemImage: "pencil") { viewModel.edit(preset) }
                                Button("Duplikovat", systemImage: "plus.square.on.square") { viewModel.duplicate(preset) }
                                Button("Smazat", systemImage: "trash", role: .destructive) { viewModel.delete(preset) }
                            }
                        }
                        .onDelete(perform: viewModel.deleteCustom)
                    }
                } header: {
                    Text("Moje odrůdy")
                } footer: {
                    Text("Výběr jiné odrůdy vynuluje rozběhnutý časovač.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(PhaseBackground(tint: Theme.tomato))
            .navigationTitle("Odrůdy")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Nová odrůda", systemImage: "plus") { viewModel.createNew() }
                }
            }
            .sheet(item: $viewModel.draft) { draft in
                PresetEditorView(
                    draft: draft,
                    onSave: viewModel.save,
                    onCancel: viewModel.cancelEditing
                )
                .presentationDetents([.large])
            }
        }
    }
}

struct PresetRow: View {
    let preset: TimerPreset
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                TomatoView(color: isSelected ? Theme.tomato : Theme.ripeColor(0.7))
                    .frame(width: 46 * preset.fruitScale, height: 46 * preset.fruitScale)
                    .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 3) {
                    Text(preset.name)
                        .font(.headline)
                    if !preset.tagline.isEmpty {
                        Text(preset.tagline)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text("\(Image(systemName: "brain.head.profile")) \(preset.focusMinutes)  \(Image(systemName: "cup.and.saucer.fill")) \(preset.shortBreakMinutes)  \(Image(systemName: "sun.max.fill")) \(preset.longBreakMinutes) min  ·  \(CzechPlural.rounds(preset.roundsUntilLongBreak))")
                        .font(.caption)
                        .foregroundStyle(Theme.tomatoDeep.opacity(0.8))
                }

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? Theme.leaf : Color.secondary.opacity(0.4))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    PresetsScreen(viewModel: AppContainer.preview.presetsViewModel)
}
