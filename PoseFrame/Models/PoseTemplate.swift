import Foundation

enum PoseCategory: String, CaseIterable, Identifiable {
    case longLegsStand = "大長腿站姿"
    case cafeLean = "咖啡廳托腮"
    case lookBack = "回眸抓拍"
    case drinkHideFace = "拿飲料顯臉小"
    case foodFlatLay = "90° 整桌俯拍"
    case foodFortyFive = "45° 甜點特寫"
    case foodWithGirl = "人與美食合照"

    var id: String { rawValue }
}

struct PoseTemplate: Identifiable, Equatable {
    let id: String
    let mode: ShootingMode
    let category: PoseCategory
    let title: String
    let boyfriendScript: String
    let expressionCue: String
    let targetAngle: TargetAngleProfile
    let defaultPreset: ColorPreset
    let showFootLine: Bool

    static let allTemplates: [PoseTemplate] = [
        PoseTemplate(
            id: "gf_long_legs",
            mode: .girlfriend,
            category: .longLegsStand,
            title: "大長腿站姿",
            boyfriendScript: "「寶貝前腳往前點地，腳尖對齊底線，看我笑一下！」",
            expressionCue: "表情：微張嘴自然笑・頭微偏 10°",
            targetAngle: .lowAngleLongLegs,
            defaultPreset: .clearJapan,
            showFootLine: true
        ),
        PoseTemplate(
            id: "gf_cafe_lean",
            mode: .girlfriend,
            category: .cafeLean,
            title: "咖啡廳托腮",
            boyfriendScript: "「手肘靠桌輕托下巴，假裝看窗外再突然轉頭看我！」",
            expressionCue: "表情：柔和微笑・眼神帶光",
            targetAngle: .eyeLevelPortrait,
            defaultPreset: .daisyKorea,
            showFootLine: false
        ),
        PoseTemplate(
            id: "gf_look_back",
            mode: .girlfriend,
            category: .lookBack,
            title: "回眸撥髮",
            boyfriendScript: "「往前慢慢走兩步，我數 1、2、3 妳撥一下頭髮回頭笑！」",
            expressionCue: "動作：撥髮瞬間自動連拍最自然",
            targetAngle: .lowAngleLongLegs,
            defaultPreset: .fujiNC,
            showFootLine: true
        ),
        PoseTemplate(
            id: "gf_drink_face",
            mode: .girlfriend,
            category: .drinkHideFace,
            title: "飲料顯臉小",
            boyfriendScript: "「把飲料舉到臉旁邊，稍微嘟嘴或眨眼看鏡頭！」",
            expressionCue: "表情：俏皮眨眼 / 吸管微靠唇邊",
            targetAngle: .eyeLevelPortrait,
            defaultPreset: .clearJapan,
            showFootLine: false
        ),
        PoseTemplate(
            id: "food_45",
            mode: .food,
            category: .foodFortyFive,
            title: "45° 甜點特寫",
            boyfriendScript: "切 2x 焦段靠近主角，讓背景自然虛化更有食慾",
            expressionCue: "秘訣：把最有光澤的主餐放在十字交點",
            targetAngle: .foodFortyFive,
            defaultPreset: .tastyCaramel,
            showFootLine: false
        ),
        PoseTemplate(
            id: "food_90",
            mode: .food,
            category: .foodFlatLay,
            title: "90° 整桌俯拍",
            boyfriendScript: "手機完全放平對準螢幕中央雙圓，避開自己影子",
            expressionCue: "秘訣：餐具斜放、咖啡杯留一角最像網美店",
            targetAngle: .foodFlatLay,
            defaultPreset: .tastyCaramel,
            showFootLine: false
        ),
        PoseTemplate(
            id: "food_with_girl",
            mode: .food,
            category: .foodWithGirl,
            title: "人與美食合照",
            boyfriendScript: "「叉子舉起一塊甜點靠近鏡頭，妳在後面開心笑！」",
            expressionCue: "表情：看食物或看鏡頭都超可愛",
            targetAngle: .eyeLevelPortrait,
            defaultPreset: .daisyKorea,
            showFootLine: false
        )
    ]

    static func templates(for mode: ShootingMode) -> [PoseTemplate] {
        if mode == .autoAI { return allTemplates }
        return allTemplates.filter { $0.mode == mode }
    }
}
