# You+ build plan — sessions with Claude Code

Six weeks, from 30 Nov to 10 Jan. Each item is one Claude Code session. Paste the prompt, review what it builds, try it on your phone, then merge.

## Before session 1 (you)
- [ ] Apple Developer Program joined
- [ ] Xcode installed; new iOS App project created: name **YouPlus**, interface SwiftUI, storage SwiftData, iOS 26
- [ ] From `design/brand/`, drag into `Assets.xcassets`: `AppIcon.appiconset` (replace the empty one), the `Colors` folder, `LaunchLogo.imageset`. Or build the icon in Icon Composer from `icon-composer-layers/`.
- [ ] Set `AccentColor` in `Assets.xcassets` to Any #17885A and Dark #5EE6A8 (Appearances: Any, Dark)
- [ ] Copy `CLAUDE.md`, `docs/` and `design/` from this pack into the project's top folder
- [ ] Create a private GitHub repository and push the empty project

## Week 1 · 30 Nov – 6 Dec · foundations
1. **Setup.** "Read CLAUDE.md and docs/SPEC.md. Set up the folder layout from CLAUDE.md, add the fonts from design/brand/fonts, and create DesignSystem with colour, font and spacing helpers based on design/tokens.json. Add the launch screen: LaunchLogo on AppBackground."
2. **Data and rules.** "Create the SwiftData models from SPEC.md section 2 and the schedule rules from section 3, with unit tests for every schedule type, including the 31st in short months and pausing."

## Week 2 · 7 – 13 Dec · habits
3. **Habits list and settings.** "Build Habits (design/screens/06-habits.dc.html) with the gear and + buttons and the first-launch empty state, and Settings (06a-settings.dc.html) from SPEC.md section 4."
4. **Add and edit.** "Build the habit editor for Add and Edit (07, 07a), including the optional time and the next-dates line, and the Delete sheet with Pause (07b)."

## Week 3 · 14 – 20 Dec · today
5. **Today screen.** "Build Today (05b, with the day-1 state from 05a): the trail scene, the reminder cards and the check-in pill with its countdown. Add the scroll collapse into the Day badge and the breathing animation, both off with Reduce Motion."
6. **Reminder.** "Schedule the nightly local notification from SPEC.md section 3, and reschedule it when the time or habits change."

## Weeks 4–5 · 21 Dec – 3 Jan · check-in
7. **Card stack.** "Build the check-in (08): the card stack, swipe and tap answers, undo, progress dots and haptics."
8. **After the check-in.** "Build Day done (09) and Change an answer (09a) with the noon edit window and its tests. Add the late check-in prompt from SPEC.md section 3."

8a. **Dev tools (Debug only).** "Read 'Dev mode and Live mode' in CLAUDE.md and 'Developer tools' in SPEC.md section 4. Wrap the Test mode switch, Delete last check-in and Delete all check-ins in #if DEBUG, move them into DeveloperSection.swift and DevTools.swift, add the TEST badge on Today, and add unit tests for both delete actions. Then build in Release and confirm none of it appears."

## Week 6 · 4 – 10 Jan · progress and launch on your phone
9. **Progress.** "Build Progress (13 and 13b): the 7D/30D/90D switch, the consistency maths with tests, the chart, the 14-day blocks and outcome lines."
10. **Export, light mode check, polish.** "Add export and import (Settings). Check every screen in light and dark against the L-*.dc.html files. Fix anything that doesn't match."
10a. **Design update (tab bar, Today scroll, check-in).** "Read the Tab bar, Today and Check-in sections in docs/SPEC.md and the updated design files (05a, 05b, 06, 06a, 08, 13, 13b and the L-* files). Raise the minimum iOS version to 26. Replace the tab bar with the floating TabView using tabBarMinimizeBehavior(.onScrollDown) and the check-in pill as tabViewBottomAccessory. Change the Today scroll so the trail scene scrolls away unchanged and the Day badge fades in on its own. Rebuild the check-in screen as one full-bleed card (no stack, no side or top margins) with the controls inside it, keep it swipeable left and right with the DID and MISSED stamps, and keep the Missed and Did buttons below it. Keep all existing tests passing."
11. **Live-mode check.** Archive a Release build, install it, and confirm the Developer section and TEST badge are gone.
12. **On your phone.** Install from Xcode or TestFlight, set your real habits, and do your first real check-in on 10 Jan.
