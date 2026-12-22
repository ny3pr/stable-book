import SwiftUI
import SwiftData

@main
struct StarStableTrackerApp: App {
    @AppStorage("appearance") private var appearance = Appearance.system
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                CollectionListView()
                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .preferredColorScheme(appearance.colorScheme)
            .task {
                try? await Task.sleep(for: .seconds(2.2))
                withAnimation(.easeInOut(duration: 0.45)) { showSplash = false }
            }
        }
        .modelContainer(for: CollectedItem.self)
    }
}
