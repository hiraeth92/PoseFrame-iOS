import SwiftUI

/// Direct in-viewfinder 120Hz AR Magnetic Target Ring, connecting guide line,
/// glowing edge directional chevrons, and full-body foot alignment bar.
struct ARGuideOverlayView: View {
    let feedback: FramingFeedback
    let isSquatNeeded: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // 1. Magnetic Target Ring & Subject Connecting Line
                if let subj = feedback.eyeCenter {
                    let sx = subj.x * w
                    let sy = subj.y * h
                    let tx = feedback.targetPoint.x * w
                    let ty = feedback.targetPoint.y * h
                    let locked = feedback.isFramingGood && !feedback.isBlinking && !isSquatNeeded
                    let ringColor: Color = feedback.isBlinking ? .red : (locked ? .green : .pink)

                    if !locked {
                        Path { p in
                            p.move(to: CGPoint(x: sx, y: sy))
                            p.addLine(to: CGPoint(x: tx, y: ty))
                        }
                        .stroke(Color.white.opacity(0.75), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    }

                    Circle()
                        .fill(locked ? Color.green.opacity(0.16) : Color.clear)
                        .overlay(
                            Circle()
                                .stroke(
                                    ringColor,
                                    style: StrokeStyle(lineWidth: locked ? 3.2 : 2.2, dash: locked ? [] : [7, 5])
                                )
                        )
                        .frame(width: locked ? 64 : 56, height: locked ? 64 : 56)
                        .position(x: tx, y: ty)
                        .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.8), value: feedback.targetPoint)

                    // Current subject tracking dot
                    Circle()
                        .fill(ringColor)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .position(x: sx, y: sy)
                        .animation(.interactiveSpring(response: 0.14, dampingFraction: 0.85), value: subj)

                    // 2. Glowing Edge Directional Chevrons
                    if let dir = edgeDirection(subj: subj, target: feedback.targetPoint) {
                        edgeChevron(for: dir, w: w, h: h)
                    }
                }

                // 3. Full-Body Foot Alignment Glow Bar
                if feedback.hasFullBody {
                    let fy = h * 0.87
                    ZStack {
                        Path { p in
                            p.move(to: CGPoint(x: w * 0.14, y: fy))
                            p.addLine(to: CGPoint(x: w * 0.86, y: fy))
                        }
                        .stroke(
                            feedback.footAligned ? Color.green : Color.white.opacity(0.6),
                            style: StrokeStyle(lineWidth: feedback.footAligned ? 2.5 : 1.5, dash: [8, 6])
                        )

                        Text(feedback.footAligned ? "✓ 腳尖比例完美" : "👠 腳尖對齊這條線最顯高")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(feedback.footAligned ? Color.green : Color.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(.black.opacity(0.65), in: Capsule())
                            .position(x: w * 0.5, y: fy - 14)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func edgeDirection(subj: CGPoint, target: CGPoint) -> EdgeDirection? {
        if isSquatNeeded { return .squat }
        let dx = target.x - subj.x
        let dy = target.y - subj.y
        guard hypot(dx, dy) > 0.12 else { return nil }
        if abs(dx) > abs(dy) {
            return dx > 0 ? .left : .right
        } else {
            return dy > 0 ? .up : .down
        }
    }

    @ViewBuilder
    private func edgeChevron(for dir: EdgeDirection, w: CGFloat, h: CGFloat) -> some View {
        switch dir {
        case .left:
            Text("‹‹")
                .font(.system(size: 36, weight: .heavy))
                .foregroundStyle(.yellow)
                .shadow(color: .black.opacity(0.7), radius: 8)
                .position(x: 26, y: h * 0.5)
        case .right:
            Text("››")
                .font(.system(size: 36, weight: .heavy))
                .foregroundStyle(.yellow)
                .shadow(color: .black.opacity(0.7), radius: 8)
                .position(x: w - 26, y: h * 0.5)
        case .up:
            Text("▲")
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(.yellow)
                .shadow(color: .black.opacity(0.7), radius: 8)
                .position(x: w * 0.5, y: h * 0.25)
        case .down:
            Text("▼")
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(.yellow)
                .shadow(color: .black.opacity(0.7), radius: 8)
                .position(x: w * 0.5, y: h * 0.76)
        case .squat:
            Text("⬇ 蹲低微仰・腿秒變長")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.88), in: Capsule())
                .shadow(color: .black.opacity(0.5), radius: 8)
                .position(x: w * 0.5, y: h * 0.74)
        }
    }
}
