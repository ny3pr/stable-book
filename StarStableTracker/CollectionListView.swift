import SwiftUI
import SwiftData

struct CollectionListView: View {
    @Environment(\.modelContext) private var context
    @Query private var collected: [CollectedItem]
    @AppStorage("appearance") private var appearance = Appearance.system
    @State private var importing = false
    @State private var message: String?

    var body: some View {
        let ids = Set(collected.map(\.itemID))
        let all = Catalog.shared.collections.flatMap(\.items)
        let have = all.filter { ids.contains($0.id) }.count

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header(have: have, total: all.count)
                    ForEach(Catalog.shared.collections) { collection in
                        NavigationLink(value: collection) { card(collection, ids: ids) }
                            .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(Theme.cream.ignoresSafeArea())
            .foregroundStyle(Theme.ink)
            .fontDesign(.rounded)
            .tint(Theme.forest)
            .navigationTitle("Stable Book")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { menu(ids: ids) } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                importBackup(result)
            }
            .alert("Backup", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(message ?? "") }
            .navigationDestination(for: ItemCollection.self) { ItemListView(collection: $0) }
        }
    }

    private func menu(ids: Set<String>) -> some View {
        Menu {
            Picker("Appearance", selection: $appearance) {
                ForEach(Appearance.allCases) { Text($0.label).tag($0) }
            }
            Section("Backup") {
                ShareLink(item: BackupFile(collected: ids.sorted()),
                          preview: SharePreview("Star Stable Tracker backup")) {
                    Label("Export progress", systemImage: "square.and.arrow.up")
                }
                Button { importing = true } label: {
                    Label("Import progress", systemImage: "square.and.arrow.down")
                }
            }
        } label: {
            Image(systemName: "gearshape.fill").foregroundStyle(Theme.saddle)
        }
    }

    // Import adds to existing progress; it never removes anything already ticked.
    private func importBackup(_ result: Result<URL, Error>) {
        do {
            let backup = try BackupFile.read(from: try result.get())
            let known = Set(Catalog.shared.collections.flatMap(\.items).map(\.id))
            let existing = Set(collected.map(\.itemID))
            let new = Set(backup.collected).intersection(known).subtracting(existing)
            new.forEach { context.insert(CollectedItem(itemID: $0)) }
            message = new.isEmpty ? "Nothing new to import." : "Imported \(new.count) new item\(new.count == 1 ? "" : "s")."
        } catch {
            message = error.localizedDescription
        }
    }

    private func header(have: Int, total: Int) -> some View {
        VStack(spacing: 10) {
            Text("🐎").font(.system(size: 52))
            Text("\(have) of \(total) found")
                .font(.system(.title2, design: .rounded, weight: .heavy))
            HorseshoeProgress(value: have, total: total)
            Text("Keep riding around Jorvik!")
                .font(.footnote)
                .foregroundStyle(Theme.saddle)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [Theme.gold.opacity(0.35), Theme.card], startPoint: .top, endPoint: .bottom),
            in: RoundedRectangle(cornerRadius: 24)
        )
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.saddle.opacity(0.35), lineWidth: 2))
    }

    private func card(_ collection: ItemCollection, ids: Set<String>) -> some View {
        let have = collection.items.filter { ids.contains($0.id) }.count
        let done = have == collection.items.count && have > 0
        return HStack(spacing: 14) {
            Text(Theme.emoji(for: collection.id))
                .font(.system(size: 34))
                .frame(width: 56, height: 56)
                .background(Theme.gold.opacity(0.25), in: Circle())
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(collection.title).font(.headline)
                    Spacer()
                    Text(done ? "Complete 🏆" : "\(have)/\(collection.items.count)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Theme.saddle)
                }
                HorseshoeProgress(value: have, total: collection.items.count)
            }
            Image(systemName: "chevron.right").foregroundStyle(Theme.saddle.opacity(0.6))
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.saddle.opacity(0.25), lineWidth: 1.5))
    }
}
