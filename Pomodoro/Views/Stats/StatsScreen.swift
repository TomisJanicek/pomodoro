import SwiftUI

struct StatsScreen: View {
    let viewModel: StatsViewModel

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TodayHarvestCard(
                        count: viewModel.todayCount,
                        goal: viewModel.dailyGoal,
                        progress: viewModel.goalProgress,
                        headline: viewModel.headline
                    )

                    LazyVGrid(columns: columns, spacing: 14) {
                        StatCard(
                            title: "Dnes soustředění",
                            value: DurationText.minutes(viewModel.todayMinutes),
                            systemImage: "brain.head.profile",
                            tint: Theme.tomato
                        )
                        StatCard(
                            title: "Série v řadě",
                            value: CzechPlural.days(viewModel.streakDays),
                            systemImage: "flame.fill",
                            tint: Theme.orange
                        )
                        StatCard(
                            title: "Celkem sklizeno",
                            value: CzechPlural.tomatoes(viewModel.totalCount),
                            systemImage: "basket.fill",
                            tint: Theme.leaf
                        )
                        StatCard(
                            title: "Celkový čas",
                            value: DurationText.minutes(viewModel.totalMinutes),
                            systemImage: "clock.fill",
                            tint: Theme.leafDeep
                        )
                    }

                    WeeklyHarvestChart(data: viewModel.weeklyHarvest, goal: viewModel.dailyGoal)

                    recentHarvest
                }
                .padding()
            }
            .background(PhaseBackground(tint: Theme.leaf))
            .navigationTitle("Sklizeň")
        }
    }

    @ViewBuilder
    private var recentHarvest: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Poslední úroda", systemImage: "leaf.fill")
                .font(.headline)
                .foregroundStyle(Theme.leafDeep)

            if viewModel.hasHistory {
                ForEach(viewModel.recentSessions) { session in
                    SessionRow(session: session, topicName: viewModel.topicName(for: session))
                        .contentShape(.rect)
                        .contextMenu {
                            Picker("Záhon", selection: Binding(
                                get: { viewModel.topicID(of: session) },
                                set: { viewModel.move(session, to: $0) }
                            )) {
                                Label("Bez záhonu", systemImage: "circle.dashed").tag(UUID?.none)
                                ForEach(viewModel.topics) { topic in
                                    Label(topic.name, systemImage: topic.symbol).tag(Optional(topic.id))
                                }
                            }
                        }
                    if session.id != viewModel.recentSessions.last?.id {
                        Divider()
                    }
                }
            } else {
                VStack(spacing: 10) {
                    TomatoView(color: Theme.unripe)
                        .frame(width: 64, height: 64)
                    Text("Zatím žádná úroda")
                        .font(.headline)
                    Text("Dokonči první pomodoro a sklidíš své první rajče.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
        }
        .card()
    }
}

#Preview {
    StatsScreen(viewModel: AppContainer.preview.statsViewModel)
}
