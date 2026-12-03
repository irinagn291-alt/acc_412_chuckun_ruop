import Foundation

/// Prior-year passes that share today's month and day. The current year is excluded.
enum OnThisDayMatcher {
    static func matches(marks: [ThreadMark], today: Int) -> [ThreadMark] {
        let monthDay = DayKey.monthDay(today)
        let year = DayKey.year(today)
        return marks.filter { mark in
            mark.kind == .pass
                && DayKey.monthDay(mark.dayKey) == monthDay
                && DayKey.year(mark.dayKey) < year
        }
    }
}
