import SwiftUI

struct PoseOverlayView: View {
    let template: PoseTemplate
    let opacity: Double
    let isMirrored: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                switch template.category {
                case .longLegsStand:
                    longLegsStandPath(w: w, h: h)
                        .stroke(Color.pink.opacity(0.95), style: strokeStyle)

                case .cafeLean:
                    cafeLeanPath(w: w, h: h)
                        .stroke(Color.pink.opacity(0.95), style: strokeStyle)

                case .lookBack:
                    lookBackPath(w: w, h: h)
                        .stroke(Color.pink.opacity(0.95), style: strokeStyle)

                case .drinkHideFace:
                    drinkHideFacePath(w: w, h: h)
                        .stroke(Color.pink.opacity(0.95), style: strokeStyle)

                case .foodFortyFive:
                    foodFortyFivePath(w: w, h: h)
                        .stroke(Color.orange.opacity(0.95), style: strokeStyle)

                case .foodFlatLay:
                    foodFlatLayPath(w: w, h: h)
                        .stroke(Color.orange.opacity(0.95), style: strokeStyle)

                case .foodWithGirl:
                    foodWithGirlPath(w: w, h: h)
                        .stroke(Color.pink.opacity(0.95), style: strokeStyle)
                }

                // Signature bottom foot-alignment bar to prevent short-leg framing
                if template.showFootLine {
                    VStack(spacing: 4) {
                        Spacer()
                        HStack(spacing: 6) {
                            Rectangle().fill(Color.green.opacity(0.85)).frame(height: 1.5)
                            Text("👠 腳尖貼齊這條線・秒變大長腿")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.green)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.black.opacity(0.65), in: Capsule())
                            Rectangle().fill(Color.green.opacity(0.85)).frame(height: 1.5)
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 54)
                    }
                }
            }
            .opacity(opacity)
            .scaleEffect(x: isMirrored ? -1 : 1, y: 1)
            .animation(.easeInOut(duration: 0.2), value: isMirrored)
        }
        .allowsHitTesting(false)
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round, dash: [7, 5])
    }

    private func longLegsStandPath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            // Leave generous top 1/3 air space, extend legs all the way to bottom foot line
            p.addEllipse(in: CGRect(x: w * 0.43, y: h * 0.28, width: w * 0.14, height: h * 0.12))
            p.move(to: CGPoint(x: w * 0.46, y: h * 0.40))
            p.addCurve(to: CGPoint(x: w * 0.35, y: h * 0.63), control1: CGPoint(x: w * 0.38, y: h * 0.43), control2: CGPoint(x: w * 0.35, y: h * 0.52))
            p.move(to: CGPoint(x: w * 0.54, y: h * 0.40))
            p.addCurve(to: CGPoint(x: w * 0.63, y: h * 0.58), control1: CGPoint(x: w * 0.62, y: h * 0.43), control2: CGPoint(x: w * 0.65, y: h * 0.50))
            // Extended front leg reaching bottom edge
            p.move(to: CGPoint(x: w * 0.43, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.38, y: h * 0.89))
            p.move(to: CGPoint(x: w * 0.57, y: h * 0.58))
            p.addLine(to: CGPoint(x: w * 0.62, y: h * 0.86))
        }
    }

    private func cafeLeanPath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            p.addEllipse(in: CGRect(x: w * 0.39, y: h * 0.22, width: w * 0.22, height: h * 0.19))
            p.move(to: CGPoint(x: w * 0.44, y: h * 0.41))
            p.addCurve(to: CGPoint(x: w * 0.24, y: h * 0.78), control1: CGPoint(x: w * 0.32, y: h * 0.45), control2: CGPoint(x: w * 0.26, y: h * 0.60))
            p.move(to: CGPoint(x: w * 0.56, y: h * 0.41))
            p.addCurve(to: CGPoint(x: w * 0.76, y: h * 0.78), control1: CGPoint(x: w * 0.68, y: h * 0.45), control2: CGPoint(x: w * 0.74, y: h * 0.60))
            // Hand resting gently under chin
            p.move(to: CGPoint(x: w * 0.66, y: h * 0.68))
            p.addQuadCurve(to: CGPoint(x: w * 0.54, y: h * 0.42), control: CGPoint(x: w * 0.63, y: h * 0.52))
            // Cafe table edge
            p.move(to: CGPoint(x: w * 0.15, y: h * 0.78))
            p.addLine(to: CGPoint(x: w * 0.85, y: h * 0.78))
        }
    }

    private func lookBackPath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            p.addEllipse(in: CGRect(x: w * 0.46, y: h * 0.26, width: w * 0.15, height: h * 0.13))
            // Flowing hair sweep cue
            p.move(to: CGPoint(x: w * 0.58, y: h * 0.29))
            p.addQuadCurve(to: CGPoint(x: w * 0.71, y: h * 0.46), control: CGPoint(x: w * 0.69, y: h * 0.34))
            // Turned shoulder & walking stride
            p.move(to: CGPoint(x: w * 0.48, y: h * 0.39))
            p.addCurve(to: CGPoint(x: w * 0.36, y: h * 0.88), control1: CGPoint(x: w * 0.36, y: h * 0.45), control2: CGPoint(x: w * 0.36, y: h * 0.66))
            p.move(to: CGPoint(x: w * 0.57, y: h * 0.39))
            p.addCurve(to: CGPoint(x: w * 0.65, y: h * 0.86), control1: CGPoint(x: w * 0.66, y: h * 0.46), control2: CGPoint(x: w * 0.65, y: h * 0.66))
        }
    }

    private func drinkHideFacePath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            p.addEllipse(in: CGRect(x: w * 0.38, y: h * 0.21, width: w * 0.24, height: h * 0.21))
            // Cup / iced latte next to cheek
            p.addRoundedRect(in: CGRect(x: w * 0.57, y: h * 0.36, width: w * 0.15, height: h * 0.19), cornerSize: CGSize(width: 8, height: 8))
            // Straw
            p.move(to: CGPoint(x: w * 0.64, y: h * 0.36))
            p.addLine(to: CGPoint(x: w * 0.60, y: h * 0.27))
            // Shoulders
            p.move(to: CGPoint(x: w * 0.42, y: h * 0.42))
            p.addQuadCurve(to: CGPoint(x: w * 0.22, y: h * 0.84), control: CGPoint(x: w * 0.26, y: h * 0.52))
            p.move(to: CGPoint(x: w * 0.58, y: h * 0.55))
            p.addQuadCurve(to: CGPoint(x: w * 0.78, y: h * 0.84), control: CGPoint(x: w * 0.74, y: h * 0.64))
        }
    }

    private func foodFortyFivePath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            // Main hero dish plate ellipse at lower-center sweet spot
            p.addEllipse(in: CGRect(x: w * 0.20, y: h * 0.45, width: w * 0.60, height: h * 0.26))
            // Tall drink / coffee glass slightly behind on right third
            p.addRoundedRect(in: CGRect(x: w * 0.64, y: h * 0.23, width: w * 0.18, height: h * 0.24), cornerSize: CGSize(width: 10, height: 10))
        }
    }

    private func foodFlatLayPath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            // Center hero plate
            p.addEllipse(in: CGRect(x: w * 0.27, y: h * 0.33, width: w * 0.46, height: w * 0.46))
            // Top-left coffee cup
            p.addEllipse(in: CGRect(x: w * 0.10, y: h * 0.16, width: w * 0.22, height: w * 0.22))
            // Bottom-right dessert / side plate
            p.addEllipse(in: CGRect(x: w * 0.65, y: h * 0.64, width: w * 0.25, height: w * 0.25))
        }
    }

    private func foodWithGirlPath(w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            // Girl smiling slightly behind in upper-left third
            p.addEllipse(in: CGRect(x: w * 0.26, y: h * 0.18, width: w * 0.20, height: h * 0.18))
            p.move(to: CGPoint(x: w * 0.30, y: h * 0.36))
            p.addQuadCurve(to: CGPoint(x: w * 0.16, y: h * 0.72), control: CGPoint(x: w * 0.18, y: h * 0.46))
            // Foreground cake / coffee hero plate in lower-right
            p.addEllipse(in: CGRect(x: w * 0.46, y: h * 0.56, width: w * 0.40, height: h * 0.20))
        }
    }
}
