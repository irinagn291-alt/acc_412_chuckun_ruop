import Foundation

/// A bead is one day on the thread. Phase is derived by replaying marks, never stored.
enum ShedPhase: String, Codable, Sendable, Equatable {
    case closed
    case open
    case passed
}

/// Immutable facts the fold appends. The thread is the ordered list of these marks.
enum MarkKind: String, Codable, Sendable, Equatable {
    case shed
    case pass
    case slack
    case snarl
    case drift
}

struct ThreadMark: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var kind: MarkKind
    var dayKey: Int
    var caption: String
    var photoFile: String?
    var voiceFile: String?
    var createdAt: Date
}

/// One root record. UserDefaults and the archive file both store this value.
struct ShuttleRootArchive: Codable, Equatable, Sendable {
    var schemaVersion: Int
    var marks: [ThreadMark]
    var onboardingComplete: Bool
    var hapticsEnabled: Bool
    var voicePlaybackEnabled: Bool

    static let currentSchema = 1

    static func empty() -> ShuttleRootArchive {
        ShuttleRootArchive(
            schemaVersion: currentSchema,
            marks: [],
            onboardingComplete: false,
            hapticsEnabled: true,
            voicePlaybackEnabled: true
        )
    }
}

enum DayKey {
    static func make(_ date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: date)
        let parts = calendar.dateComponents([.year, .month, .day], from: start)
        let year = parts.year ?? 0
        let month = parts.month ?? 0
        let day = parts.day ?? 0
        return year * 10000 + month * 100 + day
    }

    static func monthDay(_ key: Int) -> Int {
        key % 10000
    }

    static func year(_ key: Int) -> Int {
        key / 10000
    }
}

enum FoldCommand: Sendable {
    case shed(caption: String, dayKey: Int, at: Date)
    case pass(dayKey: Int, at: Date, photoFile: String?, voiceFile: String?)
    case peel(dayKey: Int, at: Date)
    case driftIfNeeded(today: Int, at: Date)
}

enum FoldRefusal: String, Equatable, Sendable {
    case snarl
    case slack
}

struct FoldResult: Equatable, Sendable {
    var marks: [ThreadMark]
    var refusal: FoldRefusal?
}
