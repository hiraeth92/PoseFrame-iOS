import AVFoundation
import Foundation
import Photos
import UIKit

enum CameraPermissionState {
    case undetermined
    case authorized
    case denied
}

@MainActor
final class CameraService: NSObject, ObservableObject {
    let session = AVCaptureSession()

    @Published var permissionState: CameraPermissionState = .undetermined
    @Published var isFrontCamera: Bool = false
    @Published var flashMode: AVCaptureDevice.FlashMode = .auto
    @Published var zoomFactor: CGFloat = 1.0
    @Published var availableZoomSteps: [CGFloat] = [1.0, 2.0, 3.0]
    @Published var lastCapturedImage: UIImage?
    @Published var framingFeedback: FramingFeedback = .searching
    @Published var statusToast: String?
    @Published var isCapturing: Bool = false

    /// Active zero-lag GPU color grading preset applied instantly upon capture.
    var activePreset: ColorPreset = .clearJapan

    private let sessionQueue = DispatchQueue(label: "com.poseframe.camera.session")
    private let videoOutputQueue = DispatchQueue(label: "com.poseframe.camera.video")
    private let filterQueue = DispatchQueue(label: "com.poseframe.camera.filter", qos: .userInitiated)
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let analyzer = FaceFramingAnalyzer()
    private var currentDevice: AVCaptureDevice?
    private var isConfigured = false

    func checkPermissionsAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionState = .authorized
            configureAndStartSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    self.permissionState = granted ? .authorized : .denied
                    if granted {
                        self.configureAndStartSession()
                    }
                }
            }
        default:
            permissionState = .denied
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    private func configureAndStartSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.configureSession(position: .back)
                self.isConfigured = true
            }
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    private func configureSession(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        session.sessionPreset = .photo

        for input in session.inputs {
            session.removeInput(input)
        }

        let device: AVCaptureDevice?
        if position == .back {
            device = AVCaptureDevice.default(.builtInTripleCamera, for: .video, position: .back)
                ?? AVCaptureDevice.default(.builtInDualWideCamera, for: .video, position: .back)
                ?? AVCaptureDevice.default(.builtInDualCamera, for: .video, position: .back)
                ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        } else {
            device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
        }

        guard let captureDevice = device,
              let input = try? AVCaptureDeviceInput(device: captureDevice),
              session.canAddInput(input)
        else {
            session.commitConfiguration()
            return
        }

        session.addInput(input)
        currentDevice = captureDevice

        if session.outputs.isEmpty {
            if session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
                // Use .balanced for ultra-fast shutter response (zero lag when catching smiles!)
                photoOutput.maxPhotoQualityPrioritization = .balanced
            }

            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.setSampleBufferDelegate(self, queue: videoOutputQueue)
            if session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
            }
        }

        session.commitConfiguration()

        let maxZoom = captureDevice.maxAvailableVideoZoomFactor
        let steps: [CGFloat] = position == .front
            ? [1.0]
            : [1.0, 2.0, 3.0].filter { $0 <= maxZoom }

        Task { @MainActor in
            self.isFrontCamera = (position == .front)
            self.availableZoomSteps = steps.isEmpty ? [1.0] : steps
            self.zoomFactor = 1.0
        }
    }

    func switchCamera() {
        let nextPosition: AVCaptureDevice.Position = isFrontCamera ? .back : .front
        sessionQueue.async { [weak self] in
            self?.configureSession(position: nextPosition)
        }
    }

    func setZoom(_ factor: CGFloat) {
        sessionQueue.async { [weak self] in
            guard let self, let device = self.currentDevice else { return }
            let clamped = max(1.0, min(factor, device.maxAvailableVideoZoomFactor))
            do {
                try device.lockForConfiguration()
                device.ramp(toVideoZoomFactor: clamped, withRate: 10.0)
                device.unlockForConfiguration()
                Task { @MainActor in
                    self.zoomFactor = clamped
                }
            } catch {
                // Ignore lock failure
            }
        }
    }

    func cycleFlashMode() {
        switch flashMode {
        case .auto: flashMode = .on
        case .on: flashMode = .off
        case .off: flashMode = .auto
        @unknown default: flashMode = .auto
        }
    }

    func focus(at normalizedPoint: CGPoint) {
        sessionQueue.async { [weak self] in
            guard let device = self?.currentDevice else { return }
            do {
                try device.lockForConfiguration()
                if device.isFocusPointOfInterestSupported {
                    device.focusPointOfInterest = normalizedPoint
                    device.focusMode = .continuousAutoFocus
                }
                if device.isExposurePointOfInterestSupported {
                    device.exposurePointOfInterest = normalizedPoint
                    device.exposureMode = .continuousAutoExposure
                }
                device.unlockForConfiguration()
            } catch {
                // Ignore lock failure
            }
        }
    }

    func capturePhoto(reason: String? = nil) {
        guard !isCapturing else { return }
        isCapturing = true
        let activeFlash = flashMode

        if let reason {
            showToast(reason)
        }

        sessionQueue.async { [weak self] in
            guard let self else { return }
            let settings = AVCapturePhotoSettings()
            settings.photoQualityPrioritization = .balanced
            if self.photoOutput.supportedFlashModes.contains(activeFlash) {
                settings.flashMode = activeFlash
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    private func saveToPhotoLibrary(_ imageData: Data) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    self?.showToast("請開啟相簿權限才能存下美照")
                }
                return
            }

            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: imageData, options: nil)
            }) { success, _ in
                Task { @MainActor in
                    self?.showToast(success ? "✨ 美照已極速存入相簿" : "儲存失敗，請重試")
                }
            }
        }
    }

    private func showToast(_ message: String) {
        statusToast = message
        Task {
            try? await Task.sleep(for: .seconds(2.0))
            if self.statusToast == message {
                self.statusToast = nil
            }
        }
    }
}

extension CameraService: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard error == nil, let rawData = photo.fileDataRepresentation() else {
            Task { @MainActor in self.isCapturing = false }
            return
        }

        Task { @MainActor in
            let preset = self.activePreset
            self.isCapturing = false

            // Run Metal GPU color grading asynchronously so the next shot can be taken immediately!
            self.filterQueue.async { [weak self] in
                let finalData = RealtimeFilterEngine.shared.apply(preset: preset, to: rawData)
                let finalImage = UIImage(data: finalData)
                Task { @MainActor in
                    if let finalImage {
                        self?.lastCapturedImage = finalImage
                    }
                    self?.saveToPhotoLibrary(finalData)
                }
            }
        }
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let front = connection.isVideoMirrored
        analyzer.analyze(sampleBuffer: sampleBuffer, isFrontCamera: front) { feedback in
            Task { @MainActor in
                self.framingFeedback = feedback
            }
        }
    }
}
