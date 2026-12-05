import Foundation

/// One tonight's-check-in card: the habit, the day whose answer we're
/// recording (today for `sameDay`, yesterday for `previousDay`), and a flag
/// for the "About last night" chip shown on previousDay cards.
struct TonightCard: Equatable, Sendable {
    let habit: Habit
    let day: Date
    let aboutLastNight: Bool
}

/// Which habits still need an answer tonight (SPEC §3 "Tonight's cards").
/// Previous-day habits that were due yesterday come first and save their
/// answers for yesterday; then same-day habits due today save for today.
/// Each group is ordered by `sortOrder`; habits already answered for their
/// target day are skipped.
enum TonightPlan {
    static func cards(
        habits: [Habit],
        answers: [Answer],
        today: Date = .now,
        calendar: Calendar = .current
    ) -> [TonightCard] {
        let todayStart = calendar.startOfDay(for: today)
        guard let yesterdayStart = calendar.date(
            byAdding: .day, value: -1, to: todayStart
        ) else { return [] }

        let previousDayCards = group(
            habits: habits.filter { $0.asksAbout == .previousDay },
            dueOn: yesterdayStart,
            answers: answers,
            aboutLastNight: true,
            calendar: calendar
        )

        let sameDayCards = group(
            habits: habits.filter { $0.asksAbout == .sameDay },
            dueOn: todayStart,
            answers: answers,
            aboutLastNight: false,
            calendar: calendar
        )

        return previousDayCards + sameDayCards
    }

    private static func group(
        habits: [Habit],
        dueOn day: Date,
        answers: [Answer],
        aboutLastNight: Bool,
        calendar: Calendar
    ) -> [TonightCard] {
        let dayStart = calendar.startOfDay(for: day)
        let answered: Set<UUID> = Set(
            answers
                .filter { calendar.startOfDay(for: $0.day) == dayStart }
                .map(\.habitId)
        )
        return habits
            .filter { ScheduleRules.isDue($0, on: dayStart, calendar: calendar) }
            .filter { !answered.contains($0.id) }
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { TonightCard(habit: $0, day: dayStart, aboutLastNight: aboutLastNight) }
    }
}
