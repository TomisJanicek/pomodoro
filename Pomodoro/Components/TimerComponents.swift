import SwiftUI

// MARK: - Phase badge

struct PhaseBadge: View {
    let phase: PomodoroPhase
    let tint: Color

    var body: some View {
        Label(phase.title, systemImage: phase.systemImage)
            .font(.headline)
            .foregroundStyle(tint)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .glassEffect(.regular.tint(tint.opacity(0.18)), in: .capsule)
            .contentTransition(.symbolEffect(.replace))
            .animation(.smooth, value: phase)
    }
}

// MARK: - Rounds

/// Row of small tomatoes – ripe ones are finished rounds.
struct RoundIndicatorView: View {
    let completed: Int
    let total: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<total, id: \.self) { index in
                let isDone = index < completed
                TomatoView(color: isDone ? Theme.tomato : Theme.unripe)
                    .frame(width: 28, height: 28)
                    .opacity(isDone ? 1 : 0.32)
                    .scaleEffect(isDone ? 1 : 0.82)
                    .animation(.spring(duration: 0.5, bounce: 0.55).delay(Double(index) * 0.04), value: completed)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dokončeno \(completed) z \(total) kol")
    }
}

// MARK: - Controls

struct CircleIconButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .frame(width: 34, height: 34)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .accessibilityLabel(label)
    }
}

struct TimerControlBar: View {
    let isRunning: Bool
    let tint: Color
    let canReset: Bool
    let onReset: () -> Void
    let onToggle: () -> Void
    let onSkip: () -> Void

    var body: some View {
        HStack(spacing: 30) {
            CircleIconButton(systemImage: "arrow.counterclockwise", label: "Resetovat", action: onReset)
                .disabled(!canReset)

            Button(action: onToggle) {
                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 34, weight: .bold))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 72, height: 72)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .tint(tint)
            .accessibilityLabel(isRunning ? "Pozastavit" : "Spustit")

            CircleIconButton(systemImage: "forward.end.fill", label: "Přeskočit fázi", action: onSkip)
        }
    }
}

// MARK: - Preset picker

struct PresetChip: View {
    let preset: TimerPreset
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                TomatoView(color: isSelected ? Theme.tomato : Theme.ripeColor(0.15))
                    .frame(width: 20, height: 20)
                VStack(alignment: .leading, spacing: 0) {
                    Text(preset.name)
                        .font(.subheadline.weight(.semibold))
                    Text("\(preset.focusMinutes) / \(preset.shortBreakMinutes) min")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(isSelected ? Theme.tomatoDeep : .primary)
            .padding(.leading, 10)
            .padding(.trailing, 14)
            .padding(.vertical, 8)
            .background {
                Capsule().fill(isSelected ? Theme.tomato.opacity(0.14) : Theme.card)
            }
            .overlay {
                Capsule().strokeBorder(
                    isSelected ? Theme.tomato : Color.primary.opacity(0.06),
                    lineWidth: isSelected ? 1.5 : 1
                )
            }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct PresetPickerBar: View {
    let presets: [TimerPreset]
    let selectedID: UUID
    let onSelect: (TimerPreset) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(presets) { preset in
                    PresetChip(preset: preset, isSelected: preset.id == selectedID) {
                        onSelect(preset)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: selectedID)
    }
}

// MARK: - Background

struct PhaseBackground: View {
    let tint: Color

    var body: some View {
        ZStack {
            Theme.background
            LinearGradient(
                colors: [tint.opacity(0.2), tint.opacity(0.04), .clear],
                startPoint: .top,
                endPoint: .center
            )
            RadialGradient(
                colors: [Theme.leaf.opacity(0.12), .clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.8), value: tint)
    }
}
