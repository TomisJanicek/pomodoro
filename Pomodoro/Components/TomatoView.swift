import SwiftUI

/// Reusable, resolution-independent tomato illustration.
struct TomatoView: View {
    var color: Color = Theme.tomato

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)

            ZStack {
                TomatoShape()
                    .fill(
                        RadialGradient(
                            colors: [
                                color.mix(with: .white, by: 0.28),
                                color,
                                color.mix(with: .black, by: 0.28)
                            ],
                            center: UnitPoint(x: 0.35, y: 0.32),
                            startRadius: 0,
                            endRadius: side * 0.72
                        )
                    )
                    .frame(width: side, height: side * 0.88)
                    .offset(y: side * 0.06)

                // Glossy highlight
                Ellipse()
                    .fill(.white.opacity(0.38))
                    .frame(width: side * 0.2, height: side * 0.1)
                    .rotationEffect(.degrees(-32))
                    .offset(x: -side * 0.22, y: -side * 0.1)
                    .blur(radius: side * 0.012)

                CalyxShape()
                    .fill(
                        LinearGradient(
                            colors: [Theme.leaf, Theme.leafDeep],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: side * 0.54, height: side * 0.24)
                    .offset(y: -side * 0.33)

                Capsule()
                    .fill(Theme.leafDeep)
                    .frame(width: side * 0.05, height: side * 0.13)
                    .rotationEffect(.degrees(14))
                    .offset(x: side * 0.015, y: -side * 0.42)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 20) {
        TomatoView(color: Theme.ripeColor(0)).frame(width: 90)
        TomatoView(color: Theme.ripeColor(0.5)).frame(width: 90)
        TomatoView(color: Theme.ripeColor(1)).frame(width: 90)
    }
    .padding()
}
