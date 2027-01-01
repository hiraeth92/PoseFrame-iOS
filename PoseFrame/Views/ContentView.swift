import AVFoundation
import SwiftUI

struct ContentView: View {
    @StateObject private var camera = CameraService()
    @StateObject private var horizon = HorizonLevelService()

    @State private var shootingMode: ShootingMode = .autoAI
    @State private var selectedPose: PoseTemplate = PoseTemplate.allTemplates[0]
    @State private var selectedPreset: ColorPreset = .clearJapan
    @State private var selectedGuide: CompositionGuide = .ruleOfThirds
    @State private var autoSnapEnabled: Bool = true
    @State private var showPoseOutline: Bool = false

    @State private var showPhotoPreview: Bool = false
    @State private var showShutterFlash: Bool = false
    @State private var focusPoint: CGPoint?
    @State private var lastAutoSnapDate: Date = .distantPast

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch camera.permissionState {
            case .authorized:
                cameraInterface
            case .denied:
                permissionDeniedView
            case .undetermined:
                ProgressView("正在啟動拍美美原生相機…")
                    .tint(.pink)
                    .foregroundStyle(.white)
            }
        }
        .onAppear {
            camera.activePreset = selectedPreset
            camera.checkPermissionsAndStart()
            horizon.start()
        }
        .onDisappear {
            camera.stopSession()
            horizon.stop()
        }
        .onChange(of: selectedPreset) { _, newPreset in
            camera.activePreset = newPreset
        }
        .onChange(of: camera.framingFeedback) { _, feedback in
            evaluateAutoSnap(feedback: feedback)
        }
        .sheet(isPresented: $showPhotoPreview) {
            if let img = camera.lastCapturedImage {
                PhotoPreviewSheet(image: img)
            }
        }
    }

    private var isSquatNeeded: Bool {
        camera.framingFeedback.hasFullBody && horizon.pitchDegrees < -3.0
    }

    private var needsTwoXPortraitZoom: Bool {
        camera.framingFeedback.faceWidth > 0.29 && camera.zoomFactor < 1.5 && camera.availableZoomSteps.contains(2.0)
    }

    private var cameraInterface: some View {
        VStack(spacing: 0) {
            topModeBar

            // Full-bleed 120Hz Viewfinder
            GeometryReader { geo in
                ZStack {
                    CameraPreviewView(session: camera.session) { devicePoint, viewPoint in
                        camera.focus(at: devicePoint)
                        triggerFocusIndicator(at: viewPoint)
                    }

                    CompositionGridView(guide: selectedGuide)

                    // Direct On-Screen AR Magnetic Target Ring + Edge Chevrons
                    if shootingMode != .food {
                        ARGuideOverlayView(
                            feedback: camera.framingFeedback,
                            isSquatNeeded: isSquatNeeded
                        )
                    }

                    if showPoseOutline {
                        PoseOverlayView(
                            template: selectedPose,
                            opacity: 0.65,
                            isMirrored: false
                        )
                    }

                    HorizonLevelView(
                        profile: shootingMode == .food ? selectedPose.targetAngle : .eyeLevelPortrait,
                        rollDegrees: horizon.rollDegrees,
                        isLevel: horizon.isLevel,
                        flatLayOffset: horizon.flatLayOffset
                    )

                    if let pt = focusPoint {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.yellow, lineWidth: 1.8)
                            .frame(width: 68, height: 68)
                            .position(pt)
                            .transition(.opacity)
                    }

                    // Top Director Banner & One-Tap Pro Fix
                    VStack(spacing: 8) {
                        directorBanner

                        if needsTwoXPortraitZoom {
                            Button {
                                camera.setZoom(2.0)
                            } label: {
                                Text("🔍 廣角近拍顯臉大！點此一鍵切 2x 顯瘦人像焦段")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(
                                        LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing),
                                        in: Capsule()
                                    )
                            }
                        }

                        Spacer()
                        filterAndZoomDock
                            .padding(.bottom, 10)
                    }
                    .padding(.top, 10)
                    .padding(.horizontal, 12)

                    if let toast = camera.statusToast {
                        VStack {
                            Spacer()
                            Text(toast)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(.black.opacity(0.8), in: Capsule())
                                .padding(.bottom, 68)
                        }
                        .transition(.opacity)
                    }

                    if showShutterFlash {
                        Color.white.ignoresSafeArea().transition(.opacity)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22))
            }
            .padding(.horizontal, 6)

            bottomShutterBar
        }
    }

    private var topModeBar: some View {
        HStack {
            HStack(spacing: 3) {
                ForEach(ShootingMode.allCases) { mode in
                    let active = (shootingMode == mode)
                    Button {
                        shootingMode = mode
                        if mode == .food {
                            selectedPreset = .tastyCaramel
                            if let foodPose = PoseTemplate.templates(for: .food).first {
                                selectedPose = foodPose
                            }
                        } else if selectedPreset == .tastyCaramel {
                            selectedPreset = .clearJapan
                        }
                    } label: {
                        Text(mode.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(active ? (mode == .food ? Color.orange : Color.pink) : Color.clear, in: Capsule())
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(3)
            .background(.white.opacity(0.12), in: Capsule())

            Spacer()

            HStack(spacing: 6) {
                Button {
                    autoSnapEnabled.toggle()
                } label: {
                    Label(autoSnapEnabled ? "自動拍" : "手動", systemImage: "sparkles")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(autoSnapEnabled ? .black : .white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(autoSnapEnabled ? Color.green : Color.white.opacity(0.14), in: Capsule())
                }

                Button {
                    showPoseOutline.toggle()
                } label: {
                    Image(systemName: "figure.stand")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(showPoseOutline ? .black : .white)
                        .padding(7)
                        .background(showPoseOutline ? Color.pink : Color.white.opacity(0.14), in: Circle())
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private var directorBanner: some View {
        let fb = camera.framingFeedback
        let good = fb.isFramingGood && !fb.isBlinking && !isSquatNeeded && horizon.isLevel
        let headline: String = {
            if shootingMode == .food {
                let ang = horizon.angleAdvice(for: selectedPose.targetAngle)
                return ang.message ?? "✨ 美食角度完美，直接拍！"
            }
            if isSquatNeeded { return "⬇️ 蹲低一點！俯拍會把腿拍短" }
            return fb.message
        }()

        return VStack(spacing: 2) {
            Text(headline)
                .font(.caption.weight(.bold))
                .foregroundStyle(good ? Color.green : (fb.isBlinking || isSquatNeeded ? Color.red : Color.yellow))
                .multilineTextAlignment(.center)
            Text(shootingMode == .food ? selectedPose.boyfriendScript : fb.subMessage)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.82))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.black.opacity(0.66), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke((good ? Color.green : Color.white.opacity(0.2)), lineWidth: 1)
        )
    }

    private var filterAndZoomDock: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(ColorPreset.allCases) { preset in
                        let active = (selectedPreset == preset)
                        Button {
                            selectedPreset = preset
                        } label: {
                            Text(preset.rawValue)
                                .font(.caption2.weight(active ? .bold : .medium))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(active ? Color.white : Color.black.opacity(0.55), in: Capsule())
                                .foregroundStyle(active ? .black : .white)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }

            HStack(spacing: 10) {
                ForEach(camera.availableZoomSteps, id: \.self) { step in
                    let isSelected = abs(camera.zoomFactor - step) < 0.25
                    Button {
                        camera.setZoom(step)
                    } label: {
                        Text("\(Int(step))x")
                            .font(.caption.weight(.bold))
                            .frame(width: 34, height: 34)
                            .background(isSelected ? Color.pink : Color.black.opacity(0.58), in: Circle())
                            .foregroundStyle(.white)
                    }
                }
            }
        }
    }

    private var bottomShutterBar: some View {
        HStack {
            Button {
                if camera.lastCapturedImage != nil { showPhotoPreview = true }
            } label: {
                Group {
                    if let img = camera.lastCapturedImage {
                        Image(uiImage: img).resizable().scaledToFill()
                    } else {
                        Image(systemName: "photo").foregroundStyle(.white.opacity(0.6))
                    }
                }
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Spacer()

            Button {
                performCapture(reason: nil)
            } label: {
                ZStack {
                    Circle()
                        .stroke(camera.framingFeedback.isBestMoment ? Color.green : Color.white, lineWidth: 4)
                        .frame(width: 74, height: 74)
                    Circle()
                        .fill(camera.isCapturing ? .pink : .white)
                        .frame(width: 60, height: 60)
                }
            }
            .disabled(camera.isCapturing)

            Spacer()

            HStack(spacing: 10) {
                Button {
                    selectedGuide = selectedGuide.next()
                } label: {
                    Image(systemName: selectedGuide.symbolName)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: Circle())
                }

                Button {
                    camera.switchCamera()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath.camera")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: Circle())
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 48))
                .foregroundStyle(.pink)
            Text("需要相機權限")
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text("請前往 iPhone「設定」開啟相機權限，即可使用 17 Pro 原生 AI 攝影導演。")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("前往系統設定") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
        }
    }

    private func evaluateAutoSnap(feedback: FramingFeedback) {
        guard autoSnapEnabled,
              shootingMode != .food,
              !camera.isCapturing,
              feedback.isBestMoment,
              !feedback.isBlinking,
              !isSquatNeeded,
              horizon.isLevel
        else { return }

        guard Date().timeIntervalSince(lastAutoSnapDate) >= 3.0 else { return }
        lastAutoSnapDate = Date()
        performCapture(reason: feedback.isSmiling ? "👑 抓到睜眼自然微笑！已自動搶拍" : "✨ 磁吸目標環滿分！已自動搶拍")
    }

    private func performCapture(reason: String?) {
        withAnimation(.easeOut(duration: 0.06)) { showShutterFlash = true }
        Task {
            try? await Task.sleep(for: .milliseconds(90))
            withAnimation(.easeOut(duration: 0.14)) { showShutterFlash = false }
        }
        camera.capturePhoto(reason: reason)
    }

    private func triggerFocusIndicator(at point: CGPoint) {
        focusPoint = point
        Task {
            try? await Task.sleep(for: .seconds(1.0))
            withAnimation { if focusPoint == point { focusPoint = nil } }
        }
    }
}
