import SwiftUI

struct HorizonLevelView: View {
    let profile: TargetAngleProfile
    let rollDegrees: Double
    let isLevel: Bool
    let flatLayOffset: CGPoint

    var body: some View {
        Group {
            if profile == .foodFlatLay {
                // 90° Top-down concentric target: align moving circle into center ring
                let dist = hypot(flatLayOffset.x, flatLayOffset.y)
                let aligned = dist <= 0.16
                ZStack {
                    Circle()
                        .stroke(aligned ? Color.green : Color.white.opacity(0.6), lineWidth: 1.8)
                        .frame(width: 44, height: 44)
                    Circle()
                        .stroke(aligned ? Color.green : Color.orange, lineWidth: 2)
                        .frame(width: 24, height: 24)
                        .offset(x: flatLayOffset.x * 42, y: flatLayOffset.y * 42)
                        .animation(.interactiveSpring(response: 0.15, dampingFraction: 0.8), value: flatLayOffset)
                }
            } else {
                // Classic minimal portrait horizon bar
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(Color.white.opacity(0.5))
                        .frame(width: 14, height: 1.5)

                    RoundedRectangle(cornerRadius: 1)
                        .fill(isLevel ? Color.green : Color.yellow)
                        .frame(width: 56, height: 2)
                        .rotationEffect(.degrees(rollDegrees))
                        .animation(.interactiveSpring(response: 0.15, dampingFraction: 0.8), value: rollDegrees)

                    Rectangle()
                        .fill(Color.white.opacity(0.5))
                        .frame(width: 14, height: 1.5)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
