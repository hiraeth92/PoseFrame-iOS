import Foundation

enum CompositionGuide: String, CaseIterable, Identifiable {
    case ruleOfThirds = "三分法"
    case goldenSpiral = "黃金螺旋"
    case centerCross = "中心十字"
    case off = "關閉"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .ruleOfThirds: return "grid"
        case .goldenSpiral: return "hurricane"
        case .centerCross: return "plus.viewfinder"
        case .off: return "square.slash"
        }
    }

    func next() -> CompositionGuide {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .ruleOfThirds }
        return all[(idx + 1) % all.count]
    }
}
