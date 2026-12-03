import Foundation

/// Disk and UserDefaults projection of the in-memory archive. The UI never calls this.
enum ShuttleArchiveStore: Sendable {
    static let defaultsKey = "shu.archive.v1"
    static let demoKey = "shu.demo.v1"
    static let fileName = "shuttle-root.json"
    static let backupName = "shuttle-root.json.backup"

    struct LoadOutcome: Sendable {
        var archive: ShuttleRootArchive
        var message: String?
    }

    static func directory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let folder = base.appendingPathComponent("Shuttle", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func mediaDirectory() throws -> URL {
        #if DEBUG && targetEnvironment(simulator)
        if ReviewLaunch.captureKey != nil {
            let folder = ReviewLaunch.demoDirectory.appendingPathComponent("ShuttleMedia", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return folder
        }
        #endif
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let folder = base.appendingPathComponent("ShuttleMedia", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func load(defaults: UserDefaults, folder: URL) -> LoadOutcome {
        load(defaultsData: defaults.data(forKey: defaultsKey), folder: folder)
    }

    static func load(defaultsData: Data?, folder: URL) -> LoadOutcome {
        let fileURL = folder.appendingPathComponent(fileName)
        let backupURL = folder.appendingPathComponent(backupName)
        if let archive = decodeFile(at: fileURL) {
            return LoadOutcome(archive: archive, message: nil)
        }
        if let archive = decodeFile(at: backupURL) {
            return LoadOutcome(
                archive: archive,
                message: String(localized: "The diary file was unreadable. The previous copy was restored.")
            )
        }
        if let defaultsData, let archive = decode(defaultsData) {
            return LoadOutcome(archive: archive, message: nil)
        }
        if defaultsData != nil || FileManager.default.fileExists(atPath: fileURL.path) {
            return LoadOutcome(
                archive: .empty(),
                message: String(localized: "The diary could not be read. A new thread was started. Your previous file is kept aside.")
            )
        }
        return LoadOutcome(archive: .empty(), message: nil)
    }

    static func writeFile(_ data: Data, folder: URL) throws {
        let fileURL = folder.appendingPathComponent(fileName)
        let backupURL = folder.appendingPathComponent(backupName)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if decodeFile(at: fileURL) != nil {
            if FileManager.default.fileExists(atPath: backupURL.path) {
                try FileManager.default.removeItem(at: backupURL)
            }
            try FileManager.default.copyItem(at: fileURL, to: backupURL)
        }
        try data.write(to: fileURL, options: .atomic)
    }

    static func save(archive: ShuttleRootArchive, defaults: UserDefaults, folder: URL) throws {
        let data = try encode(archive)
        let fileURL = folder.appendingPathComponent(fileName)
        let backupURL = folder.appendingPathComponent(backupName)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if decodeFile(at: fileURL) != nil {
            if FileManager.default.fileExists(atPath: backupURL.path) {
                try FileManager.default.removeItem(at: backupURL)
            }
            try FileManager.default.copyItem(at: fileURL, to: backupURL)
        }
        try data.write(to: fileURL, options: .atomic)
        defaults.set(data, forKey: defaultsKey)
    }

    static func footprint(folder: URL, media: URL) -> Int64 {
        directorySize(folder) + directorySize(media)
    }

    static func encode(_ archive: ShuttleRootArchive) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(archive)
    }

    static func decode(_ data: Data) -> ShuttleRootArchive? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let version = schemaVersion(in: data) else { return nil }
        guard version == ShuttleRootArchive.currentSchema else { return nil }
        return try? decoder.decode(ShuttleRootArchive.self, from: data)
    }

    private static func schemaVersion(in data: Data) -> Int? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return object["schemaVersion"] as? Int
    }

    private static func decodeFile(at url: URL) -> ShuttleRootArchive? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return decode(data)
    }

    private static func directorySize(_ url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            total += Int64(size)
        }
        return total
    }
}
