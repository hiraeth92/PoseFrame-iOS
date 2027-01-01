import CoreMotion
import Foundation
import UIKit

/// Streams both horizontal roll and front-back pitch angles at 30Hz via CoreMotion.
/// Solves two classic pain points:
/// 1) Boyfriend tilting phone downward and making legs look short (detects upward low-angle sweet spot).
/// 2) Aligning exact 90° flat-lay or 45° appetizing angle in Food mode.
@MainActor
final class HorizonLevelService: ObservableObject {
    /// Left/right tilt in degrees (0° = perfectly level).
    @Published var rollDegrees: Double = 0
    /// Front/back tilt in degrees:
    /// 0° = vertical upright, +10° = tilted upward (long-legs angle), -45° = tilted 45° down (food), -90° = flat-lay top-down.
    @Published var pitchDegrees: Double = 0
    /// Flat-lay 2D bubble offset (-1...1) for 90° top-down food alignment.
    @Published var flatLayOffset: CGPoint = .zero
    @Published var isLevel: Bool = true

    private let motionManager = CMMotionManager()
    private let haptic = UIImpactFeedbackGenerator(style: .light)
    private var wasAligned: Bool = false

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let gravity = motion?.gravity else { return }

            // Roll in portrait orientation
            let rollRad = atan2(gravity.x, -gravity.y)
            let rollDeg = max(-45.0, min(45.0, rollRad * 180.0 / .pi))

            // Pitch: gravity.z is 0 when upright, +1 when face-up (pointing down at table), -1 when pointing up.
            // Convert so +deg = tilting lens upward (low-angle long legs), -deg = tilting lens downward (food).
            let pitchRad = asin(max(-1.0, min(1.0, -gravity.z)))
            let pitchDeg = pitchRad * 180.0 / .pi

            self.rollDegrees = rollDeg
            self.pitchDegrees = pitchDeg
            self.isLevel = abs(rollDeg) <= 1.8
            self.flatLayOffset = CGPoint(
                x: max(-1.0, min(1.0, gravity.x * 2.5)),
                y: max(-1.0, min(1.0, -gravity.y * 2.5))
            )
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }

    /// Evaluates whether the phone's current angle matches the selected portrait/food shooting profile.
    func angleAdvice(for profile: TargetAngleProfile) -> (isOptimal: Bool, message: String?) {
        switch profile {
        case .lowAngleLongLegs:
            if pitchDegrees < -2.0 {
                return (false, "⬇️ 俯拍會把腿拍短！蹲低一點、手機微微往上仰")
            } else if pitchDegrees > 20.0 {
                return (false, "⬆️ 仰太高容易拍到雙下巴，微調平一點")
            } else if !isLevel {
                return (false, rollDegrees > 0 ? "↺ 手機稍微向左轉平" : "↻ 手機稍微向右轉平")
            }
            triggerHapticIfNeeded(true)
            return (true, "✨ 完美大長腿視角！")

        case .eyeLevelPortrait:
            if pitchDegrees < -12.0 {
                return (false, "⬇️ 鏡頭再放低到與她眼睛同高")
            } else if pitchDegrees > 15.0 {
                return (false, "⬆️ 鏡頭稍微抬平，避免拍到下巴")
            } else if !isLevel {
                return (false, rollDegrees > 0 ? "↺ 手機微向左轉平" : "↻ 手機微向右轉平")
            }
            triggerHapticIfNeeded(true)
            return (true, nil)

        case .foodFortyFive:
            // Ideal food 45° is pitch around -32° to -58°
            if pitchDegrees > -25.0 {
                return (false, "📐 手機再往下傾斜至 45°，食物更立體")
            } else if pitchDegrees < -65.0 {
                return (false, "📐 抬高一點到 45° 斜拍（或切 90° 俯拍）")
            } else if !isLevel {
                return (false, "↺ 保持桌面水平更像探店大片")
            }
            triggerHapticIfNeeded(true)
            return (true, "✨ 45° 誘人角度已鎖定，直接拍！")

        case .foodFlatLay:
            let dist = hypot(flatLayOffset.x, flatLayOffset.y)
            if pitchDegrees > -78.0 || dist > 0.16 {
                return (false, "🎯 將手機完全放平，讓中央雙圓重合")
            }
            triggerHapticIfNeeded(true)
            return (true, "✨ 90° 完美水平俯拍，快按快門！")
        }
    }

    private func triggerHapticIfNeeded(_ aligned: Bool) {
        if aligned && !wasAligned {
            haptic.impactOccurred(intensity: 0.55)
        }
        wasAligned = aligned
    }
}
