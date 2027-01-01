import CoreGraphics
import Foundation

enum EdgeDirection: Equatable {
    case left
    case right
    case up
    case down
    case squat
}

struct FramingFeedback: Equatable {
    let faceRect: CGRect?
    let eyeCenter: CGPoint?
    /// Estimated head yaw (-0.5 looking left ... +0.5 looking right) for authoritative Lead Room rule.
    let headYaw: CGFloat
    /// Normalized face width (used to guard against wide-angle 1x close-up face distortion).
    let faceWidth: CGFloat
    /// Whether full-body ankles are visible in frame.
    let hasFullBody: Bool
    /// Whether feet sit in the optimal bottom 80%-94% long-legs band.
    let footAligned: Bool
    /// Warning if bottom frame edge cuts through knees or ankles (Joint-Crop taboo).
    let jointCropWarning: String?
    /// Computed ideal magnetic target ring anchor in SwiftUI coordinates (0...1).
    let targetPoint: CGPoint
    /// Live coaching headline.
    let message: String
    /// Secondary photography explanation / tip.
    let subMessage: String
    let isFramingGood: Bool
    let isBestMoment: Bool
    let isBlinking: Bool
    let isSmiling: Bool
    let score: Int

    static let searching = FramingFeedback(
        faceRect: nil,
        eyeCenter: nil,
        headYaw: 0,
        faceWidth: 0,
        hasFullBody: false,
        footAligned: false,
        jointCropWarning: nil,
        targetPoint: CGPoint(x: 0.5, y: 0.33),
        message: "對準人物或美食，畫面會出現磁吸目標環引導你",
        subMessage: "支援防閉眼微笑抓拍・眼神留白法則・關節防切",
        isFramingGood: false,
        isBestMoment: false,
        isBlinking: false,
        isSmiling: false,
        score: 0
    )
}
