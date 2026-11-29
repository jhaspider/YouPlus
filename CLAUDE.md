# CLAUDE.md — You+

You+ is an iPhone habit app: reminders by day, a 30-second Did/Missed check-in at night, and a trail and line that show where your habits are heading. This is the **personal version**: one user, one iPhone, no account, no server.

Read `docs/SPEC.md` before any work. It is the source of truth for behaviour. The screens in `design/screens/` are the source of truth for look and layout.

## Stack
- Swift and SwiftUI, iOS 17 or later, iPhone only
- SwiftData for storage on the phone
- UserNotifications for the nightly reminder (local only)
- No third-party packages unless I approve one first
- No networking, sign-in, analytics or tracking

## Project layout
```
YouPlus/
  App/            YouPlusApp.swift, root navigation, tab bar
  Model/          Habit, Schedule, Answer, Settings (SwiftData models)
  Logic/          ScheduleRules, ProgressMath, EditWindow, Export
  Features/
    Today/        TodayView, TrailScene, CheckInPill
    Habits/       HabitsView, HabitEditor (add + edit), DeleteSheet
    CheckIn/      CheckInView, CardStack, DayDoneView, ChangeAnswerView
    Progress/     ProgressView, ConsistencyChart, HabitRow
    Settings/     SettingsView
  DesignSystem/   Colors (asset names), Fonts, Spacing, reusable buttons and chips
  Resources/      Assets.xcassets, fonts
YouPlusTests/     Unit tests (ScheduleRules, ProgressMath, EditWindow, Export)
design/           Screens, tokens and brand assets (reference only, not bundled)
docs/             SPEC.md, BUILD-PLAN.md
```

## How we work
- **One feature per session.** Work on a new branch named `feature/<short-name>`. Finish with a short summary of what changed and how to test it on the phone.
- **Tests first for the rules.** Schedule matching, consistency %, the noon edit window and export/import each get unit tests before the UI that uses them.
- **Match the design.** Before building a screen, read its file in `design/screens/` and copy spacing, sizes, colours and wording. Don't invent new screens or flows. If something isn't covered, ask me.
- **Ask before changing a flow** or adding a dependency.
- **Keep SPEC.md current.** If we decide something new, update the spec in the same branch.
- **Small files.** One view per file. Pull repeated UI into `DesignSystem/`.
- **Previews.** Every view has a SwiftUI preview in light and dark mode with sample data.

## Brand rules
- The app is **You+**: capital Y, no space, plus sign. In code and file names use `YouPlus`.
- Use the colour sets by name, never hex values: `AppBackground`, `Surface`, `SurfaceRaised`, `Track`, `Border`, `TextPrimary`, `TextSecondary`, `TextTertiary`, `Did`, `OnDid`, `Missed`, `Warning`. They switch between light and dark on their own. `BrandNavy`, `BrandGreen` and `Sun` are fixed colours for the logo and the trail scene only.
- Fonts: Space Grotesk Bold for titles and big numbers, Inter for everything else. Bundle both and register them in Info.plist.
- **Never redraw the logo or app icon in code.** Use the `LaunchLogo` asset and the app icon in the asset catalog.
- A plus sign shown on its own is never green; green means Did.
- Respect Reduce Motion: no breathing or collapse animation when it's on.
- Minimum tap target 44 pt. Every icon-only button has an accessibility label. Support Dynamic Type.

## Commands
- Build and test: `xcodebuild test -scheme YouPlus -destination 'platform=iOS Simulator,name=iPhone 17'`
- Change the simulator name to whichever one you have installed.

## Definition of done for a feature
1. It matches the design file and SPEC.md.
2. Unit tests pass, and new rules have tests.
3. Previews work in light and dark.
4. It runs on my iPhone without crashing.
5. SPEC.md is updated if anything changed.
