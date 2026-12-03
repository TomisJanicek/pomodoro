import SwiftUI

/// The hero element – a ripening tomato surrounded by a progress ring.
struct TomatoTimerView: View {
    let progress: Double
    let tomatoColor: Color
    let ringColor: Color
    let timeText: String
    let caption: String
    let isRunning: Bool

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let lineWidth = side * 0.045

            ZStack {
                Circle()
                    .stroke(ringColor.opacity(0.14), lineWidth: lineWidth)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        AngularGradient(
                            colors: [ringColor.opacity(0.55), ringColor],
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(360 * max(progress, 0.01))
                        ),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.3), value: progress)

                TomatoView(color: tomatoColor)
                    .padding(side * 0.1)
                    .scaleEffect(isRunning ? 1 : 0.95)
                    .shadow(color: tomatoColor.opacity(0.35), radius: side * 0.06, y: side * 0.03)
                    .animation(.spring(duration: 0.6, bounce: 0.45), value: isRunning)
                    .animation(.easeInOut(duration: 0.8), value: tomatoColor)

                VStack(spacing: side * 0.005) {
                    Text(timeText)
                        .font(.system(size: side * 0.17, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: timeText)
                    Text(caption.uppercased())
                        .font(.system(size: side * 0.042, weight: .bold, design: .rounded))
                        .tracking(1.5)
                        .opacity(0.9)
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.28), radius: 4, y: 2)
                .offset(y: side * 0.07)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Zbývá \(timeText)")
        .accessibilityValue("\(Int(progress * 100)) procent")
    }

}

#Preview {
    TomatoTimerView(
        progress: 0.4,
        tomatoColor: Theme.ripeColor(0.4),
        ringColor: Theme.tomato,
        timeText: "14:59",
        caption: "rajče zraje",
        isRunning: true
    )
    .padding(40)
}
