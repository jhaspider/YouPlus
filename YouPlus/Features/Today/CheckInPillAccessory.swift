import SwiftUI
import SwiftData

/// Hosts the check-in pill in the TabView's bottom accessory slot (iOS 26).
/// Reads its own data so the pill is identical on every tab; taps call back
/// into RootView to present the check-in sheet. Inline placement renders a
/// compact pill with no countdown and no fill bar — SPEC §4 "Check-in pill".
struct CheckInPillAccessory: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @Query private var settingsList: [AppSettings]
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    let onOpen: () -> Void

    private var checkInTime: Int {
        settingsList.first?.checkInTime ?? (21 * 60 + 30)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            pill(now: context.date)
        }
    }

    @ViewBuilder
    private func pill(now: Date) -> some View {
        let calendar = Calendar.current
        let dueCount = TodayFilter.habitsDueToday(habits, on: now, calendar: calendar).count
        let minutesNow = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        let answeredToday = answers.filter {
            calendar.startOfDay(for: $0.day) == calendar.startOfDay(for: now)
        }.count
        let state = CheckInPill.state(
            dueCount: dueCount,
            answeredToday: answeredToday,
            minutesNow: minutesNow,
            checkInTime: checkInTime
        )
        let effective = pillStateHonouringTestMode(state)
        let isCompact = placement == .inline

        if isPillTappable(effective) {
            Button(action: onOpen) {
                CheckInPillView(
                    state: effective,
                    checkInTime: checkInTime,
                    labelOverride: DevTools.isTestModeOn && !isDoneOrNothingDue(state)
                        ? "Test mode · check-in open"
                        : nil,
                    isCompact: isCompact
                )
            }
            .buttonStyle(.plain)
        } else {
            CheckInPillView(
                state: effective,
                checkInTime: checkInTime,
                isCompact: isCompact
            )
        }
    }

    private func pillStateHonouringTestMode(_ state: CheckInPill.State) -> CheckInPill.State {
        guard DevTools.isTestModeOn else { return state }
        switch state {
        case .before: return .open
        default: return state
        }
    }

    private func isDoneOrNothingDue(_ state: CheckInPill.State) -> Bool {
        switch state {
        case .nothingDue, .done: return true
        default: return false
        }
    }

    private func isPillTappable(_ state: CheckInPill.State) -> Bool {
        switch state {
        case .open: return true
        case .before, .nothingDue, .done: return false
        }
    }
}
