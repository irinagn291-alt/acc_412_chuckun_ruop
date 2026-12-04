import SwiftUI

enum AppIdentity {
    static let displayName = "Chuckun Ruop"
}

@main
struct ShuttleApp: App {
    var body: some Scene {
        WindowGroup {
            LaunchContent {
                #if DEBUG && targetEnvironment(simulator)
                if let key = ReviewLaunch.captureKey {
                    ReviewFlockRoot(key: key)
                } else {
                    FlockRoot()
                }
                #else
                FlockRoot()
                #endif
            }
        }
    }
}

private struct FlockRoot: View {
    @StateObject private var flock = FlockArchive()
    @AppStorage("flock.introductionSeen") private var introductionSeen = false
    @State private var startFirstPortrait = false

    private var hasLegacyDiary: Bool {
        let defaultsData = UserDefaults.standard.data(forKey: ShuttleArchiveStore.defaultsKey)
        guard let folder = try? ShuttleArchiveStore.directory() else { return defaultsData != nil }
        return defaultsData != nil ||
            [ShuttleArchiveStore.fileName, ShuttleArchiveStore.backupName].contains {
                FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path)
            }
    }

    var body: some View {
        if introductionSeen || hasLegacyDiary {
            FlockView(archive: flock, hasLegacyDiary: hasLegacyDiary, startFirstPortrait: startFirstPortrait)
        } else {
            FlockIntroduction { start in
                startFirstPortrait = start
                introductionSeen = true
            }
        }
    }
}
