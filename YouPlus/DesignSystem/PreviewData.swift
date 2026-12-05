#if DEBUG
import Foundation
import SwiftData

enum PreviewData {
    static var walk: Habit {
        Habit(
            name: "Walk",
            icon: "figure.walk",
            color: .teal,
            benefit: "Lifts your mood and energy",
            question: "Did you get out and move?",
            schedule: .daily,
            time: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: 0),
            pausedAt: nil,
            sortOrder: 0
        )
    }

    static var readWeekdays: Habit {
        Habit(
            name: "Read 20 minutes",
            icon: "book",
            color: .amber,
            benefit: "A quieter mind before bed",
            question: "A book, not a feed?",
            schedule: .weekdays,
            time: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: 0),
            pausedAt: nil,
            sortOrder: 1
        )
    }

    static var callFridays: Habit {
        Habit(
            name: "Call Mum & Dad",
            icon: "phone",
            color: .amber,
            benefit: nil,
            question: "Did you call them?",
            schedule: .weekly([.friday]),
            time: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: 0),
            pausedAt: nil,
            sortOrder: 2
        )
    }

    static var monthly: Habit {
        Habit(
            name: "Review spending",
            icon: "creditcard",
            color: .olive,
            benefit: "No surprises at month end",
            question: "Looked at the month?",
            schedule: .monthly(1),
            time: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: 0),
            pausedAt: nil,
            sortOrder: 3
        )
    }

    static var paused: Habit {
        Habit(
            name: "Meditate",
            icon: "figure.mind.and.body",
            color: .indigo,
            benefit: "Less stress, more patience",
            question: "A few quiet minutes?",
            schedule: .daily,
            time: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: 0),
            pausedAt: Date(),
            sortOrder: 4
        )
    }

    static var sampleHabits: [Habit] {
        [walk, readWeekdays, callFridays, monthly, paused]
    }

    /// Previews need `TonightCard` values now that `CheckInView` / `CheckInSession`
    /// take cards, not habits. Builds a short sample list; `sameDayOnly` drops
    /// the previous-day card so one-card previews still render as sameDay.
    static func sampleTonightCards(
        sameDayOnly: Bool = false,
        today: Date = .now
    ) -> [TonightCard] {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: today)
        let yesterdayStart = cal.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart
        let aboutLast = TonightCard(
            habit: readWeekdays, day: yesterdayStart, aboutLastNight: true
        )
        let sameWalk = TonightCard(habit: walk, day: todayStart, aboutLastNight: false)
        let sameMonthly = TonightCard(habit: monthly, day: todayStart, aboutLastNight: false)
        if sameDayOnly { return [sameWalk] }
        return [aboutLast, sameWalk, sameMonthly]
    }

    @MainActor
    static func container(prefill: Bool) -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: config
        )
        if prefill {
            let context = container.mainContext
            for habit in sampleHabits {
                context.insert(habit)
            }
            context.insert(AppSettings(
                checkInTime: 21 * 60 + 30,
                appearance: .system,
                lastExportedAt: Calendar.current.date(byAdding: .day, value: -8, to: .now)
            ))
        }
        return container
    }

    /// Container with habits + 90 days of synthetic answers. Lets Progress /
    /// trail-scene previews show a realistic populated state instead of a
    /// Day-1 screen.
    @MainActor
    static func populatedContainer() -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: config
        )
        let context = container.mainContext
        let calendar = Calendar.current

        // Habits with a stable createdAt so preview answers always line up.
        let origin = calendar.date(byAdding: .day, value: -120, to: .now)!
        let preview: [Habit] = [
            Habit(
                name: "Walk", icon: "figure.walk", color: .teal,
                benefit: "Lifts your mood and energy",
                question: "Did you get out and move?",
                schedule: .daily, time: nil,
                createdAt: origin, pausedAt: nil, sortOrder: 0
            ),
            Habit(
                name: "Drink water", icon: "drop", color: .blue,
                benefit: "Fewer headaches, steadier focus",
                question: "Around 8 glasses?",
                schedule: .daily, time: nil,
                createdAt: origin, pausedAt: nil, sortOrder: 1
            ),
            Habit(
                name: "Sleep by 11", icon: "moon", color: .indigo,
                benefit: "Sharper mornings, calmer days",
                question: "In bed before 11 last night?",
                schedule: .daily, time: nil,
                createdAt: origin, pausedAt: nil, sortOrder: 2
            ),
            Habit(
                name: "Read 20 minutes", icon: "book", color: .amber,
                benefit: "A quieter mind before bed",
                question: "A book, not a feed?",
                schedule: .daily, time: nil,
                createdAt: origin, pausedAt: nil, sortOrder: 3
            ),
            Habit(
                name: "Phone down at 10", icon: "iphone", color: .rose,
                benefit: "Fall asleep sooner",
                question: "Screens off by 10?",
                schedule: .daily, time: nil,
                createdAt: origin, pausedAt: nil, sortOrder: 4
            )
        ]
        for habit in preview { context.insert(habit) }

        // Rising-consistency pattern per habit: starts around 50%, climbs to 80%.
        let habitHitRates: [Double] = [0.78, 0.55, 0.65, 0.70, 0.35]
        let dayStart = calendar.startOfDay(for: .now)
        for offset in 1...90 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: dayStart) else { continue }
            for (idx, habit) in preview.enumerated() {
                let rate = habitHitRates[idx]
                // Simple deterministic pseudo-random: hash day+habit.
                let seed = (offset &* 31) &+ idx &* 17
                let unit = Double(seed % 100) / 100.0
                let value: AnswerValue = unit < rate ? .did : .missed
                context.insert(Answer(
                    habitId: habit.id,
                    day: day,
                    value: value,
                    answeredAt: day
                ))
            }
        }

        context.insert(AppSettings(
            checkInTime: 21 * 60 + 30,
            appearance: .system,
            lastExportedAt: Calendar.current.date(byAdding: .day, value: -3, to: .now)
        ))
        return container
    }
}
#endif
