import AVFoundation
import SwiftUI

final class PreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

/// 取景畫面；點一下 = 對焦 + 測光
struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    var onTapDevicePoint: (CGPoint) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator(onTap: onTapDevicePoint) }

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.backgroundColor = .black
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        context.coordinator.onTap = onTapDevicePoint
    }

    final class Coordinator: NSObject {
        var onTap: (CGPoint) -> Void
        init(onTap: @escaping (CGPoint) -> Void) { self.onTap = onTap }

        @objc func handleTap(_ gr: UITapGestureRecognizer) {
            guard let view = gr.view as? PreviewUIView else { return }
            let p = gr.location(in: view)
            onTap(view.previewLayer.captureDevicePointConverted(fromLayerPoint: p))
        }
    }
}
