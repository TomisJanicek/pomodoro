import SwiftUI

struct GardenScreen: View {
    @Bindable var viewModel: GardenViewModel

    private let badgeColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    topicFilter

                    if viewModel.unassignedCount > 0, viewModel.filterTopic == nil {
                        UnassignedHarvestCard(
                            count: viewModel.unassignedCount,
                            topics: viewModel.topics,
                            onTransplant: viewModel.requestTransplant,
                            onCreateTopic: viewModel.newTopic
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    GardenStageCard(
                        stage: viewModel.stage,
                        streak: viewModel.streak,
                        longestStreak: viewModel.longestStreak,
                        progress: viewModel.stageProgress,
                        hint: viewModel.stageHint
                    )

                    bed

                    badges
                }
                .padding()
            }
            .background(PhaseBackground(tint: Theme.leaf))
            .navigationTitle("Zahrada")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Nový záhon", systemImage: "plus", action: viewModel.newTopic)
                }
            }
            .sheet(item: $viewModel.topicDraft) { draft in
                TopicEditorView(
                    draft: draft,
                    onSave: { viewModel.saveTopic($0) },
                    onCancel: { viewModel.topicDraft = nil }
                )
            }
            .animation(.smooth, value: viewModel.unassignedCount)
            .confirmationDialog(
                "Přesadit rajčata?",
                isPresented: Binding(
                    get: { viewModel.transplantTarget != nil },
                    set: { if !$0 { viewModel.transplantTarget = nil } }
                ),
                titleVisibility: .visible,
                presenting: viewModel.transplantTarget
            ) { topic in
                Button("Přesadit do \(topic.name)", action: viewModel.confirmTransplant)
            } message: { topic in
                Text("\(CzechPlural.tomatoes(viewModel.unassignedCount)) bez záhonu se přesadí do záhonu \(topic.name). Jednotlivá rajčata přesuneš podržením v záložce Sklizeň.")
            }
            .confirmationDialog(
                "Zrušit záhon?",
                isPresented: Binding(
                    get: { viewModel.topicPendingDeletion != nil },
                    set: { if !$0 { viewModel.topicPendingDeletion = nil } }
                ),
                titleVisibility: .visible,
                presenting: viewModel.topicPendingDeletion
            ) { topic in
                Button("Zrušit záhon \(topic.name)", role: .destructive, action: viewModel.confirmDelete)
            } message: { _ in
                Text("Rajčata z něj zůstanou v celé zahradě, jen už nebudou mít cedulku.")
            }
        }
    }

    // MARK: - Sections

    private var topicFilter: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                TopicChip(
                    title: "Celá zahrada",
                    symbol: "square.grid.3x3.fill",
                    count: nil,
                    isSelected: viewModel.filterTopic == nil
                ) {
                    viewModel.filterTopicID = nil
                }
                ForEach(viewModel.topics) { topic in
                    TopicChip(
                        title: topic.name,
                        symbol: topic.symbol,
                        count: viewModel.plantCount(for: topic),
                        isSelected: viewModel.filterTopic?.id == topic.id
                    ) {
                        viewModel.filterTopicID = topic.id
                    }
                    .contextMenu {
                        Button("Upravit", systemImage: "pencil") { viewModel.edit(topic) }
                        Button("Zrušit záhon", systemImage: "trash", role: .destructive) {
                            viewModel.requestDelete(topic)
                        }
                    }
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 2)
        }
        .scrollIndicators(.hidden)
        .animation(.smooth, value: viewModel.filterTopicID)
    }

    private var bed: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(viewModel.title, systemImage: viewModel.filterTopic?.symbol ?? "camera.macro")
                    .font(.headline)
                    .foregroundStyle(Theme.leafDeep)
                Spacer()
                Text(CzechPlural.tomatoes(viewModel.plantCount))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.tomato)
                    .contentTransition(.numericText())
            }

            if viewModel.plantCount == 0 {
                emptyBed
            } else {
                GardenBedView(
                    plants: viewModel.visiblePlants,
                    stage: viewModel.stage,
                    hiddenCount: viewModel.hiddenPlantCount
                )
                .padding(.bottom, 6)
            }
        }
        .card()
    }

    private var emptyBed: some View {
        VStack(spacing: 10) {
            PlantView(stage: .sprouting, seed: 0.5)
                .frame(width: 60, height: 70)
            Text("Záhonek je zatím prázdný")
                .font(.headline)
            Text(viewModel.filterTopic == nil
                 ? "Každé sklizené rajče sem zasadí jednu rostlinku. Čím delší série dní, tím víc rostou."
                 : "Na časovači vyber tenhle záhon a další rajče vyroste tady.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var badges: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Odznaky", systemImage: "rosette")
                    .font(.headline)
                    .foregroundStyle(Theme.tomatoDeep)
                Spacer()
                Text("\(viewModel.unlockedBadgeCount) z \(viewModel.badges.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: badgeColumns, spacing: 18) {
                ForEach(viewModel.badges) { status in
                    BadgeMedal(status: status)
                }
            }
        }
        .card()
    }
}

#Preview {
    GardenScreen(viewModel: AppContainer.preview.gardenViewModel)
}
