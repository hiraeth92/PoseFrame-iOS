import Foundation

enum ShootingMode: String, CaseIterable, Identifiable {
    case autoAI = "AI 導演"
    case girlfriend = "拍女友"
    case food = "拍美食"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .autoAI: return "wand.and.stars"
        case .girlfriend: return "sparkles"
        case .food: return "fork.knife"
        }
    }
}

enum ColorPreset: String, CaseIterable, Identifiable {
    case clearJapan = "日雜清透"
    case daisyKorea = "韓系小雛菊"
    case fujiNC = "富士 NC"
    case pacificBlue = "東洋海鹽藍"
    case tastyCaramel = "焦糖食慾"
    case retroCCD = "復古 CCD"
    case original = "原圖"

    var id: String { rawValue }
}

enum TargetAngleProfile: Equatable {
    case lowAngleLongLegs
    case eyeLevelPortrait
    case foodFortyFive
    case foodFlatLay
}
