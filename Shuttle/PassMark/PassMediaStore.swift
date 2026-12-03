import Foundation
import UIKit

/// Writes photo and voice files under Application Support/ShuttleMedia. Names are relative.
enum PassMediaStore {
    enum MediaError: Error {
        case unreadable
        case writeFailed
    }

    static func writeJPEG(_ data: Data) async throws -> String {
        guard let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.82) else {
            throw MediaError.unreadable
        }
        let name = "shu-\(UUID().uuidString).jpg"
        try await write(jpeg, name: name)
        return name
    }

    static func writeVoice(_ source: URL) async throws -> String {
        let name = "shu-\(UUID().uuidString).m4a"
        let data = try await Task.detached(priority: .userInitiated) {
            try Data(contentsOf: source)
        }.value
        try await write(data, name: name)
        try? FileManager.default.removeItem(at: source)
        return name
    }

    static func fileURL(_ name: String) throws -> URL {
        try ShuttleArchiveStore.mediaDirectory().appendingPathComponent(name)
    }

    static func removeAll() throws {
        let folder = try ShuttleArchiveStore.mediaDirectory()
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        for file in files {
            try FileManager.default.removeItem(at: file)
        }
    }

    private static func write(_ data: Data, name: String) async throws {
        let folder = try ShuttleArchiveStore.mediaDirectory()
        let url = folder.appendingPathComponent(name)
        try await Task.detached(priority: .userInitiated) {
            try data.write(to: url, options: .atomic)
        }.value
    }

}
