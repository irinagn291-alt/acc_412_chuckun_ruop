import Foundation

/// Shed ADT. Closed sheds to Open, Open passes to a seated bead and returns Closed.
/// Shed while Open appends SnarlMark and is refused. Pass while Closed appends SlackMark.
enum ShedFoldReducer {
    static func phase(marks: [ThreadMark], dayKey: Int) -> ShedPhase {
        var phase = ShedPhase.closed
        for mark in marks where mark.dayKey == dayKey {
            switch mark.kind {
            case .shed:
                if phase == .closed { phase = .open }
            case .pass:
                if phase == .open { phase = .closed }
            case .drift:
                phase = .closed
            case .slack, .snarl:
                break
            }
        }
        return phase
    }

    static func apply(_ command: FoldCommand, marks: [ThreadMark]) -> FoldResult {
        switch command {
        case let .shed(caption, dayKey, at):
            return shed(caption: caption, dayKey: dayKey, at: at, marks: marks)
        case let .pass(dayKey, at, photoFile, voiceFile):
            return pass(dayKey: dayKey, at: at, photoFile: photoFile, voiceFile: voiceFile, marks: marks)
        case let .peel(dayKey, at):
            return peel(dayKey: dayKey, at: at, marks: marks)
        case let .driftIfNeeded(today, at):
            return drift(today: today, at: at, marks: marks)
        }
    }

    static func warpCount(marks: [ThreadMark], dayKey: Int) -> Int {
        marks.reduce(into: 0) { count, mark in
            if mark.kind == .pass && mark.dayKey == dayKey { count += 1 }
        }
    }

    static func clothDensity(marks: [ThreadMark]) -> [Int: Int] {
        var counts: [Int: Int] = [:]
        for mark in marks where mark.kind == .pass {
            counts[mark.dayKey, default: 0] += 1
        }
        return counts
    }

    static func isBare(marks: [ThreadMark]) -> Bool {
        !marks.contains { $0.kind == .shed || $0.kind == .pass }
    }

    static func passedBeads(marks: [ThreadMark]) -> [ThreadMark] {
        marks.filter { $0.kind == .pass }
    }

    private static func shed(caption: String, dayKey: Int, at: Date, marks: [ThreadMark]) -> FoldResult {
        if phase(marks: marks, dayKey: dayKey) == .open {
            var next = marks
            next.append(mark(.snarl, dayKey: dayKey, caption: caption, at: at))
            return FoldResult(marks: next, refusal: .snarl)
        }
        var next = marks
        next.append(mark(.shed, dayKey: dayKey, caption: caption, at: at))
        return FoldResult(marks: next, refusal: nil)
    }

    private static func pass(
        dayKey: Int,
        at: Date,
        photoFile: String?,
        voiceFile: String?,
        marks: [ThreadMark]
    ) -> FoldResult {
        if phase(marks: marks, dayKey: dayKey) != .open {
            var next = marks
            next.append(mark(.slack, dayKey: dayKey, caption: "", at: at))
            return FoldResult(marks: next, refusal: .slack)
        }
        let caption = marks.last(where: { $0.dayKey == dayKey && $0.kind == .shed })?.caption ?? ""
        var seated = mark(.pass, dayKey: dayKey, caption: caption, at: at)
        seated.photoFile = photoFile
        seated.voiceFile = voiceFile
        var next = marks
        next.append(seated)
        return FoldResult(marks: next, refusal: nil)
    }

    /// Drops the latest PassMark. Reopens today's shed only when no other pass remains.
    private static func peel(dayKey: Int, at: Date, marks: [ThreadMark]) -> FoldResult {
        guard let index = marks.lastIndex(where: { $0.dayKey == dayKey && $0.kind == .pass }) else {
            return FoldResult(marks: marks, refusal: nil)
        }
        var next = marks
        next.remove(at: index)
        let remaining = next.filter { $0.dayKey == dayKey && $0.kind == .pass }.count
        if remaining > 0, let shedIndex = next.lastIndex(where: { $0.dayKey == dayKey && $0.kind == .shed }) {
            next.remove(at: shedIndex)
        }
        _ = at
        return FoldResult(marks: next, refusal: nil)
    }

    /// One DriftMark per open day that is already behind today.
    private static func drift(today: Int, at: Date, marks: [ThreadMark]) -> FoldResult {
        let openDays = Set(marks.map(\.dayKey)).filter { phase(marks: marks, dayKey: $0) == .open && $0 < today }
        var next = marks
        for day in openDays.sorted() {
            let already = next.contains { $0.dayKey == day && $0.kind == .drift }
            if already { continue }
            next.append(mark(.drift, dayKey: day, caption: "", at: at))
        }
        return FoldResult(marks: next, refusal: nil)
    }

    private static func mark(_ kind: MarkKind, dayKey: Int, caption: String, at: Date) -> ThreadMark {
        ThreadMark(
            id: UUID(),
            kind: kind,
            dayKey: dayKey,
            caption: caption,
            photoFile: nil,
            voiceFile: nil,
            createdAt: at
        )
    }
}
