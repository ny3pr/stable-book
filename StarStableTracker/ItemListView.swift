import SwiftUI
import SwiftData

private enum Filter: String, CaseIterable, Identifiable {
    case all = "All", missing = "Missing", have = "Have"
    var id: String { rawValue }
}

struct ItemListView: View {
    let collection: ItemCollection

    @Environment(\.modelContext) private var context
    @Query private var collected: [CollectedItem]
    @State private var search = ""
    @State private var filter = Filter.all
    @State private var showConfetti = false

    private var haveCount: Int {
        let ids = Set(collected.map(\.itemID))
        return collection.items.filter { ids.contains($0.id) }.count
    }

    var body: some View {
        let ids = Set(collected.map(\.itemID))
        List {
            Section {
                VStack(spacing: 10) {
                    HStack {
                        Text("\(haveCount) of \(collection.items.count) collected")
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundStyle(Theme.saddle)
                        Spacer()
                    }
                    HorseshoeProgress(value: haveCount, total: collection.items.count)
                    Picker("Filter", selection: $filter) {
                        ForEach(Filter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)
            }
            .listRowSeparator(.hidden)
            ForEach(collection.groups, id: \.name) { group in
                let rows = group.items.filter { matches($0, owned: ids.contains($0.id)) }
                if !rows.isEmpty {
                    Section {
                        ForEach(rows) { item in
                            row(item, owned: ids.contains(item.id))
                                .listRowBackground(ids.contains(item.id) ? Theme.gold.opacity(0.22) : Theme.card)
                        }
                    } header: {
                        let have = group.items.filter { ids.contains($0.id) }.count
                        Text("\(group.name) · \(have)/\(group.items.count)")
                            .font(.system(.subheadline, design: .rounded, weight: .bold))
                            .foregroundStyle(Theme.forest)
                            .textCase(nil)
                    }
                }
            }
        }
        .overlay { if isEmpty(ids) { emptyState } }
        .navigationTitle(collection.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .searchable(text: $search)
        .themed()
        .overlay { if showConfetti { ConfettiView() } }
        .overlay(alignment: .top) {
            if showConfetti {
                Text("🏆 \(collection.title) complete!")
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Theme.gold, in: Capsule())
                    .foregroundStyle(.black)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.success, trigger: showConfetti) { _, new in new }
        .onChange(of: haveCount) { old, new in
            guard new > old, new == collection.items.count else { return }
            withAnimation { showConfetti = true }
            Task {
                try? await Task.sleep(for: .seconds(4))
                withAnimation { showConfetti = false }
            }
        }
    }

    private func isEmpty(_ ids: Set<String>) -> Bool {
        !collection.items.contains { matches($0, owned: ids.contains($0.id)) }
    }

    @ViewBuilder private var emptyState: some View {
        if !search.isEmpty {
            ContentUnavailableView.search(text: search)
        } else if filter == .missing {
            ContentUnavailableView("All collected! 🏆", systemImage: "star.circle.fill",
                                   description: Text("Nothing left to find here."))
        } else {
            ContentUnavailableView("Nothing collected yet", systemImage: "circle.dashed",
                                   description: Text("Tap an item in All to mark it as collected."))
        }
    }

    private func matches(_ item: CatalogItem, owned: Bool) -> Bool {
        switch filter {
        case .all: break
        case .missing: if owned { return false }
        case .have: if !owned { return false }
        }
        guard !search.isEmpty else { return true }
        return item.name.localizedCaseInsensitiveContains(search)
            || item.group.localizedCaseInsensitiveContains(search)
            || item.note.localizedCaseInsensitiveContains(search)
    }

    private func row(_ item: CatalogItem, owned: Bool) -> some View {
        Button { toggle(item, owned: owned) } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: owned ? "star.circle.fill" : "circle")
                    .foregroundStyle(owned ? Theme.gold : Theme.saddle.opacity(0.5))
                    .imageScale(.large)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).foregroundStyle(Theme.ink)
                    if !item.note.isEmpty {
                        Text(item.note).font(.caption).foregroundStyle(Theme.saddle)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(owned ? "Collected" : "Not collected")
        .sensoryFeedback(.selection, trigger: owned)
    }

    private func toggle(_ item: CatalogItem, owned: Bool) {
        if owned {
            collected.filter { $0.itemID == item.id }.forEach(context.delete)
        } else {
            context.insert(CollectedItem(itemID: item.id))
        }
    }
}
