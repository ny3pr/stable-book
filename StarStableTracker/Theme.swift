import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

private func dynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
    #if canImport(UIKit)
    Color(UIColor { traits in
        let c = traits.userInterfaceStyle == .dark ? dark : light
        return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
    })
    #else
    Color(NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let c = isDark ? dark : light
        return NSColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
    })
    #endif
}

enum Theme {
    static let saddle = dynamic(light: (0.55, 0.33, 0.18), dark: (0.80, 0.62, 0.42))
    static let cream = dynamic(light: (0.98, 0.95, 0.88), dark: (0.12, 0.09, 0.07))
    static let card = dynamic(light: (1.0, 0.99, 0.95), dark: (0.19, 0.15, 0.11))
    static let forest = dynamic(light: (0.20, 0.40, 0.27), dark: (0.47, 0.74, 0.57))
    static let gold = dynamic(light: (0.90, 0.68, 0.20), dark: (0.95, 0.75, 0.30))
    static let ink = dynamic(light: (0.25, 0.16, 0.10), dark: (0.96, 0.92, 0.84))

    static func emoji(for collectionID: String) -> String {
        switch collectionID {
        case "fallen_stars": "⭐️"
        case "spiders": "🕷️"
        case "miniature_donkeys": "🫏"
        case "toy_postcards": "📮"
        case "ssodb-horses": "🐎"
        case "ssodb-horses-magic": "✨"
        case "ssodb-equipment": "🏇"
        case "ssodb-clothes": "👚"
        case "ssodb-clothes-helmet": "⛑️"
        case "ssodb-clothes-tops": "👕"
        case "ssodb-clothes-gloves": "🧤"
        case "ssodb-clothes-pants": "👖"
        case "ssodb-clothes-shoes": "👢"
        case "ssodb-accessories": "🕶️"
        case "ssodb-pets": "🐾"
        case "ssodb-hairstyles": "💇"
        case "ssodb-makeup": "💄"
        case "ssodb-bags": "🎒"
        case "ssodb-decorations": "🎀"
        default: "🐎"
        }
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct ThemedBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(Theme.cream.ignoresSafeArea())
            .tint(Theme.forest)
            .foregroundStyle(Theme.ink)
            .fontDesign(.rounded)
    }
}

extension View {
    func themed() -> some View { modifier(ThemedBackground()) }
}

struct HorseshoeProgress: View {
    let value: Int
    let total: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.saddle.opacity(0.15))
                Capsule()
                    .fill(LinearGradient(colors: [Theme.gold, Theme.forest], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(value) / CGFloat(max(total, 1)))
            }
        }
        .frame(height: 10)
    }
}
