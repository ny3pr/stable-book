import SwiftUI
import SwiftData

@main
struct StarStableTrackerApp: App {
    @AppStorage("appearance") private var appearance = Appearance.system

    var body: some Scene {
        WindowGroup {
            CollectionListView()
                .preferredColorScheme(appearance.colorScheme)
        }
        .modelContainer(for: CollectedItem.self)
    }
}
