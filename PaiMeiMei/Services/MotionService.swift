import CoreMotion
import UIKit

/// 60Hz 水平儀 + 俯仰角。完全在本機運算，零網路延遲。
/// - rollDeg：左右傾斜（0 = 水平；正值 = 手機順時針歪）
/// - elevationDeg：鏡頭仰角（0 = 平視；正值 = 仰拍；-90 = 正下俯拍）
final class MotionService: ObservableObject {
    @Published private(set) var rollDeg: Double = 0
    @Published private(set) var elevationDeg: Double = 0
    @Published private(set) var rollLocked = false
    @Published private(set) var tiltLocked = false
    /// AI 指定的目標仰角（度）。nil = 沒有目標
    @Published var tiltTarget: Double? {
        didSet { tiltLocked = false }
    }

    private let manager = CMMotionManager()
    private let rollHaptic = UIImpactFeedbackGenerator(style: .rigid)
    private let tiltHaptic = UIImpactFeedbackGenerator(style: .heavy)
    private var smoothRoll = 0.0
    private var smoothElevation = 0.0
    private var primed = false

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        rollHaptic.prepare()
        tiltHaptic.prepare()
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let g = motion?.gravity else { return }
            self.process(gx: g.x, gy: g.y, gz: g.z)
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
    }

    private func process(gx: Double, gy: Double, gz: Double) {
        let rawRoll = atan2(gx, -gy) * 180 / .pi
        let rawElev = asin(max(-1, min(1, gz))) * 180 / .pi

        if !primed {
            smoothRoll = rawRoll
            smoothElevation = rawElev
            primed = true
        } else {
            // 輕度低通濾波：抖動小、又不會有肉眼可感的延遲
            smoothRoll += (rawRoll - smoothRoll) * 0.4
            smoothElevation += (rawElev - smoothElevation) * 0.4
        }
        rollDeg = smoothRoll
        elevationDeg = smoothElevation

        // 手機幾乎平放（俯拍/仰拍很大）時，左右水平沒有意義
        let rollMeaningful = abs(smoothElevation) < 70
        if rollMeaningful {
            let a = abs(smoothRoll)
            if !rollLocked && a < 1.0 {
                rollLocked = true
                rollHaptic.impactOccurred()
                rollHaptic.prepare()
            } else if rollLocked && a > 2.0 {
                rollLocked = false
            }
        } else if rollLocked {
            rollLocked = false
        }

        if let target = tiltTarget {
            let diff = abs(smoothElevation - target)
            if !tiltLocked && diff < 2.0 {
                tiltLocked = true
                tiltHaptic.impactOccurred()
                tiltHaptic.prepare()
            } else if tiltLocked && diff > 4.0 {
                tiltLocked = false
            }
        } else if tiltLocked {
            tiltLocked = false
        }
    }
}
