import SwiftUI

/// 精簡導演卡：預設只顯示「機位」與「台詞」兩行，放在畫面最上方不擋臉；點一下展開全部。
struct DirectorCardView: View {
    let plan: DirectorPlan
    let isThinking: Bool
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            line("📐", plan.cameraPosition.movement, .white, bold: true)
            line("🎬", plan.expressionScript, Color(red: 1.0, green: 0.82, blue: 0.9), bold: false)

            if expanded {
                Divider().overlay(.white.opacity(0.3))
                line("✨", plan.sceneDiagnosis.highlights, .white.opacity(0.9))
                line("🚫", plan.sceneDiagnosis.distractions, .white.opacity(0.9))
                line("💡", plan.sceneDiagnosis.lighting, .white.opacity(0.9))
                line("📱", "\(plan.cameraPosition.height)｜\(plan.cameraPosition.tiltAngle)", .white.opacity(0.9))
                line("🎛", "\(plan.cameraParams.zoom)  EV \(plan.cameraParams.evOffset.map { String(format: "%+.1f", $0) } ?? "-")｜\(plan.cameraParams.colorTone)", .white.opacity(0.9))
                line("💃", plan.poseDirection, Color(red: 1.0, green: 0.82, blue: 0.9))
                line("⏱", plan.shutterTiming, .mint)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if isThinking { ProgressView().tint(.white).padding(8) }
        }
        .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() } }
    }

    @ViewBuilder
    private func line(_ icon: String, _ text: String, _ color: Color, bold: Bool = false) -> some View {
        if !text.trimmingCharacters(in: .whitespaces).isEmpty {
            HStack(alignment: .top, spacing: 6) {
                Text(icon).font(.system(size: 13))
                Text(text)
                    .font(.system(size: 13.5, weight: bold ? .heavy : .semibold))
                    .foregroundStyle(color)
                    .lineLimit(expanded ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
