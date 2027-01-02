import AVFoundation
import CoreImage
import Photos
import UIKit

/// 相機核心：builtInTripleCamera 虛擬多鏡頭（0.5x / 1x / 2x / 3x+ 光學品質切換）、
/// 硬體 EV 偏移、原生連拍存相簿，以及給 AI 用的預覽截圖。
final class CameraService: NSObject, ObservableObject {
    let session = AVCaptureSession()

    @Published private(set) var isAuthorized = true
    @Published private(set) var displayZoom: CGFloat = 1.0
    @Published private(set) var evBias: Float = 0
    @Published private(set) var lensName = ""
    @Published private(set) var savedCount = 0
    @Published private(set) var isBursting = false
    @Published private(set) var lastMessage: String?

    /// 畫面上提供的快速焦段按鈕
    let zoomPresets: [CGFloat] = [0.5, 1, 2, 4]

    private let sessionQueue = DispatchQueue(label: "paimeimei.session")
    private let videoQueue = DispatchQueue(label: "paimeimei.video")
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private var device: AVCaptureDevice?
    private var configured = false
    /// 「1x」對應的 videoZoomFactor（三鏡頭時為 2.0，因為 1.0 是 0.5x 超廣角）
    private var baseFactor: CGFloat = 1

    private let frameLock = NSLock()
    private var latestBuffer: CVPixelBuffer?
    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    private var pendingPhotos = 0

    // MARK: - 啟動

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            run()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async { self?.isAuthorized = granted }
                if granted { self?.run() }
            }
        default:
            DispatchQueue.main.async { self.isAuthorized = false }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    private func run() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.configured { self.configure() }
            if self.configured, !self.session.isRunning { self.session.startRunning() }
        }
    }

    private func pickBackDevice() -> AVCaptureDevice? {
        let types: [AVCaptureDevice.DeviceType] = [
            .builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera
        ]
        for t in types {
            if let d = AVCaptureDevice.default(t, for: .video, position: .back) { return d }
        }
        return nil
    }

    private func configure() {
        guard let dev = pickBackDevice(), let input = try? AVCaptureDeviceInput(device: dev) else {
            DispatchQueue.main.async { self.lastMessage = "找不到後鏡頭" }
            return
        }
        session.beginConfiguration()
        session.sessionPreset = .photo
        if session.canAddInput(input) { session.addInput(input) }

        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.maxPhotoQualityPrioritization = .balanced
        }

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }

        for output in [photoOutput as AVCaptureOutput, videoOutput as AVCaptureOutput] {
            if let conn = output.connection(with: .video), conn.isVideoRotationAngleSupported(90) {
                conn.videoRotationAngle = 90
            }
        }
        session.commitConfiguration()

        device = dev
        // 三鏡頭：videoZoomFactor 1.0 = 超廣角 0.5x；第一個切換點 = 主鏡頭 1x
        if dev.constituentDevices.contains(where: { $0.deviceType == .builtInUltraWideCamera }),
           let first = dev.virtualDeviceSwitchOverVideoZoomFactors.first {
            baseFactor = CGFloat(truncating: first)
        } else {
            baseFactor = 1
        }
        configured = true

        do {
            try dev.lockForConfiguration()
            dev.videoZoomFactor = min(max(baseFactor, dev.minAvailableVideoZoomFactor), dev.maxAvailableVideoZoomFactor)
            if dev.isExposureModeSupported(.continuousAutoExposure) { dev.exposureMode = .continuousAutoExposure }
            if dev.isFocusModeSupported(.continuousAutoFocus) { dev.focusMode = .continuousAutoFocus }
            dev.unlockForConfiguration()
        } catch {}

        DispatchQueue.main.async {
            self.displayZoom = 1
            self.lensName = dev.localizedName
        }
    }

    // MARK: - 焦段 / EV

    /// 以「顯示倍率」設定焦段（0.5 / 1 / 2 / 3 / 4…），硬體自動切換光學鏡頭
    func setZoom(_ display: CGFloat, ramp: Bool = true) {
        sessionQueue.async { [weak self] in
            guard let self, let dev = self.device else { return }
            let lower = dev.minAvailableVideoZoomFactor
            let upper = min(dev.maxAvailableVideoZoomFactor, self.baseFactor * 10)
            let target = min(max(display * self.baseFactor, lower), upper)
            do {
                try dev.lockForConfiguration()
                if ramp {
                    dev.ramp(toVideoZoomFactor: target, withRate: 8)
                } else {
                    dev.videoZoomFactor = target
                }
                dev.unlockForConfiguration()
            } catch {}
            DispatchQueue.main.async { self.displayZoom = target / self.baseFactor }
        }
    }

    /// 直接設定硬體曝光偏移（EV，單位：檔）
    func setEV(_ ev: Float) {
        sessionQueue.async { [weak self] in
            guard let self, let dev = self.device else { return }
            let v = min(max(ev, dev.minExposureTargetBias), dev.maxExposureTargetBias)
            do {
                try dev.lockForConfiguration()
                dev.setExposureTargetBias(v, completionHandler: nil)
                dev.unlockForConfiguration()
            } catch {}
            DispatchQueue.main.async { self.evBias = v }
        }
    }

    /// 點擊對焦 + 測光（devicePoint 已是 0~1 的相機座標）
    func focus(at devicePoint: CGPoint) {
        sessionQueue.async { [weak self] in
            guard let dev = self?.device else { return }
            do {
                try dev.lockForConfiguration()
                if dev.isFocusPointOfInterestSupported, dev.isFocusModeSupported(.autoFocus) {
                    dev.focusPointOfInterest = devicePoint
                    dev.focusMode = .autoFocus
                }
                if dev.isExposurePointOfInterestSupported, dev.isExposureModeSupported(.autoExpose) {
                    dev.exposurePointOfInterest = devicePoint
                    dev.exposureMode = .continuousAutoExposure
                }
                dev.unlockForConfiguration()
            } catch {}
        }
    }

    // MARK: - 連拍

    /// 極速連拍：連續送出 count 張，直接存入 iOS 相簿
    func captureBurst(count: Int = 3) {
        guard configured, !isBursting else { return }
        DispatchQueue.main.async {
            self.isBursting = true
            self.pendingPhotos = count
        }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            for _ in 0..<count {
                let settings = AVCapturePhotoSettings()
                settings.photoQualityPrioritization = .speed
                settings.flashMode = .off
                self.photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    private func save(photoData: Data) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async { self?.lastMessage = "沒有相簿權限，請到「設定 > 拍美美」開啟" }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                let req = PHAssetCreationRequest.forAsset()
                req.addResource(with: .photo, data: photoData, options: nil)
            }, completionHandler: { ok, _ in
                DispatchQueue.main.async {
                    if ok { self?.savedCount += 1 }
                }
            })
        }
    }

    // MARK: - 給 AI 的預覽截圖（長邊 1024）

    func snapshotJPEG(maxEdge: CGFloat = 1024, quality: CGFloat = 0.7) -> Data? {
        frameLock.lock()
        let buffer = latestBuffer
        frameLock.unlock()
        guard let buffer else { return nil }
        let image = CIImage(cvPixelBuffer: buffer)
        let longEdge = max(image.extent.width, image.extent.height)
        let scale = min(1, maxEdge / longEdge)
        let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cg = CameraService.ciContext.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg).jpegData(compressionQuality: quality)
    }
}

// MARK: - Delegates

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        frameLock.lock()
        latestBuffer = pb
        frameLock.unlock()
    }
}

extension CameraService: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if error == nil, let data = photo.fileDataRepresentation() {
            save(photoData: data)
        }
        DispatchQueue.main.async {
            self.pendingPhotos = max(0, self.pendingPhotos - 1)
            if self.pendingPhotos == 0 { self.isBursting = false }
        }
    }
}
