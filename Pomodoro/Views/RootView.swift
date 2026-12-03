import SwiftUI

enum AppTab: Hashable {
    case timer, garden, harvest, varieties, settings
}

struct RootView: View {
    let container: AppContainer

    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab = .timer

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Časovač", systemImage: "timer", value: AppTab.timer) {
                TimerScreen(viewModel: container.timerViewModel)
            }
            Tab("Zahrada", systemImage: "camera.macro", value: AppTab.garden) {
                GardenScreen(viewModel: container.gardenViewModel)
            }
            Tab("Sklizeň", systemImage: "basket.fill", value: AppTab.harvest) {
                StatsScreen(viewModel: container.statsViewModel)
            }
            Tab("Odrůdy", systemImage: "leaf.fill", value: AppTab.varieties) {
                PresetsScreen(viewModel: container.presetsViewModel)
            }
            Tab("Nastavení", systemImage: "gearshape.fill", value: AppTab.settings) {
                SettingsScreen(viewModel: container.settingsViewModel)
            }
        }
        .tint(Theme.tomato)
        .fontDesign(.rounded)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                container.timerViewModel.reconcile()
            }
        }
        .task {
            await container.settingsViewModel.requestNotificationsIfNeeded()
        }
    }
}

#Preview {
    RootView(container: .preview)
}
