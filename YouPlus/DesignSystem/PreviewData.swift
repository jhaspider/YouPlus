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
}
#endif
