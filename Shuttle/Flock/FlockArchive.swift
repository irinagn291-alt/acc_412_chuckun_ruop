import Foundation
import Combine

struct Portrait: Codable, Identifiable, Equatable {
    let id: UUID
    let day: Int
    let caption: String
    let challengeReferenceID: UUID?
    let hasVoice: Bool
}

struct Bird: Codable, Identifiable, Equatable {
    static let weeksPerSeason = 13

    let id: UUID
    let name: String
    let firstDay: Int
    var portraits: [Portrait] = []

    var timeline: [Portrait] {
        // With the same date, keep the order in which the portraits were saved.
        portraits.sorted { $0.day < $1.day }
    }

    var firstPortrait: Portrait? { timeline.first }

    func previousPortrait(on day: Int) -> Portrait? {
        timeline.last { $0.day <= day }
    }

    func week(on day: Int) -> Int {
        let start = BirdDay.date(firstDay, calendar: BirdDay.calendar)
        let end = BirdDay.date(day, calendar: BirdDay.calendar)
        let days = BirdDay.calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, days / 7)
    }

    func startOfWeek(_ week: Int) -> Int {
        let start = BirdDay.date(firstDay, calendar: BirdDay.calendar)
        let date = BirdDay.calendar.date(byAdding: .day, value: week * 7, to: start) ?? start
        return DayKey.make(date, calendar: BirdDay.calendar)
    }

    func coverage(season: Int, today: Int) -> [WeekCoverage] {
        let weeks = Dictionary(grouping: portraits) { week(on: $0.day) }
        let currentWeek = week(on: today)
        let first = season * Self.weeksPerSeason
        return (first..<(first + Self.weeksPerSeason)).map { index in
            let count = weeks[index]?.count ?? 0
            let status: WeekCoverage.Status
            if count > 0 {
                status = .photographed(count)
            } else if index < currentWeek {
                status = .missed
            } else {
                status = index == currentWeek ? .current : .upcoming
            }
            return WeekCoverage(id: index, day: startOfWeek(index), status: status)
        }
    }

    var completedSeasons: [Int] {
        let weeksBySeason = Dictionary(grouping: Set(portraits.map { week(on: $0.day) })) {
            $0 / Self.weeksPerSeason
        }
        return weeksBySeason.keys.filter { weeksBySeason[$0]?.count == Self.weeksPerSeason }.sorted()
    }

    func challengeCompleted(in week: Int) -> Bool {
        guard let firstID = firstPortrait?.id else { return false }
        return timeline.dropFirst().contains { $0.challengeReferenceID == firstID && self.week(on: $0.day) == week }
    }
}

struct WeekCoverage: Identifiable, Equatable {
    enum Status: Equatable {
        case photographed(Int), missed, current, upcoming
    }

    let id: Int
    let day: Int
    let status: Status
}

enum BirdDay {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    static var localCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    static var today: Int { key(Date()) }

    static func key(_ date: Date) -> Int { DayKey.make(date, calendar: localCalendar) }

    static func date(_ key: Int, calendar: Calendar = localCalendar) -> Date {
        calendar.date(from: DateComponents(year: key / 10000, month: key / 100 % 100, day: key % 100))!
    }

    static func label(_ key: Int) -> String {
        date(key).formatted(date: .abbreviated, time: .omitted)
    }
}

@MainActor
final class FlockArchive: ObservableObject {
    @Published private(set) var birds: [Bird] = []
    @Published private(set) var loadFailed = false

    private let folder: URL?

    init(folder: URL? = nil) {
        do {
            self.folder = try folder ?? ShuttleArchiveStore.directory().appendingPathComponent("Flock", isDirectory: true)
        } catch {
            self.folder = nil
        }
        reload()
    }

    func reload() {
        do {
            let folder = try directory()
            let file = folder.appendingPathComponent("birds.json")
            birds = FileManager.default.fileExists(atPath: file.path)
                ? try JSONDecoder().decode([Bird].self, from: Data(contentsOf: file))
                : []
            loadFailed = false
        } catch {
            loadFailed = true
        }
    }

    @discardableResult
    func addBird(name: String, firstDay: Int) throws -> Bird {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, firstDay <= BirdDay.today else { throw ArchiveError.invalidEntry }
        let bird = Bird(id: UUID(), name: trimmedName, firstDay: firstDay)
        try save(birds + [bird])
        return bird
    }

    func addPortrait(to birdID: UUID, day: Int, caption: String, photo: Data, voice: URL?, challenge: Bool) throws {
        guard let index = birds.firstIndex(where: { $0.id == birdID }),
              day >= birds[index].firstDay, day <= BirdDay.today, !photo.isEmpty else {
            throw ArchiveError.invalidEntry
        }

        let first = birds[index].firstPortrait
        let reference = challenge ? first.flatMap { $0.day <= day ? $0.id : nil } : nil
        let portrait = Portrait(
            id: UUID(), day: day, caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            challengeReferenceID: reference,
            hasVoice: voice != nil
        )
        let imageFile = try photoURL(portrait)
        let audioFile = try voiceURL(portrait)
        do {
            try photo.write(to: imageFile, options: .atomic)
            if let voice { try FileManager.default.copyItem(at: voice, to: audioFile) }
            var updated = birds
            updated[index].portraits.append(portrait)
            try save(updated)
        } catch {
            try? FileManager.default.removeItem(at: imageFile)
            try? FileManager.default.removeItem(at: audioFile)
            throw error
        }
    }

    func photoURL(_ portrait: Portrait) throws -> URL {
        try directory().appendingPathComponent(portrait.id.uuidString).appendingPathExtension("jpg")
    }

    func voiceURL(_ portrait: Portrait) throws -> URL {
        try directory().appendingPathComponent(portrait.id.uuidString).appendingPathExtension("m4a")
    }

    private func directory() throws -> URL {
        guard let folder else { throw ArchiveError.unavailable }
        return folder
    }

    private func save(_ updated: [Bird]) throws {
        guard !loadFailed else { throw ArchiveError.unavailable }
        let folder = try directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(updated).write(to: folder.appendingPathComponent("birds.json"), options: .atomic)
        birds = updated
    }

    private enum ArchiveError: Error {
        case unavailable, invalidEntry
    }
}
