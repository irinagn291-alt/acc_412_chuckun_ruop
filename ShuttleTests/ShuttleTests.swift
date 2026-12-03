import XCTest
import PDFKit
import UIKit
@testable import Shuttle

final class ShuttleTests: XCTestCase {
    private let day = 20261021

    func testShedThenPassSeatsWarpAndCloses() {
        let opened = ShedFoldReducer.apply(.shed(caption: "Rain", dayKey: day, at: Date()), marks: [])
        XCTAssertNil(opened.refusal)
        XCTAssertEqual(ShedFoldReducer.phase(marks: opened.marks, dayKey: day), .open)
        let seated = ShedFoldReducer.apply(
            .pass(dayKey: day, at: Date(), photoFile: "a.jpg", voiceFile: nil),
            marks: opened.marks
        )
        XCTAssertNil(seated.refusal)
        XCTAssertEqual(ShedFoldReducer.phase(marks: seated.marks, dayKey: day), .closed)
        XCTAssertEqual(ShedFoldReducer.warpCount(marks: seated.marks, dayKey: day), 1)
        XCTAssertEqual(seated.marks.last?.kind, .pass)
        XCTAssertEqual(seated.marks.last?.photoFile, "a.jpg")
        XCTAssertEqual(seated.marks.last?.caption, "Rain")
    }

    func testEmptyShedIsBareAndPassWritesSlack() {
        XCTAssertTrue(ShedFoldReducer.isBare(marks: []))
        let slack = ShedFoldReducer.apply(.pass(dayKey: day, at: Date(), photoFile: nil, voiceFile: nil), marks: [])
        XCTAssertEqual(slack.refusal, .slack)
        XCTAssertEqual(slack.marks.last?.kind, .slack)
        XCTAssertEqual(ShedFoldReducer.phase(marks: slack.marks, dayKey: day), .closed)
        XCTAssertEqual(ShedFoldReducer.warpCount(marks: slack.marks, dayKey: day), 0)
    }

    func testSnarlRefusesSecondShedWhileOpen() {
        let opened = ShedFoldReducer.apply(.shed(caption: "One", dayKey: day, at: Date()), marks: [])
        let snarled = ShedFoldReducer.apply(.shed(caption: "Two", dayKey: day, at: Date()), marks: opened.marks)
        XCTAssertEqual(snarled.refusal, .snarl)
        XCTAssertEqual(snarled.marks.last?.kind, .snarl)
        XCTAssertEqual(ShedFoldReducer.phase(marks: snarled.marks, dayKey: day), .open)
        XCTAssertEqual(snarled.marks.filter { $0.kind == .shed }.count, 1)
    }

    func testPeelReopensOnlyWhenNoOtherPassRemains() {
        var marks = ShedFoldReducer.apply(.shed(caption: "A", dayKey: day, at: Date()), marks: []).marks
        marks = ShedFoldReducer.apply(.pass(dayKey: day, at: Date(), photoFile: nil, voiceFile: nil), marks: marks).marks
        let peeled = ShedFoldReducer.apply(.peel(dayKey: day, at: Date()), marks: marks)
        XCTAssertEqual(ShedFoldReducer.phase(marks: peeled.marks, dayKey: day), .open)
        XCTAssertEqual(ShedFoldReducer.warpCount(marks: peeled.marks, dayKey: day), 0)

        var twice = peeled.marks
        twice = ShedFoldReducer.apply(.pass(dayKey: day, at: Date(), photoFile: nil, voiceFile: nil), marks: twice).marks
        twice = ShedFoldReducer.apply(.shed(caption: "B", dayKey: day, at: Date()), marks: twice).marks
        twice = ShedFoldReducer.apply(.pass(dayKey: day, at: Date(), photoFile: nil, voiceFile: nil), marks: twice).marks
        let kept = ShedFoldReducer.apply(.peel(dayKey: day, at: Date()), marks: twice)
        XCTAssertEqual(ShedFoldReducer.warpCount(marks: kept.marks, dayKey: day), 1)
        XCTAssertEqual(ShedFoldReducer.phase(marks: kept.marks, dayKey: day), .closed)
    }

    func testDriftWritesOnceAndOnThisDayMatchesPriorYear() {
        let yesterday = 20261020
        let marks = ShedFoldReducer.apply(.shed(caption: "Late", dayKey: yesterday, at: Date()), marks: []).marks
        let drifted = ShedFoldReducer.apply(.driftIfNeeded(today: day, at: Date()), marks: marks)
        XCTAssertEqual(drifted.marks.filter { $0.kind == .drift }.count, 1)
        XCTAssertEqual(ShedFoldReducer.phase(marks: drifted.marks, dayKey: yesterday), .closed)
        let again = ShedFoldReducer.apply(.driftIfNeeded(today: day, at: Date()), marks: drifted.marks)
        XCTAssertEqual(again.marks.filter { $0.kind == .drift }.count, 1)

        let prior = ThreadMark(
            id: UUID(),
            kind: .pass,
            dayKey: 20251021,
            caption: "Last year",
            photoFile: nil,
            voiceFile: nil,
            createdAt: Date()
        )
        let sameYear = ThreadMark(
            id: UUID(),
            kind: .pass,
            dayKey: day,
            caption: "Today",
            photoFile: nil,
            voiceFile: nil,
            createdAt: Date()
        )
        let hits = OnThisDayMatcher.matches(marks: [prior, sameYear], today: day)
        XCTAssertEqual(hits.map(\.id), [prior.id])
        XCTAssertEqual(ShedFoldReducer.clothDensity(marks: [prior, sameYear])[20251021], 1)
    }

    func testSeedLeavesPassLive() {
        let now = Date()
        let archive = DemoSeed.archive(now: now)
        let key = DayKey.make(now)
        XCTAssertTrue(archive.onboardingComplete)
        XCTAssertEqual(ShedFoldReducer.phase(marks: archive.marks, dayKey: key), .open)
        XCTAssertFalse(OnThisDayMatcher.matches(marks: archive.marks, today: key).isEmpty)
    }

    func testArchiveRoundTrip() throws {
        let suite = "shu.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var archive = ShuttleRootArchive.empty()
        archive.onboardingComplete = true
        archive.marks = ShedFoldReducer.apply(.shed(caption: "Kept", dayKey: day, at: Date()), marks: []).marks
        try ShuttleArchiveStore.save(archive: archive, defaults: defaults, folder: folder)
        let loaded = ShuttleArchiveStore.load(defaults: defaults, folder: folder)
        XCTAssertEqual(loaded.archive.marks.first?.caption, "Kept")
        XCTAssertNil(loaded.message)
    }

    func testCorruptArchiveFallsBack() throws {
        let suite = "shu.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var good = ShuttleRootArchive.empty()
        good.marks = [ThreadMark(id: UUID(), kind: .pass, dayKey: day, caption: "Backup", photoFile: nil, voiceFile: nil, createdAt: Date())]
        let data = try ShuttleArchiveStore.encode(good)
        try data.write(to: folder.appendingPathComponent("shuttle-root.json.backup"), options: .atomic)
        try Data("not-json".utf8).write(to: folder.appendingPathComponent("shuttle-root.json"), options: .atomic)
        let loaded = ShuttleArchiveStore.load(defaults: defaults, folder: folder)
        XCTAssertEqual(loaded.archive.marks.first?.caption, "Backup")
        XCTAssertNotNil(loaded.message)
    }

    func testOLSSlopeMeetsCOSCBound() {
        // OLS s/day on a straight line. COSC |dev|<=4.
        let slope = olsSlope(xs: [0, 1, 2, 3], ys: [0, 0.5, 1, 1.5])
        XCTAssertEqual(slope, 0.5, accuracy: 0.0001)
        XCTAssertLessThanOrEqual(abs(slope), 4)
    }

    func testReviewLaunchParser() {
        XCTAssertEqual(ReviewLaunch.screen(from: ["Shuttle", "-ReviewScreen", "goals"]), "goals")
        XCTAssertEqual(ReviewLaunch.screen(from: ["Shuttle", "-ReviewScreen", "log"]), "log")
        XCTAssertNil(ReviewLaunch.screen(from: ["Shuttle"]))
        XCTAssertNil(ReviewLaunch.screen(from: ["Shuttle", "-ReviewScreen"]))
    }
}

private func olsSlope(xs: [Double], ys: [Double]) -> Double {
    let count = Double(xs.count)
    guard count > 1, xs.count == ys.count else { return 0 }
    let meanX = xs.reduce(0, +) / count
    let meanY = ys.reduce(0, +) / count
    var num = 0.0
    var den = 0.0
    for index in xs.indices {
        let dx = xs[index] - meanX
        num += dx * (ys[index] - meanY)
        den += dx * dx
    }
    guard den != 0 else { return 0 }
    return num / den
}

final class FlockTests: XCTestCase {
    func testTierOneLanguageResolutionAndPromptParity() throws {
        let bundle = Bundle.main
        let expected = [
            "en-US": "en", "en-GB": "en-GB", "en-CA": "en-CA", "en-AU": "en-AU",
            "fr-FR": "fr", "fr-CA": "fr-CA", "de-DE": "de", "it-IT": "it", "nl-NL": "nl",
            "ja-JP": "ja", "ko-KR": "ko", "sv-SE": "sv", "da-DK": "da", "nb-NO": "nb",
            "fi-FI": "fi", "ru-RU": "ru", "es-MX": "en"
        ]
        XCTAssertEqual(bundle.developmentLocalization, "en")
        let available = bundle.localizations.filter { $0 != "Base" }
        for (requested, localization) in expected {
            let result = Bundle.preferredLocalizations(from: available, forPreferences: [requested, "en-US"])
            XCTAssertEqual(result.first, localization, requested)
        }
        let prompts = Set((PortraitPrompts.assignments + PortraitPrompts.observations).map { "portrait.\($0.id)" })
        for locale in Set(expected.values) {
            let stringsURL = bundle.bundleURL.appendingPathComponent("\(locale).lproj/PortraitContent.strings")
            let data = try Data(contentsOf: stringsURL)
            let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
            let translated = try XCTUnwrap(plist as? [String: String])
            XCTAssertEqual(Set(translated.keys), prompts, locale)
            XCTAssertTrue(translated.values.allSatisfy { !$0.isEmpty }, locale)
        }
    }

    func testCanonicalAppNameMatchesEachBuiltLocalization() throws {
        let expected = Array("Chuckun Ruop".utf8)
        XCTAssertEqual(Array(AppIdentity.displayName.utf8), expected)
        let phone = Bundle.main
        let watchURL = phone.bundleURL.appendingPathComponent("Watch/ShuttleWatch.app")
        let bundles = [phone, try XCTUnwrap(Bundle(url: watchURL))]
        for bundle in bundles {
            let displayName = try XCTUnwrap(bundle.infoDictionary?["CFBundleDisplayName"] as? String)
            XCTAssertEqual(Array(displayName.utf8), expected)
            for key in ["CFBundleDisplayName", "CFBundleName"] {
                for locale in bundle.localizations where locale != "Base" {
                    let stringsURL = bundle.bundleURL.appendingPathComponent("\(locale).lproj/InfoPlist.strings")
                    let data = try Data(contentsOf: stringsURL)
                    let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
                    let localized = try XCTUnwrap((plist as? [String: String])?[key])
                    XCTAssertEqual(Array(localized.utf8), expected, "\(bundle.bundleIdentifier ?? "") \(locale) \(key)")
                }
            }
        }
        XCTAssertEqual(phone.infoDictionary?["UILaunchStoryboardName"] as? String, "LaunchScreen")
    }

    @MainActor
    func testEightPortraitsStayInSeparateChronologicalAlbumsAndPDFs() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let archive = FlockArchive(folder: folder)
        let first = 20240101
        try archive.addBird(name: "Maple", firstDay: first)
        try archive.addBird(name: "Clover", firstDay: first)
        let originals = archive.birds
        var originalPhotos: [UUID: Data] = [:]
        for (index, bird) in originals.enumerated() {
            for week in [5, 0, 3, 1 + index] {
                let size = CGSize(width: 50 + week, height: 40)
                let data = UIGraphicsImageRenderer(size: size).jpegData(withCompressionQuality: 1) {
                    (index == 0 ? UIColor.brown : .purple).setFill()
                    $0.fill(CGRect(origin: .zero, size: size))
                }
                let photo = try XCTUnwrap(PortraitMedia.prepare(data))
                try archive.addPortrait(to: bird.id, day: bird.startOfWeek(week), caption: "\(bird.name) observation \(week)", photo: photo, voice: nil, challenge: week == 3)
                let saved = try XCTUnwrap(archive.birds[index].portraits.last)
                originalPhotos[saved.id] = photo
            }
        }

        let reloaded = FlockArchive(folder: folder)
        XCTAssertEqual(archive.birds, reloaded.birds)
        XCTAssertEqual(Set(archive.birds[0].portraits.map(\.id)).intersection(archive.birds[1].portraits.map(\.id)), [])
        for (index, bird) in reloaded.birds.enumerated() {
            let expected = [0, 1 + index, 3, 5]
            XCTAssertEqual(bird.timeline.map { bird.week(on: $0.day) }, expected)
            for portrait in bird.timeline {
                XCTAssertEqual(try Data(contentsOf: reloaded.photoURL(portrait)), originalPhotos[portrait.id])
            }
            XCTAssertEqual(bird.previousPortrait(on: bird.startOfWeek(4))?.day, bird.startOfWeek(3))
            XCTAssertTrue(bird.challengeCompleted(in: 3))
            let weeks = bird.coverage(season: 0, today: bird.startOfWeek(6))
            XCTAssertEqual(weeks[1 + index].status, .photographed(1))
            XCTAssertEqual(weeks[2 - index].status, .missed)
            XCTAssertEqual(weeks[6].status, .current)
            XCTAssertEqual(weeks[7].status, .upcoming)
            XCTAssertTrue(bird.completedSeasons.isEmpty)

            let url = try await ContactSheet.make(bird: bird, archive: reloaded)
            defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
            let pdf = try XCTUnwrap(PDFDocument(url: url))
            XCTAssertEqual(pdf.pageCount, 1)
            XCTAssertEqual(pdf.documentAttributes?[PDFDocumentAttribute.authorAttribute] as? String, "Chuckun Ruop")
            let page = try XCTUnwrap(pdf.page(at: 0))
            XCTAssertFalse(page.string?.contains(originals[1 - index].name) ?? true)
            let positions = try expected.map { week in
                let caption = "\(bird.name) observation \(week)"
                let matches = pdf.findString(caption, withOptions: [])
                XCTAssertEqual(matches.count, 1)
                return try XCTUnwrap(matches.first).bounds(for: page)
            }
            XCTAssertLessThan(positions[0].minX, positions[1].minX)
            XCTAssertGreaterThan(positions[0].minY, positions[2].minY)
            XCTAssertLessThan(positions[2].minX, positions[3].minX)
            for week in expected {
                XCTAssertTrue(page.string?.contains(BirdDay.label(bird.startOfWeek(week))) ?? false)
            }
        }
    }

    func testSeasonAchievementAndPromptCounts() {
        var bird = Bird(id: UUID(), name: "Maple", firstDay: 20231222)
        for week in 0..<13 {
            let day = bird.startOfWeek(week)
            bird.portraits.append(Portrait(id: UUID(), day: day, caption: "", challengeReferenceID: nil, hasVoice: false))
        }
        XCTAssertEqual(bird.completedSeasons, [0])
        XCTAssertEqual(bird.coverage(season: 1, today: bird.startOfWeek(13)).first?.status, .current)
        XCTAssertEqual(Set(PortraitPrompts.assignments.map(\.text)).count, 52)
        XCTAssertEqual(Set(PortraitPrompts.observations.map(\.text)).count, 48)
        XCTAssertEqual(Set((PortraitPrompts.assignments + PortraitPrompts.observations).map(\.id)).count, 100)
    }
}
