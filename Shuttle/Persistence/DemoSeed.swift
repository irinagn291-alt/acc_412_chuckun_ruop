import Foundation

/// Simulator-only opening position: prior passes plus today's unseated shed, so Pass is live.
enum DemoSeed {
    static func archive(now: Date, calendar: Calendar = .current) -> ShuttleRootArchive {
        let today = calendar.startOfDay(for: now)
        let todayKey = DayKey.make(today, calendar: calendar)
        var marks: [ThreadMark] = []

        func addPass(offsetDays: Int, yearsBack: Int, caption: String) {
            guard let day = calendar.date(byAdding: DateComponents(year: -yearsBack, day: offsetDays), to: today) else {
                return
            }
            let key = DayKey.make(day, calendar: calendar)
            let shedAt = day
            let passAt = day.addingTimeInterval(60)
            marks.append(ThreadMark(id: UUID(), kind: .shed, dayKey: key, caption: caption, photoFile: nil, voiceFile: nil, createdAt: shedAt))
            marks.append(ThreadMark(id: UUID(), kind: .pass, dayKey: key, caption: caption, photoFile: nil, voiceFile: nil, createdAt: passAt))
        }

        addPass(offsetDays: 0, yearsBack: 1, caption: "Same date last year, a quiet platform and a late train.")
        addPass(offsetDays: -2, yearsBack: 0, caption: "Rain on the shed roof before the pass seated.")
        addPass(offsetDays: -9, yearsBack: 0, caption: "A short voice I meant to keep, written down instead.")
        addPass(offsetDays: -21, yearsBack: 0, caption: "Market light, then home. The bead took the afternoon.")
        addPass(offsetDays: -48, yearsBack: 0, caption: "First row of the year cloth, still a little slack.")

        marks.append(
            ThreadMark(
                id: UUID(),
                kind: .shed,
                dayKey: todayKey,
                caption: "Platform quiet, late train, cold rail in my pocket.",
                photoFile: nil,
                voiceFile: nil,
                createdAt: now
            )
        )

        return ShuttleRootArchive(
            schemaVersion: ShuttleRootArchive.currentSchema,
            marks: marks.sorted { $0.createdAt < $1.createdAt },
            onboardingComplete: true,
            hapticsEnabled: true,
            voicePlaybackEnabled: true
        )
    }
}
