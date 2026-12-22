import SwiftUI

struct SplashView: View {
    // Must match LaunchBackground in Assets.xcassets so the system launch screen blends into this view.
    static let background = Color(red: 0.40, green: 0.24, blue: 0.12)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draw: CGFloat = 0
    @State private var starIn = false
    @State private var titleIn = false

    var body: some View {
        ZStack {
            Self.background.ignoresSafeArea()
            VStack(spacing: 30) {
                ZStack {
                    HorseshoeShape()
                        .trim(from: 0, to: draw)
                        .stroke(
                            LinearGradient(colors: [Color(red: 0.97, green: 0.80, blue: 0.35),
                                                    Color(red: 0.90, green: 0.68, blue: 0.20)],
                                           startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 36, lineCap: .round, lineJoin: .round))
                        .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
                    HorseshoeShape(nailHoles: true)
                        .fill(Self.background)
                        .opacity(draw >= 1 ? 1 : 0)
                    StarShape()
                        .fill(Color(red: 0.99, green: 0.93, blue: 0.70))
                        .frame(width: 64, height: 64)
                        .offset(y: -6)
                        .scaleEffect(starIn ? 1 : 0.1)
                        .opacity(starIn ? 1 : 0)
                }
                .frame(width: 200, height: 200)

                VStack(spacing: 6) {
                    Text("Stable Book")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color(red: 0.99, green: 0.95, blue: 0.85))
                    Text("Your Star Stable collection")
                        .font(.system(.subheadline, design: .rounded, weight: .medium))
                        .foregroundStyle(Color(red: 0.99, green: 0.95, blue: 0.85).opacity(0.75))
                }
                .opacity(titleIn ? 1 : 0)
                .offset(y: titleIn ? 0 : 14)
            }
        }
        .onAppear {
            if reduceMotion {
                draw = 1; starIn = true; titleIn = true
                return
            }
            withAnimation(.easeInOut(duration: 0.9)) { draw = 1 }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.8)) { starIn = true }
            withAnimation(.easeOut(duration: 0.5).delay(1.0)) { titleIn = true }
        }
    }
}

/// An open-topped horseshoe; with `nailHoles` the path is the six nail holes instead of the shoe.
private struct HorseshoeShape: Shape {
    var nailHoles = false

    func path(in rect: CGRect) -> Path {
        let radius = rect.width * 0.34
        let center = CGPoint(x: rect.midX, y: rect.midY + rect.height * 0.08)
        func point(_ degrees: Double) -> CGPoint {
            let a = degrees * .pi / 180
            return CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
        }
        var path = Path()
        if nailHoles {
            for degrees in [5.0, 40, 75, 105, 140, 175] {
                let p = point(degrees)
                path.addEllipse(in: CGRect(x: p.x - 4.5, y: p.y - 4.5, width: 9, height: 9))
            }
        } else {
            // In SwiftUI's flipped coordinates 90 degrees is straight down, so -30...210 leaves the top open.
            let steps = 120
            for i in 0...steps {
                let p = point(-30 + 240 * Double(i) / Double(steps))
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
        }
        return path
    }
}

private struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let outer = rect.width / 2
        var path = Path()
        for i in 0..<10 {
            let r = i % 2 == 0 ? outer : outer * 0.43
            let a = -Double.pi / 2 + Double(i) * Double.pi / 5
            let p = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }
}

#Preview { SplashView() }
