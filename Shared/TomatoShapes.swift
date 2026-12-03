import SwiftUI

/// Squat, softly ribbed tomato body with a dimple where the stem sits.
nonisolated struct TomatoBodyShape: Shape {
    var ribs: Double = 5
    var ribDepth: Double = 0.022
    var dimpleDepth: Double = 0.11

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let rx = rect.width / 2
        let ry = rect.height / 2
        let top = 1.5 * Double.pi
        let steps = 240
        var path = Path()

        for step in 0...steps {
            let t = Double(step) / Double(steps) * 2 * .pi
            let rib = 1 - ribDepth * (1 - cos(ribs * (t - top))) / 2
            let distance = (t - top) / 0.42
            let dimple = 1 - dimpleDepth * exp(-distance * distance)
            let radius = rib * dimple
            let s = sin(t)
            // Slightly flatter, boxier bottom – a tomato sitting on the table.
            let y = s >= 0 ? pow(s, 0.9) : s
            let point = CGPoint(
                x: center.x + rx * radius * cos(t),
                y: center.y + ry * radius * y
            )
            if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

/// Soft meridian grooves running from the stem down the body.
nonisolated struct TomatoSeamsShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for k in [-0.6, -0.2, 0.2, 0.6] {
            path.move(to: CGPoint(x: rect.midX + k * 0.1 * rect.width, y: rect.minY + 0.1 * rect.height))
            path.addQuadCurve(
                to: CGPoint(x: rect.midX + k * 0.42 * rect.width, y: rect.maxY - 0.06 * rect.height),
                control: CGPoint(x: rect.midX + k * 0.95 * rect.width, y: rect.midY - 0.05 * rect.height)
            )
        }
        return path
    }
}

/// A single pointed sepal/leaf. Base on the left edge, tip on the right,
/// `curl` bends the tip up (positive) or down (negative).
nonisolated struct LeafShape: Shape {
    var curl: Double = 0.2

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let tip = CGPoint(x: rect.maxX, y: rect.midY - curl * h)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addCurve(
            to: tip,
            control1: CGPoint(x: rect.minX + 0.25 * w, y: rect.minY - 0.15 * h),
            control2: CGPoint(x: rect.minX + 0.7 * w, y: rect.minY + 0.1 * h - curl * h)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.midY),
            control1: CGPoint(x: rect.minX + 0.75 * w, y: rect.maxY - curl * h * 0.5),
            control2: CGPoint(x: rect.minX + 0.3 * w, y: rect.maxY + 0.1 * h)
        )
        path.closeSubpath()
        return path
    }
}

/// Midrib line of a leaf.
nonisolated struct LeafMidribShape: Shape {
    var curl: Double = 0.2

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 0.05 * rect.width, y: rect.midY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - 0.12 * rect.width, y: rect.midY - curl * rect.height * 0.85),
            control: CGPoint(x: rect.midX, y: rect.midY + 0.05 * rect.height)
        )
        return path
    }
}

/// Short, tapered stem bending slightly to the left.
nonisolated struct StemShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: rect.minX + x * w, y: rect.minY + y * h) }

        var path = Path()
        path.move(to: p(0.1, 1))
        path.addCurve(to: p(0.22, 0.08), control1: p(0.38, 0.7), control2: p(0.05, 0.35))
        path.addQuadCurve(to: p(0.72, 0.1), control: p(0.46, -0.08))
        path.addCurve(to: p(0.95, 1), control1: p(0.5, 0.38), control2: p(0.78, 0.68))
        path.closeSubpath()
        return path
    }
}

/// Teardrop for the dew drop.
nonisolated struct DropShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.width / 2
        let center = CGPoint(x: rect.midX, y: rect.maxY - radius)
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: center.y),
            control1: CGPoint(x: rect.midX + 0.12 * rect.width, y: rect.minY + 0.2 * rect.height),
            control2: CGPoint(x: rect.maxX, y: center.y - 0.3 * rect.height)
        )
        path.addArc(center: center, radius: radius, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.minX, y: center.y - 0.3 * rect.height),
            control2: CGPoint(x: rect.midX - 0.12 * rect.width, y: rect.minY + 0.2 * rect.height)
        )
        path.closeSubpath()
        return path
    }
}
