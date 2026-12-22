import SwiftUI
import SwiftData

/// Second level for collections that are split by category, e.g. Clothes -> Tops, Pants, Accessories.
struct SubcategoryListView: View {
    let collection: ItemCollection
    @Query private var collected: [CollectedItem]

    var body: some View {
        let ids = Set(collected.map(\.itemID))
        ScrollView {
            VStack(spacing: 16) {
                ForEach(collection.subcollections ?? []) { child in
                    NavigationLink(value: child) { CollectionCard(collection: child, ids: ids) }
                        .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .background(Theme.cream.ignoresSafeArea())
        .foregroundStyle(Theme.ink)
        .fontDesign(.rounded)
        .tint(Theme.forest)
        .navigationTitle(collection.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
