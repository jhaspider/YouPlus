import SwiftUI

struct WeekdayCircles: View {
    @Binding var selected: Set<Weekday>

    /// Order: M T W T F S S (matches the design).
    private let order: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(order, id: \.self) { day in
                DayButton(
                    day: day,
                    selected: selected.contains(day)
                ) {
                    toggle(day)
                }
                if day != order.last { Spacer(minLength: 0) }
            }
        }
    }

    private func toggle(_ day: Weekday) {
        if selected.contains(day) { selected.remove(day) }
        else { selected.insert(day) }
    }
}

private struct DayButton: View {
    let day: Weekday
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(initial)
                .font(AppFont.body(13, weight: .semibold))
                .foregroundStyle(selected ? Color.onDid : Color.textSecondary)
                .frame(width: 40, height: 40)
                .background(Circle().fill(selected ? Color.did : .clear))
                .overlay(Circle().stroke(selected ? Color.did : Color.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(full)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var initial: String {
        switch day {
        case .sunday, .saturday:   return "S"
        case .monday:              return "M"
        case .tuesday, .thursday:  return "T"
        case .wednesday:           return "W"
        case .friday:              return "F"
        }
    }

    private var full: String {
        switch day {
        case .sunday:    return "Sunday"
        case .monday:    return "Monday"
        case .tuesday:   return "Tuesday"
        case .wednesday: return "Wednesday"
        case .thursday:  return "Thursday"
        case .friday:    return "Friday"
        case .saturday:  return "Saturday"
        }
    }
}
