import SwiftUI

struct ConfettiView: View {
    private struct Piece: Identifiable {
        let id = UUID()
        let x: CGFloat
        let size: CGFloat
        let color: Color
        let delay: Double
        let duration: Double
        let spin: Double
        let sway: CGFloat
    }

    private let pieces: [Piece] = {
        let colors: [Color] = [Theme.gold, Theme.forest, Theme.saddle, .red, .pink, .blue]
        return (0..<70).map { _ in
            Piece(
                x: .random(in: 0...1),
                size: .random(in: 7...13),
                color: colors.randomElement()!,
                delay: .random(in: 0...0.8),
                duration: .random(in: 2.0...3.2),
                spin: .random(in: 180...720),
                sway: .random(in: -40...40)
            )
        }
    }()

    @State private var fall = false

    var body: some View {
        GeometryReader { geo in
            ForEach(pieces) { p in
                RoundedRectangle(cornerRadius: 2)
                    .fill(p.color)
                    .frame(width: p.size, height: p.size * 1.6)
                    .rotationEffect(.degrees(fall ? p.spin : 0))
                    .position(x: p.x * geo.size.width + (fall ? p.sway : 0),
                              y: fall ? geo.size.height + 40 : -40)
                    .animation(.easeIn(duration: p.duration).delay(p.delay), value: fall)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear { fall = true }
    }
}
