import SwiftUI

/// Slightly lobed, squat tomato body with a dimple at the top.
nonisolated struct TomatoShape: Shape {
    var lobes: Double = 5
    var lobeDepth: Double = 0.035

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let rx = rect.width / 2
        let ry = rect.height / 2
        let steps = 180
        var path = Path()

        for step in 0...steps {
            let t = Double(step) / Double(steps) * 2 * .pi
            let lobe = 1 - lobeDepth * (1 - cos(lobes * (t - 1.5 * .pi))) / 2
            // Dimple where the stem sits (top = 3π/2 in screen coordinates).
            let distanceFromTop = (t - 1.5 * .pi) / 0.38
            let dimple = 1 - 0.07 * exp(-distanceFromTop * distanceFromTop)
            let radius = lobe * dimple
            let point = CGPoint(
                x: center.x + rx * radius * cos(t),
                y: center.y + ry * radius * sin(t)
            )
            if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

/// Star-like green calyx (the leaves on top of a tomato).
nonisolated struct CalyxShape: Shape {
    var leaves: Int = 6

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let rx = rect.width / 2
        let ry = rect.height / 2
        let innerRatio = 0.26
        let sector = 2 * Double.pi / Double(leaves)

        func point(_ angle: Double, _ ratio: Double) -> CGPoint {
            CGPoint(x: center.x + rx * ratio * cos(angle), y: center.y + ry * ratio * sin(angle))
        }

        var path = Path()
        for index in 0..<leaves {
            let angle = Double(index) * sector - .pi / 2 + 0.25
            let start = point(angle - sector / 2, innerRatio)
            let tip = point(angle, 1)
            let end = point(angle + sector / 2, innerRatio)
            if index == 0 { path.move(to: start) }
            path.addQuadCurve(to: tip, control: point(angle - sector * 0.28, 0.75))
            path.addQuadCurve(to: end, control: point(angle + sector * 0.22, 0.55))
        }
        path.closeSubpath()
        return path
    }
}
