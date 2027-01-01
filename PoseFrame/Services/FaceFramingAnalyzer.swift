import AVFoundation
import CoreGraphics
import Foundation
import Vision

/// Native Apple Neural Engine Vision analyzer running Face Landmarks + Body Pose in parallel (~12fps).
/// Implements authoritative photography rules:
/// 1) Lead Room (head yaw shifts magnetic target to left/right golden third)
/// 2) Joint-Crop Taboo (detects when bottom edge slices knees or ankles)
/// 3) Blink Guard & Natural Smile Auto-Snap
final class FaceFramingAnalyzer: @unchecked Sendable {
    private var lastAnalyzedTime: CFAbsoluteTime = 0
    private let minInterval: CFAbsoluteTime = 0.08 // ~12.5fps on Apple Neural Engine

    func analyze(
        sampleBuffer: CMSampleBuffer,
        isFrontCamera: Bool,
        completion: @escaping (FramingFeedback) -> Void
    ) {
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastAnalyzedTime >= minInterval else { return }
        lastAnalyzedTime = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let orientation: CGImagePropertyOrientation = isFrontCamera ? .leftMirrored : .right
        let faceRequest = VNDetectFaceLandmarksRequest()
        let poseRequest = VNDetectHumanBodyPoseRequest()

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: orientation, options: [:])
        do {
            try handler.perform([faceRequest, poseRequest])
        } catch {
            completion(.searching)
            return
        }

        let faces = (faceRequest.results ?? [])
        let primaryFace = faces.max(by: {
            ($0.boundingBox.width * $0.boundingBox.height) < ($1.boundingBox.width * $1.boundingBox.height)
        })
        let primaryPose = poseRequest.results?.first

        guard primaryFace != nil || primaryPose != nil else {
            completion(.searching)
            return
        }

        completion(Self.evaluate(face: primaryFace, pose: primaryPose))
    }

    private static func evaluate(
        face: VNFaceObservation?,
        pose: VNHumanBodyPoseObservation?
    ) -> FramingFeedback {
        // 1. Analyze Body Pose for Joint-Crop Guard & Full-Body Foot Alignment
        var hasFullBody = false
        var footAligned = false
        var jointCropWarning: String?

        if let pose {
            let leftAnkle = validPoint(pose, .leftAnkle)
            let rightAnkle = validPoint(pose, .rightAnkle)
            let leftKnee = validPoint(pose, .leftKnee)
            let rightKnee = validPoint(pose, .rightKnee)

            if leftAnkle != nil || rightAnkle != nil {
                hasFullBody = true
                let maxAnkY = max(leftAnkle?.y ?? 0, rightAnkle?.y ?? 0)
                footAligned = (maxAnkY >= 0.80 && maxAnkY <= 0.94)
                if maxAnkY > 0.95 && maxAnkY < 1.03 {
                    jointCropWarning = "切到腳踝顯矮！往後退半步留一點腳尖空間"
                }
            } else if leftKnee != nil || rightKnee != nil {
                let maxKneeY = max(leftKnee?.y ?? 0, rightKnee?.y ?? 0)
                if maxKneeY > 0.90 && maxKneeY < 1.03 {
                    jointCropWarning = "切在膝蓋關節最顯矮！退一步拍全身，或拉近拍半身"
                }
            }
        }

        // 2. Analyze Face Box, Eyes, Blink, Smile & Head Yaw (Lead Room Law)
        var uiFaceRect: CGRect?
        var eyePoint: CGPoint?
        var headYaw: CGFloat = 0
        var faceWidth: CGFloat = 0
        var isBlinking = false
        var isSmiling = false

        if let face {
            let box = face.boundingBox
            let rect = CGRect(x: box.minX, y: 1.0 - box.maxY, width: box.width, height: box.height)
            uiFaceRect = rect
            faceWidth = box.width

            // Apple Vision native yaw in radians (positive = turned left, negative = turned right)
            if let yawNum = face.yaw {
                headYaw = CGFloat(yawNum.doubleValue)
            }

            let leftEyePts = face.landmarks?.leftEye?.normalizedPoints ?? []
            let rightEyePts = face.landmarks?.rightEye?.normalizedPoints ?? []
            let outerLipsPts = face.landmarks?.outerLips?.normalizedPoints ?? []

            if !leftEyePts.isEmpty && !rightEyePts.isEmpty {
                let l = averagePoint(leftEyePts)
                let r = averagePoint(rightEyePts)
                let avgInFace = CGPoint(x: (l.x + r.x) / 2, y: (l.y + r.y) / 2)
                eyePoint = CGPoint(
                    x: box.minX + avgInFace.x * box.width,
                    y: 1.0 - (box.minY + avgInFace.y * box.height)
                )
                let avgEAR = (aspectRatio(of: leftEyePts) + aspectRatio(of: rightEyePts)) / 2.0
                isBlinking = avgEAR < 0.17
            } else {
                eyePoint = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.36)
            }

            let mouthWidth = widthRatio(of: outerLipsPts)
            isSmiling = mouthWidth > 0.34
        } else if let pose, let nose = validPoint(pose, .nose) {
            eyePoint = nose
        }

        // 3. Authoritative Lead-Room Magnetic Target Ring Position
        var targetX: CGFloat = 0.5
        var subMsg = "看著畫面上的發光目標環移動手機，吸住就變綠！"
        if headYaw > 0.25 {
            targetX = 0.61 // Facing left -> put her on right third so gaze has room
            subMsg = "視線朝左：已將目標環移到右三分點（眼神留白法則）"
        } else if headYaw < -0.25 {
            targetX = 0.39 // Facing right -> put her on left third
            subMsg = "視線朝右：已將目標環移到左三分點（眼神留白法則）"
        }
        let targetY: CGFloat = hasFullBody ? 0.27 : 0.33
        let targetPoint = CGPoint(x: targetX, y: targetY)

        // 4. Score & Coaching Message
        let subj = eyePoint ?? CGPoint(x: 0.5, y: 0.33)
        let dist = hypot(targetPoint.x - subj.x, targetPoint.y - subj.y)

        var score = 98
        var isFramingGood = true
        var message = isSmiling ? "✨ 完美吸鎖＋自然微笑！拍！" : "✨ 目標已鎖定！笑一下馬上拍"

        if isBlinking {
            score = 60
            isFramingGood = false
            message = "😑 偵測到眨眼！等睜眼再拍"
            subMsg = "防閉眼保護啟動中，睜眼瞬間立刻解鎖"
        } else if let jointWarn = jointCropWarning {
            score = 70
            isFramingGood = false
            message = jointWarn
            subMsg = "攝影構圖禁忌：絕不把畫面底邊切在膝蓋或腳踝上"
        } else if dist > 0.12 {
            score = max(65, Int(92 - dist * 95))
            isFramingGood = false
            let dx = targetPoint.x - subj.x
            let dy = targetPoint.y - subj.y
            if abs(dx) > abs(dy) {
                message = dx > 0 ? "⬅️ 往左移手機，把圓點吸進目標環" : "➡️ 往右移手機，把圓點吸進目標環"
            } else {
                message = dy > 0 ? "⬆️ 鏡頭往上微抬，留出頭頂空氣感" : "⬇️ 鏡頭往下微降，把眼睛吸進目標環"
            }
        }

        let isBestMoment = isFramingGood && !isBlinking && (isSmiling || dist <= 0.10)

        return FramingFeedback(
            faceRect: uiFaceRect,
            eyeCenter: eyePoint,
            headYaw: headYaw,
            faceWidth: faceWidth,
            hasFullBody: hasFullBody,
            footAligned: footAligned,
            jointCropWarning: jointCropWarning,
            targetPoint: targetPoint,
            message: message,
            subMessage: subMsg,
            isFramingGood: isFramingGood,
            isBestMoment: isBestMoment,
            isBlinking: isBlinking,
            isSmiling: isSmiling,
            score: score
        )
    }

    private static func validPoint(
        _ pose: VNHumanBodyPoseObservation,
        _ joint: VNHumanBodyPoseObservation.JointName
    ) -> CGPoint? {
        guard let pt = try? pose.recognizedPoint(joint), pt.confidence > 0.45 else { return nil }
        return CGPoint(x: pt.location.x, y: 1.0 - pt.location.y)
    }

    private static func averagePoint(_ points: [CGPoint]) -> CGPoint {
        guard !points.isEmpty else { return .zero }
        let sum = points.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
        return CGPoint(x: sum.x / CGFloat(points.count), y: sum.y / CGFloat(points.count))
    }

    private static func aspectRatio(of points: [CGPoint]) -> CGFloat {
        guard points.count >= 4 else { return 0.3 }
        let xs = points.map(\.x), ys = points.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(),
              let minY = ys.min(), let maxY = ys.max(),
              (maxX - minX) > 0.001
        else { return 0.3 }
        return (maxY - minY) / (maxX - minX)
    }

    private static func widthRatio(of points: [CGPoint]) -> CGFloat {
        guard points.count >= 4 else { return 0.0 }
        let xs = points.map(\.x)
        guard let minX = xs.min(), let maxX = xs.max() else { return 0.0 }
        return maxX - minX
    }
}
