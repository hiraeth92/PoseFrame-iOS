import AVFoundation
import Foundation

enum DirectorError: LocalizedError {
    case noFrame
    case server(String)
    case badResponse

    var errorDescription: String? {
        switch self {
        case .noFrame: return "相機還沒準備好，稍後再試"
        case .server(let m): return m
        case .badResponse: return "AI 回覆格式不對，再按一次"
        }
    }
}

/// 呼叫 Cloud Run 後端（API Key 只存在後端環境變數，App 裡沒有任何金鑰）
struct DirectorClient {
    static let endpoint = URL(string: "https://poseframe-camera-585144158910.asia-east1.run.app/api/eye")!

    func analyze(jpeg: Data, zoom: Double, pitch: Double, roll: Double, previous: String?) async throws -> DirectorPlan {
        var req = URLRequest(url: DirectorClient.endpoint, timeoutInterval: 30)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "image": jpeg.base64EncodedString(),
            "zoom": zoom,
            "pitch": pitch,
            "roll": roll,
            "facing": "environment",
            "prev": previous ?? ""
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw DirectorError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let msg = obj["error"] as? String {
                throw DirectorError.server(msg)
            }
            throw DirectorError.server("伺服器忙碌（\(http.statusCode)），稍後再試")
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let plan = try? decoder.decode(DirectorPlan.self, from: data) else {
            throw DirectorError.badResponse
        }
        return plan
    }
}

/// 雲端導演：截圖 → 後端 → 套用焦段/EV/目標傾角 → 語音
@MainActor
final class DirectorViewModel: ObservableObject {
    @Published private(set) var plan: DirectorPlan?
    @Published private(set) var isThinking = false
    @Published var message: String?
    @Published var voiceEnabled = true
    @Published var autoPatrol = false {
        didSet { autoPatrol ? startPatrol() : stopPatrol() }
    }

    private let client = DirectorClient()
    private let synthesizer = AVSpeechSynthesizer()
    private var patrolTask: Task<Void, Never>?
    private weak var camera: CameraService?
    private weak var motion: MotionService?

    func bind(camera: CameraService, motion: MotionService) {
        self.camera = camera
        self.motion = motion
    }

    func askDirector() {
        guard !isThinking, let camera, let motion else { return }
        guard let jpeg = camera.snapshotJPEG() else {
            message = DirectorError.noFrame.localizedDescription
            return
        }
        isThinking = true
        let zoom = Double(camera.displayZoom)
        let pitch = motion.elevationDeg
        let roll = motion.rollDeg
        let previous = plan?.cameraPosition.movement
        Task {
            defer { isThinking = false }
            do {
                let result = try await client.analyze(jpeg: jpeg, zoom: zoom, pitch: pitch, roll: roll, previous: previous)
                apply(result)
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func apply(_ p: DirectorPlan) {
        plan = p
        // 1) 自動套用焦段（硬體光學切換）與 EV
        if let z = p.zoomValue { camera?.setZoom(CGFloat(z)) }
        if let ev = p.evValue { camera?.setEV(Float(ev)) }
        // 2) 目標傾角同步到水平儀
        motion?.tiltTarget = p.tiltTargetDegrees
        // 3) 語音：機位移動 + 導演台詞
        speak(p.spokenText)
    }

    func speak(_ text: String) {
        guard voiceEnabled, !text.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "zh-TW")
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 1.05
        synthesizer.speak(u)
    }

    private func startPatrol() {
        patrolTask?.cancel()
        patrolTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if !self.isThinking { self.askDirector() }
                try? await Task.sleep(nanoseconds: 6_000_000_000)
            }
        }
    }

    private func stopPatrol() {
        patrolTask?.cancel()
        patrolTask = nil
    }
}
