import SwiftUI

/// Icon + title on the left, value on the right – used as a Stepper label.
struct StepperLabel: View {
    let title: String
    let systemImage: String
    var tint: Color = .accentColor
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
                .frame(width: 24)
            Text(title)
            Spacer(minLength: 8)
            Text(value)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .animation(.snappy, value: value)
        }
    }
}

struct DurationStepperRow: View {
    let title: String
    let systemImage: String
    let tint: Color
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int

    var body: some View {
        Stepper(value: $value, in: range, step: step) {
            StepperLabel(title: title, systemImage: systemImage, tint: tint, value: "\(value) min")
        }
    }
}
