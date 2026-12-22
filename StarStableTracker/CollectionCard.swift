import SwiftUI

struct CollectionCard: View {
    let collection: ItemCollection
    let ids: Set<String>

    var body: some View {
        let total = collection.allItems.count
        let have = collection.allItems.filter { ids.contains($0.id) }.count
        let done = have == total && have > 0
        HStack(spacing: 14) {
            Text(Theme.emoji(for: collection.id))
                .font(.system(size: 34))
                .frame(width: 56, height: 56)
                .background(Theme.gold.opacity(0.25), in: Circle())
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(collection.title).font(.headline)
                    Spacer()
                    Text(done ? "Complete 🏆" : "\(have)/\(total)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Theme.saddle)
                }
                HorseshoeProgress(value: have, total: total)
            }
            Image(systemName: "chevron.right").foregroundStyle(Theme.saddle.opacity(0.6))
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.saddle.opacity(0.25), lineWidth: 1.5))
    }
}
