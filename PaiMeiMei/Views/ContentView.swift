import SwiftUI

struct ContentView: View {
    @StateObject private var camera = CameraService()
    @StateObject private var motion = MotionService()
    @StateObject private var director = DirectorViewModel()
    @State private var toast: String?
    @State private var flash = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if camera.isAuthorized {
                CameraPreviewView(session: camera.session) { camera.focus(at: $0) }
                    .ignoresSafeArea()
            } else {
                permissionView
            }

            LevelOverlayView(motion: motion)

            VStack(spacing: 8) {
                topBar
                if let plan = director.plan {
                    DirectorCardView(plan: plan, isThinking: director.isThinking)
                        .padding(.horizontal, 10)
                } else {
                    hintCard
                }
                Spacer()
                bottomControls
            }
            .padding(.top, 4)

            Color.white.opacity(flash ? 0.7 : 0).ignoresSafeArea().allowsHitTesting(false)

            if let toast {
                Text(toast)
                    .font(.system(size: 14, weight: .bold))
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(.black.opacity(0.75), in: Capsule())
                    .foregroundStyle(.white)
                    .transition(.opacity)
                    .frame(maxHeight: .infinity, alignment: .center)
            }
        }
        .onAppear {
            director.bind(camera: camera, motion: motion)
            camera.start()
            motion.start()
        }
        .onDisappear { camera.stop(); motion.stop() }
        .onChange(of: director.message) { _, m in if let m { show(m); director.message = nil } }
        .onChange(of: camera.lastMessage) { _, m in if let m { show(m) } }
        .onChange(of: camera.savedCount) { _, _ in show("✅ 已存入相簿（\(camera.savedCount)）") }
    }

    // MARK: - 區塊

    private var topBar: some View {
        HStack(spacing: 8) {
            Text("拍美美")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            pill(director.autoPatrol ? "🔄 巡景中" : "🔄 自動巡景", active: director.autoPatrol) {
                director.autoPatrol.toggle()
            }
            pill(director.voiceEnabled ? "🔊" : "🔇", active: director.voiceEnabled) {
                director.voiceEnabled.toggle()
            }
        }
        .padding(.horizontal, 12)
    }

    private var hintCard: some View {
        Text("按下方「🧠 攝影眼」，AI 會看現場給你機位、動作與台詞")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(.black.opacity(0.35), in: Capsule())
    }

    private var bottomControls: some View {
        VStack(spacing: 12) {
            // EV 微調（硬體曝光偏移）
            HStack(spacing: 8) {
                Text("EV").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white.opacity(0.8))
                Slider(value: Binding(get: { Double(camera.evBias) },
                                      set: { camera.setEV(Float($0)) }),
                       in: -2...2)
                    .tint(.yellow)
                Text(String(format: "%+.1f", camera.evBias))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.yellow).frame(width: 36)
            }
            .padding(.horizontal, 22)

            // 焦段（光學鏡頭無縫切換）
            HStack(spacing: 10) {
                ForEach(camera.zoomPresets, id: \.self) { z in
                    let active = abs(camera.displayZoom - z) < 0.2
                    Button { camera.setZoom(z) } label: {
                        Text(z < 1 ? "0.5" : "\(Int(z))x")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .frame(width: 42, height: 42)
                            .background(active ? Color.yellow : Color.black.opacity(0.45), in: Circle())
                            .foregroundStyle(active ? .black : .white)
                    }
                }
                if !camera.zoomPresets.contains(where: { abs($0 - camera.displayZoom) < 0.2 }) {
                    Text(String(format: "%.1fx", camera.displayZoom))
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(.yellow)
                }
            }

            HStack(alignment: .center, spacing: 26) {
                Button { director.askDirector() } label: {
                    Text(director.isThinking ? "看景中…" : "🧠 攝影眼")
                        .font(.system(size: 15, weight: .heavy))
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .background(LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing), in: Capsule())
                        .foregroundStyle(.white)
                }
                .disabled(director.isThinking)

                Button { shoot() } label: {
                    ZStack {
                        Circle().stroke(.white, lineWidth: 4).frame(width: 76, height: 76)
                        Circle().fill(camera.isBursting ? Color.gray : Color.white).frame(width: 62, height: 62)
                    }
                }
                .disabled(camera.isBursting)

                Text("連拍\n×3")
                    .font(.system(size: 12, weight: .bold)).multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.8)).frame(width: 64)
            }
        }
        .padding(.bottom, 14)
        .padding(.top, 10)
        .background(LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom))
    }

    private var permissionView: some View {
        VStack(spacing: 12) {
            Text("需要相機權限").font(.title2.bold())
            Text("請到「設定 > 拍美美 > 相機」開啟後重新打開 App").multilineTextAlignment(.center)
        }
        .foregroundStyle(.white).padding()
    }

    private func pill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .bold))
                .padding(.horizontal, 11).padding(.vertical, 7)
                .background(active ? Color.green.opacity(0.85) : Color.black.opacity(0.45), in: Capsule())
                .foregroundStyle(.white)
        }
    }

    // MARK: - 動作

    private func shoot() {
        camera.captureBurst(count: 3)
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.easeIn(duration: 0.25)) { flash = false }
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func show(_ text: String) {
        withAnimation { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation { if toast == text { toast = nil } }
        }
    }
}
