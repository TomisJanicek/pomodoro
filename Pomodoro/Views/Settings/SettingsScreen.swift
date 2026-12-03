import SwiftUI
import UIKit

struct SettingsScreen: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $viewModel.autoStartBreaks) {
                        Label("Automaticky spouštět pauzy", systemImage: "cup.and.saucer.fill")
                    }
                    Toggle(isOn: $viewModel.autoStartFocus) {
                        Label("Automaticky spouštět soustředění", systemImage: "brain.head.profile")
                    }
                } header: {
                    Text("Automatika")
                }

                Section {
                    Stepper(value: $viewModel.dailyGoal, in: 1...24) {
                        StepperLabel(
                            title: "Denní cíl",
                            systemImage: "target",
                            tint: Theme.tomato,
                            value: CzechPlural.tomatoes(viewModel.dailyGoal)
                        )
                    }
                } header: {
                    Text("Cíl")
                } footer: {
                    Text("Kolik rajčat chceš denně sklidit.")
                }

                Section("Zpětná vazba") {
                    Toggle(isOn: $viewModel.soundEnabled) {
                        Label("Zvuk na konci fáze", systemImage: "bell.fill")
                    }
                    Toggle(isOn: $viewModel.hapticsEnabled) {
                        Label("Vibrace", systemImage: "iphone.radiowaves.left.and.right")
                    }
                }

                Section {
                    LabeledContent {
                        Text(viewModel.notificationStatusText)
                    } label: {
                        Label("Oznámení", systemImage: "app.badge.fill")
                    }
                    switch viewModel.notificationPermission {
                    case .unknown:
                        Button("Povolit oznámení") {
                            Task { await viewModel.requestNotifications() }
                        }
                    case .denied:
                        Button("Otevřít Nastavení systému") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                    case .granted:
                        EmptyView()
                    }
                } footer: {
                    Text("Dáme ti vědět, až rajče dozraje, i když je aplikace na pozadí.")
                }

                Section {
                    Button(role: .destructive) {
                        viewModel.isResetConfirmationPresented = true
                    } label: {
                        Label("Vymazat historii sklizně", systemImage: "trash")
                    }
                    .disabled(viewModel.harvestCount == 0)
                }

                Section {
                    AboutTomatoView()
                        .listRowBackground(Color.clear)
                }
            }
            .tint(Theme.leaf)
            .scrollContentBackground(.hidden)
            .background(PhaseBackground(tint: Theme.leaf))
            .navigationTitle("Nastavení")
            .task { await viewModel.refreshPermission() }
            .confirmationDialog(
                "Opravdu vymazat celou historii?",
                isPresented: $viewModel.isResetConfirmationPresented,
                titleVisibility: .visible
            ) {
                Button("Vymazat \(CzechPlural.tomatoes(viewModel.harvestCount))", role: .destructive) {
                    viewModel.resetHistory()
                }
            } message: {
                Text("Tuto akci nelze vrátit.")
            }
        }
    }
}

private struct AboutTomatoView: View {
    var body: some View {
        VStack(spacing: 10) {
            TomatoView()
                .frame(width: 56, height: 56)
            Text("Proč rajče?")
                .font(.headline)
            Text("Pomodoro je italsky rajče. Francesco Cirillo techniku pojmenoval podle kuchyňské minutky ve tvaru rajčete, se kterou ji jako student vymyslel.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

#Preview {
    SettingsScreen(viewModel: AppContainer.preview.settingsViewModel)
}
