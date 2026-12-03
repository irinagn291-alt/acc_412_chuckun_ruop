import SwiftUI

/// Full-screen year cloth. Density is the count of seated passes for each day key.
struct ClothCoverView: View {
    @ObservedObject var store: ShuttleStore
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Int?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
                    Text(ShuttleFormat.count(yearPasses))
                        .font(ShuttleChrome.font(.hero))
                        .foregroundStyle(DesignTokens.accent)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Days filed in this calendar year. Each cell is one day. A brighter cell holds more than one filing.")
                        .font(ShuttleChrome.font(.body))
                        .foregroundStyle(DesignTokens.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Streak \(streakText). Earlier dates \(earlierText).")
                        .font(ShuttleChrome.font(.body))
                        .foregroundStyle(DesignTokens.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    if let selected {
                        dayCard(selected)
                    }
                    if yearPasses == 0 {
                        empty
                    } else {
                        ForEach(months) { month in
                            monthBlock(month)
                        }
                    }
                }
                .padding(ShuttleChrome.steps(2))
            }
            .background(DesignTokens.bg)
            .navigationTitle("Year")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
        }
        .onAppear {
            if selected == nil {
                selected = latestFiledKey
            }
        }
    }

    private func monthBlock(_ month: MonthPage) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: ShuttleChrome.steps(1)), count: 7)
        return VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            Text(month.title)
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: columns, spacing: ShuttleChrome.steps(1)) {
                ForEach(weekdayLabels.indices, id: \.self) { index in
                    Text(weekdayLabels[index])
                        .font(ShuttleChrome.font(.caption))
                        .foregroundStyle(DesignTokens.muted)
                        .frame(maxWidth: .infinity, minHeight: 16)
                }
                ForEach(0..<month.leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 44)
                }
                ForEach(month.days, id: \.self) { key in
                    let count = store.cloth[key] ?? 0
                    let isOn = selected == key
                    let dayNumber = key % 100
                    Button {
                        selected = key
                    } label: {
                        RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous)
                            .fill(count == 0 ? DesignTokens.surface : DesignTokens.accent)
                            .frame(height: 44)
                            .overlay {
                                Text(ShuttleFormat.count(dayNumber))
                                    .font(ShuttleChrome.font(.label))
                                    .foregroundStyle(count == 0 ? DesignTokens.ink : DesignTokens.bg)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous)
                                    .stroke(isOn ? DesignTokens.ink : Color.clear, lineWidth: 2)
                            }
                            .contentShape(RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                    .accessibilityLabel("\(month.title) \(dayNumber), \(ShuttleFormat.count(count)) filed\(isOn ? ", selected" : "")")
                }
            }
        }
        .padding(ShuttleChrome.steps(2))
        .shuttleCard()
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Image("shu_WarpSealCutout")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 180)
                .accessibilityHidden(true)
            Text("No rows yet.")
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
            Text("Seat an open day and this year gains a cell.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
            Button("Close") { dismiss() }
                .buttonStyle(ShuttleButtonStyle(role: .primary))
        }
        .frame(maxWidth: .infinity, minHeight: 360, alignment: .leading)
        .padding(ShuttleChrome.steps(2))
        .shuttleCard()
    }

    private func dayCard(_ key: Int) -> some View {
        let lines = store.archive.marks.filter { $0.dayKey == key && !$0.caption.isEmpty }
        return VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            Text(ShuttleFormat.dayStamp(key))
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            if lines.isEmpty {
                Text("No line is filed on this day.")
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
            } else {
                ForEach(lines) { mark in
                    Text(mark.caption)
                        .font(ShuttleChrome.font(.body))
                        .foregroundStyle(DesignTokens.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ShuttleChrome.steps(2))
        .shuttleCard()
    }

    private var streakText: String { ShuttleFormat.count(streak) }
    private var earlierText: String { ShuttleFormat.count(store.onThisDay.count) }

    private var year: Int { DayKey.year(store.todayKey) }

    private var yearPasses: Int {
        store.cloth.reduce(into: 0) { partial, pair in
            if DayKey.year(pair.key) == year { partial += pair.value }
        }
    }

    private struct MonthPage: Identifiable {
        var id: Int
        var title: String
        var leadingBlanks: Int
        var days: [Int]
    }

    private var weekdayLabels: [String] {
        let symbols = Calendar.current.shortWeekdaySymbols
        let start = Calendar.current.firstWeekday - 1
        return (0..<7).map { symbols[($0 + start) % 7] }
    }

    private var latestFiledKey: Int? {
        store.cloth.keys.filter { DayKey.year($0) == year && (store.cloth[$0] ?? 0) > 0 }.max()
    }

    private var months: [MonthPage] {
        let calendar = Calendar.current
        let filedMonths = Set(store.cloth.keys.filter { DayKey.year($0) == year && (store.cloth[$0] ?? 0) > 0 }.map { ($0 / 100) % 100 })
        let currentMonth = (store.todayKey / 100) % 100
        var monthNumbers = filedMonths
        monthNumbers.insert(currentMonth)
        let ordered = monthNumbers.sorted(by: >)
        return ordered.compactMap { month -> MonthPage? in
            guard let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
                  let interval = calendar.dateInterval(of: .month, for: start) else { return nil }
            let weekday = calendar.component(.weekday, from: start)
            let leading = (weekday - calendar.firstWeekday + 7) % 7
            var keys: [Int] = []
            var date = interval.start
            while date < interval.end {
                keys.append(DayKey.make(date, calendar: calendar))
                guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
                date = next
            }
            let title = start.formatted(.dateTime.month(.wide).year())
            return MonthPage(id: month, title: title, leadingBlanks: leading, days: keys)
        }
    }

    private var streak: Int {
        let calendar = Calendar.current
        var date = calendar.startOfDay(for: Date())
        var run = 0
        while true {
            let key = DayKey.make(date, calendar: calendar)
            if (store.cloth[key] ?? 0) == 0 { break }
            run += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: date) else { break }
            date = previous
        }
        return run
    }
}
