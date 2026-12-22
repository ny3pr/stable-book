import Foundation
import SwiftData

struct CatalogItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let group: String
    let note: String
}

struct ItemCollection: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let items: [CatalogItem]

    var groups: [(name: String, items: [CatalogItem])] {
        var order: [String] = []
        var buckets: [String: [CatalogItem]] = [:]
        for item in items {
            if buckets[item.group] == nil { order.append(item.group) }
            buckets[item.group, default: []].append(item)
        }
        return order.map { ($0, buckets[$0]!) }
    }

    static func == (l: ItemCollection, r: ItemCollection) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

struct Catalog: Codable {
    let collections: [ItemCollection]

    static let shared: Catalog = {
        // ssodb_catalog.json is an optional, personal-use extra (see scripts/gen_ssodb.py).
        let collections = ["catalog", "ssodb_catalog"].flatMap { name -> [ItemCollection] in
            guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let catalog = try? JSONDecoder().decode(Catalog.self, from: data)
            else { return [] }
            return catalog.collections
        }
        return Catalog(collections: collections)
    }()
}

/// Presence of a row means the item is collected.
@Model
final class CollectedItem {
    @Attribute(.unique) var itemID: String

    init(itemID: String) { self.itemID = itemID }
}
