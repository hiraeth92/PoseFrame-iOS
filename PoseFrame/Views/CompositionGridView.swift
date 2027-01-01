import SwiftUI

struct CompositionGridView: View {
    let guide: CompositionGuide

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            switch guide {
            case .ruleOfThirds:
                ZStack {
                    Path { path in
                        // Vertical thirds
                        path.move(to: CGPoint(x: w / 3, y: 0))
                        path.addLine(to: CGPoint(x: w / 3, y: h))
                        path.move(to: CGPoint(x: 2 * w / 3, y: 0))
                        path.addLine(to: CGPoint(x: 2 * w / 3, y: h))
                        // Horizontal thirds
                        path.move(to: CGPoint(x: 0, y: h / 3))
                        path.addLine(to: CGPoint(x: w, y: h / 3))
                        path.move(to: CGPoint(x: 0, y: 2 * h / 3))
                        path.addLine(to: CGPoint(x: w, y: 2 * h / 3))
                    }
                    .stroke(Color.white.opacity(0.35), lineWidth: 0.9)

                    // Highlight upper-third intersection points (ideal portrait eye anchors)
                    Circle()
                        .fill(Color.yellow.opacity(0.75))
                        .frame(width: 6, height: 6)
                        .position(x: w / 3, y: h / 3)
                    Circle()
                        .fill(Color.yellow.opacity(0.75))
                        .frame(width: 6, height: 6)
                        .position(x: 2 * w / 3, y: h / 3)
                }

            case .goldenSpiral:
                Path { path in
                    let phi: CGFloat = 0.618
                    let splitX = w * phi
                    let splitY = h * phi

                    // Golden ratio subdivision lines
                    path.move(to: CGPoint(x: splitX, y: 0))
                    path.addLine(to: CGPoint(x: splitX, y: h))
                    path.move(to: CGPoint(x: splitX, y: splitY))
                    path.addLine(to: CGPoint(x: w, y: splitY))

                    // Smooth golden curve sweep toward upper-right focal zone
                    path.move(to: CGPoint(x: 0, y: h))
                    path.addCurve(
                        to: CGPoint(x: w, y: h * 0.45),
                        control1: CGPoint(x: w * 0.08, y: h * 0.12),
                        control2: CGPoint(x: w * 0.95, y: h * 0.12)
                    )
                    path.addCurve(
                        to: CGPoint(x: splitX, y: splitY * 0.85),
                        control1: CGPoint(x: w * 0.98, y: h * 0.78),
                        control2: CGPoint(x: splitX * 0.95, y: h * 0.75)
                    )
                }
                .stroke(Color.yellow.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

            case .centerCross:
                Path { path in
                    path.move(to: CGPoint(x: w / 2, y: 0))
                    path.addLine(to: CGPoint(x: w / 2, y: h))
                    path.move(to: CGPoint(x: 0, y: h / 2))
                    path.addLine(to: CGPoint(x: w, y: h / 2))
                }
                .stroke(Color.white.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))

            case .off:
                EmptyView()
            }
        }
        .allowsHitTesting(false)
    }
}
