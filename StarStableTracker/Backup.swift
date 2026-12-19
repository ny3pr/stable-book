import SwiftUI
import UniformTypeIdentifiers
import CoreTransferable

struct BackupFile: Codable {
    static let currentVersion = 1

    var version = BackupFile.currentVersion
    var exportedAt = Date()
    var collected: [String]
}

extension BackupFile: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { backup in
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let stamp = ISO8601DateFormatter().string(from: backup.exportedAt).prefix(10)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("StarStableTracker-\(stamp).json")
            try encoder.encode(backup).write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }

    enum ImportError: LocalizedError {
        case unreadable, newerVersion

        var errorDescription: String? {
            switch self {
            case .unreadable: "That file isn't a Star Stable Tracker backup."
            case .newerVersion: "That backup was made by a newer version of the app."
            }
        }
    }

    static func read(from url: URL) throws -> BackupFile {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: url),
              let backup = try? decoder.decode(BackupFile.self, from: data)
        else { throw ImportError.unreadable }
        guard backup.version <= currentVersion else { throw ImportError.newerVersion }
        return backup
    }
}
