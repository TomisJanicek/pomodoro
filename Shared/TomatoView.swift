import SwiftUI

/// Hand-crafted, resolution-independent tomato illustration.
/// Large sizes get extra detail (grooves, dew drop, rim light);
/// small sizes stay clean so they read well as icons.
struct TomatoView: View {
    var color: Color = Theme.tomato
    var showsDewDrop: Bool = true

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let isDetailed = side >= 44

            ZStack {
                if isDetailed {
                    Ellipse()
                        .fill(.black.opacity(0.16))
                        .frame(width: side * 0.62, height: side * 0.06)
                        .blur(radius: side * 0.02)
                        .position(x: side * 0.5, y: side * 0.955)
                }

                TomatoBody(color: color, side: side, isDetailed: isDetailed, showsDewDrop: showsDewDrop)
                    .frame(width: side * 0.9, height: side * 0.76)
                    .position(x: side * 0.5, y: side * 0.57)

                Calyx(side: side, isDetailed: isDetailed)
                    .position(x: side * 0.5, y: side * 0.235)

                Stem(side: side)
                    .frame(width: side * 0.075, height: side * 0.15)
                    .rotationEffect(.degrees(8))
                    .position(x: side * 0.515, y: side * 0.155)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

// MARK: - Body

private struct TomatoBody: View {
    let color: Color
    let side: CGFloat
    let isDetailed: Bool
    let showsDewDrop: Bool

    var body: some View {
        GeometryReader { geometry in
            let w = geometry.size.width
            let h = geometry.size.height
            let shape = TomatoBodyShape()
            let shade = color.mix(with: .black, by: 0.45)

            ZStack {
                shape.fill(
                    RadialGradient(
                        colors: [color.mix(with: .white, by: 0.32), color, shade],
                        center: UnitPoint(x: 0.36, y: 0.32),
                        startRadius: 0,
                        endRadius: w * 0.82
                    )
                )

                if isDetailed {
                    TomatoSeamsShape()
                        .stroke(
                            LinearGradient(
                                colors: [shade.opacity(0.26), shade.opacity(0.1), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: side * 0.04
                        )
                        .blur(radius: side * 0.024)

                    // Shoulder shade around the stem
                    Ellipse()
                        .fill(shade.opacity(0.45))
                        .frame(width: w * 0.5, height: h * 0.2)
                        .blur(radius: side * 0.04)
                        .position(x: w * 0.5, y: h * 0.06)

                    // Warm light bounced from the table
                    shape
                        .stroke(
                            LinearGradient(
                                colors: [.clear, .clear, color.mix(with: .yellow, by: 0.35).opacity(0.55)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: side * 0.05
                        )
                        .blur(radius: side * 0.02)
                }

                // Edge vignette for volume
                shape
                    .stroke(shade.opacity(0.5), lineWidth: side * 0.06)
                    .blur(radius: side * 0.035)
            }
            .clipShape(shape)
            .overlay {
                // Glossy window-like highlight
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.85), .white.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: w * 0.3, height: h * 0.14)
                    .rotationEffect(.degrees(-30))
                    .blur(radius: side * 0.006)
                    .position(x: w * 0.3, y: h * 0.27)

                Circle()
                    .fill(.white.opacity(0.85))
                    .frame(width: side * 0.03, height: side * 0.03)
                    .blur(radius: side * 0.003)
                    .position(x: w * 0.19, y: h * 0.43)

                if isDetailed && showsDewDrop {
                    DewDrop(color: color, size: side * 0.052)
                        .position(x: w * 0.8, y: h * 0.74)
                }
            }
        }
    }
}

private struct DewDrop: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            DropShape()
                .fill(
                    LinearGradient(
                        colors: [color.mix(with: .black, by: 0.2).opacity(0.85), color.mix(with: .white, by: 0.55).opacity(0.85)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            DropShape()
                .stroke(.white.opacity(0.55), lineWidth: size * 0.07)
            Circle()
                .fill(.white.opacity(0.95))
                .frame(width: size * 0.26, height: size * 0.26)
                .offset(x: -size * 0.14, y: size * 0.05)
        }
        .frame(width: size, height: size * 1.35)
        .shadow(color: .black.opacity(0.18), radius: size * 0.12, x: size * 0.05, y: size * 0.1)
    }
}

// MARK: - Calyx & stem

private struct Calyx: View {
    let side: CGFloat
    let isDetailed: Bool

    /// Angle (degrees), relative length and curl of each sepal – irregular on purpose.
    private let sepals: [(angle: Double, length: Double, curl: Double)] = [
        (-168, 0.95, 0.30), (-112, 0.72, -0.20), (-58, 0.88, 0.25),
        (2, 1.0, -0.28), (58, 0.9, 0.22), (118, 1.0, -0.25)
    ]

    var body: some View {
        ZStack {
            ForEach(sepals.indices, id: \.self) { index in
                let sepal = sepals[index]
                let length = side * 0.27 * sepal.length
                let thickness = side * 0.085

                ZStack {
                    LeafShape(curl: sepal.curl)
                        .fill(
                            LinearGradient(
                                colors: [Theme.leafDeep, Theme.leaf, Theme.leaf.mix(with: .white, by: 0.15)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    if isDetailed {
                        LeafMidribShape(curl: sepal.curl)
                            .stroke(.white.opacity(0.28), lineWidth: thickness * 0.08)
                    }
                }
                .frame(width: length, height: thickness)
                .frame(width: length * 2, alignment: .trailing)
                .rotationEffect(.degrees(sepal.angle))
            }

            Circle()
                .fill(Theme.leafDeep)
                .frame(width: side * 0.09, height: side * 0.09)
        }
        .scaleEffect(x: 1, y: 0.42)
        .shadow(color: .black.opacity(isDetailed ? 0.3 : 0.15), radius: side * 0.012, y: side * 0.018)
    }
}

private struct Stem: View {
    let side: CGFloat

    var body: some View {
        StemShape()
            .fill(
                LinearGradient(
                    colors: [Theme.leaf.mix(with: .white, by: 0.2), Theme.leafDeep],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .overlay(alignment: .top) {
                Ellipse()
                    .fill(Theme.leaf.mix(with: .yellow, by: 0.3))
                    .frame(width: side * 0.04, height: side * 0.016)
                    .offset(x: -side * 0.003, y: side * 0.003)
            }
    }
}

#Preview {
    VStack(spacing: 24) {
        TomatoView(color: Theme.tomato).frame(width: 260)
        HStack(spacing: 16) {
            TomatoView(color: Theme.ripeColor(0)).frame(width: 90)
            TomatoView(color: Theme.ripeColor(0.5)).frame(width: 90)
            TomatoView(color: Theme.ripeColor(1)).frame(width: 90)
            TomatoView().frame(width: 28)
        }
    }
    .padding()
    .background(Theme.background)
}
