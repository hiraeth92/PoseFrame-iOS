import SwiftUI

/// 零延遲水平儀 + 俯仰傾角指示器
/// - 中央長線：隨手機傾斜反向旋轉，歪了變黃、正了變綠（並震動）
/// - 右側刻度：目前仰角；青色刻度 = AI 指定的目標傾角，對準時變綠並震動
struct LevelOverlayView: View {
    @ObservedObject var motion: MotionService

    private let range: Double = 45   // 右側刻度顯示 ±45°
    private let trackHeight: CGFloat = 220

    var body: some View {
        ZStack {
            rollBar
            tiltGauge
        }
        .allowsHitTesting(false)
    }

    private var rollColor: Color {
        if motion.rollLocked { return .green }
        return abs(motion.rollDeg) < 5 ? .yellow : .white.opacity(0.85)
    }

    private var rollBar: some View {
        let showRoll = abs(motion.elevationDeg) < 70
        return ZStack {
            // 固定的左右參考短線
            HStack {
                Capsule().fill(.white.opacity(0.5)).frame(width: 26, height: 3)
                Spacer()
                Capsule().fill(.white.opacity(0.5)).frame(width: 26, height: 3)
            }
            .frame(width: 270)

            // 隨傾斜旋轉的地平線
            Capsule()
                .fill(rollColor)
                .frame(width: 150, height: motion.rollLocked ? 4 : 3)
                .rotationEffect(.degrees(-motion.rollDeg))
                .shadow(color: .black.opacity(0.4), radius: 2)

            Text(String(format: "%+.0f°", motion.rollDeg))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(rollColor)
                .offset(y: 22)
        }
        .opacity(showRoll ? 1 : 0.15)
    }

    private func yOffset(for deg: Double) -> CGFloat {
        let clamped = max(-range, min(range, deg))
        return CGFloat(-clamped / range) * (trackHeight / 2)
    }

    private var tiltGauge: some View {
        HStack {
            Spacer()
            ZStack {
                Capsule().fill(.white.opacity(0.25)).frame(width: 3, height: trackHeight)
                // 水平 0° 刻度
                Capsule().fill(.white.opacity(0.6)).frame(width: 14, height: 2)
                if let target = motion.tiltTarget {
                    HStack(spacing: 3) {
                        Capsule().fill(motion.tiltLocked ? Color.green : Color.cyan).frame(width: 22, height: 4)
                        Text(String(format: "目標 %+.0f°", target))
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundStyle(motion.tiltLocked ? Color.green : Color.cyan)
                    }
                    .offset(x: -12, y: yOffset(for: target))
                }
                Circle()
                    .fill(motion.tiltLocked ? Color.green : Color.white)
                    .frame(width: 13, height: 13)
                    .overlay(Circle().stroke(.black.opacity(0.3), lineWidth: 1))
                    .offset(y: yOffset(for: motion.elevationDeg))
                Text(String(format: "%+.0f°", motion.elevationDeg))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .offset(x: 0, y: trackHeight / 2 + 14)
            }
            .frame(width: 70)
            .padding(.trailing, 6)
        }
    }
}
