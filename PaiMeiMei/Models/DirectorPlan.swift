import Foundation

// MARK: - 容錯解碼輔助（模型偶爾會把數字寫成字串，或漏欄位）
extension KeyedDecodingContainer {
    func flexString(_ key: Key) -> String {
        if let s = try? decode(String.self, forKey: key) { return s }
        if let d = try? decode(Double.self, forKey: key) { return String(d) }
        return ""
    }

    func flexDouble(_ key: Key) -> Double? {
        if let d = try? decode(Double.self, forKey: key) { return d }
        if let s = try? decode(String.self, forKey: key) {
            return DirectorPlan.firstNumber(in: s)
        }
        return nil
    }
}

/// 後端回傳的「6 維度網圖現場導演」結構
struct DirectorPlan: Decodable, Equatable {

    struct SceneDiagnosis: Decodable, Equatable {
        var highlights = ""
        var distractions = ""
        var lighting = ""
        enum CodingKeys: String, CodingKey { case highlights, distractions, lighting }
        init() {}
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            highlights = c.flexString(.highlights)
            distractions = c.flexString(.distractions)
            lighting = c.flexString(.lighting)
        }
    }

    struct CameraPosition: Decodable, Equatable {
        var movement = ""
        var height = ""
        var tiltAngle = ""
        enum CodingKeys: String, CodingKey { case movement, height, tiltAngle }
        init() {}
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            movement = c.flexString(.movement)
            height = c.flexString(.height)
            tiltAngle = c.flexString(.tiltAngle)
        }
    }

    struct CameraParams: Decodable, Equatable {
        var zoom = "1x"
        var evOffset: Double?
        var colorTone = ""
        var reason = ""
        enum CodingKeys: String, CodingKey { case zoom, evOffset, colorTone, reason }
        init() {}
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            zoom = c.flexString(.zoom)
            evOffset = c.flexDouble(.evOffset)
            colorTone = c.flexString(.colorTone)
            reason = c.flexString(.reason)
        }
    }

    var sceneDiagnosis = SceneDiagnosis()
    var cameraPosition = CameraPosition()
    var cameraParams = CameraParams()
    var poseDirection = ""
    var expressionScript = ""
    var shutterTiming = ""

    enum CodingKeys: String, CodingKey {
        case sceneDiagnosis, cameraPosition, cameraParams
        case poseDirection, expressionScript, shutterTiming
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sceneDiagnosis = (try? c.decode(SceneDiagnosis.self, forKey: .sceneDiagnosis)) ?? SceneDiagnosis()
        cameraPosition = (try? c.decode(CameraPosition.self, forKey: .cameraPosition)) ?? CameraPosition()
        cameraParams = (try? c.decode(CameraParams.self, forKey: .cameraParams)) ?? CameraParams()
        poseDirection = c.flexString(.poseDirection)
        expressionScript = c.flexString(.expressionScript)
        shutterTiming = c.flexString(.shutterTiming)
    }

    // MARK: - 解析後的硬體指令

    /// 建議焦段（0.5 / 1 / 2 / 3 …），解析失敗回傳 nil
    var zoomValue: Double? {
        guard let v = DirectorPlan.firstNumber(in: cameraParams.zoom), v > 0 else { return nil }
        return min(max(v, 0.5), 8)
    }

    /// 建議 EV，限制在 -0.7 ~ +0.7
    var evValue: Double? {
        guard let v = cameraParams.evOffset else { return nil }
        return min(max(v, -0.7), 0.7)
    }

    /// 目標俯仰角（度）：仰拍為正、俯拍為負、水平為 0。解析不出來回傳 nil
    var tiltTargetDegrees: Double? {
        let t = cameraPosition.tiltAngle
        let number = DirectorPlan.firstNumber(in: t)
        if let n = number.map({ abs($0) }) {
            if t.contains("俯") || t.contains("下") { return -min(n, 90) }
            if t.contains("仰") || t.contains("上") { return min(n, 90) }
            if t.contains("水平") || t.contains("平視") { return 0 }
            return nil
        }
        if t.contains("水平") || t.contains("平視") || t.contains("切齊") { return 0 }
        return nil
    }

    /// 要用語音唸出的內容：機位移動 + 導演台詞
    var spokenText: String {
        var parts: [String] = []
        if !cameraPosition.movement.isEmpty { parts.append(cameraPosition.movement) }
        if !expressionScript.isEmpty { parts.append(expressionScript) }
        return parts.joined(separator: "。")
    }

    static func firstNumber(in text: String) -> Double? {
        var buf = ""
        for ch in text {
            if ch.isNumber || (ch == "." && !buf.isEmpty) {
                buf.append(ch)
            } else if !buf.isEmpty {
                break
            } else if ch == "-" || ch == "+" {
                continue
            }
        }
        return Double(buf)
    }
}
