# CLAUDE.md — You+

You+ is an iPhone habit app: reminders by day, a 30-second Did/Missed check-in at night, and a trail and line that show where your habits are heading. This is the **personal version**: one user, one iPhone, no account, no server of our own. It has a playful Roast mode written by an AI (SPEC.md section 8).

Read `docs/SPEC.md` before any work. It is the source of truth for behaviour. The screens in `design/screens/` are the source of truth for look and layout.


 Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

 **Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

 ## Think Before Coding

 **Don't assume. Don't hide confusion. Surface tradeoffs.**

 Before implementing:
 - State your assumptions explicitly. If uncertain, ask.
 - If multiple interpretations exist, present them - don't pick silently.
 - If a simpler approach exists, say so. Push back when warranted.
 - If something is unclear, stop. Name what's confusing. Ask.

 ## Simplicity First

 **Minimum code that solves the problem. Nothing speculative.**

 - No features beyond what was asked.
 - No abstractions for single-use code.
 - No "flexibility" or "configurability" that wasn't requested.
 - No error handling for impossible scenarios.
 - If you write 200 lines and it could be 50, rewrite it.

 Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

 ## Surgical Changes

 **Touch only what you must. Clean up only your own mess.**

 When editing existing code:
 - Don't "improve" adjacent code, comments, or formatting.
 - Don't refactor things that aren't broken.
 - Match existing style, even if you'd do it differently.
 - If you notice unrelated dead code, mention it - don't delete it.

 When your changes create orphans:
 - Remove imports/variables/functions that YOUR changes made unused.
 - Don't remove pre-existing dead code unless asked.

 The test: Every changed line should trace directly to the user's request.

 ## Goal-Driven Execution

 **Define success criteria. Loop until verified.**

 Transform tasks into verifiable goals:
 - "Add validation" → "Write tests for invalid inputs, then make them pass"
 - "Fix the bug" → "Write a test that reproduces it, then make it pass"
 - "Refactor X" → "Ensure tests pass before and after"

 For multi-step tasks, state a brief plan:
 ```
 1. [Step] → verify: [check]
 2. [Step] → verify: [check]
 3. [Step] → verify: [check]
 ```

 Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

 ---

 **These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.


## Stack
- Swift and SwiftUI, iOS 26 or later, iPhone only (needed for the floating tab bar and its bottom accessory)
- SwiftData for storage on the phone
- UserNotifications for the morning and evening notifications (local only)
- No third-party packages unless I approve one first
- Networking **only** for Roast mode: the Claude API (`claude-haiku-5-5`) and the GIF service, both over HTTPS with `URLSession`. Nothing else talks to the internet. No sign-in, analytics or tracking.
- API keys live in the Keychain, typed in by me in Settings. **Never put a key in code, Info.plist, a test or a commit.**
- Every network call has a 4-second timeout and a built-in fallback, so the app works fully offline.

## Project layout
```
YouPlus/
  App/            YouPlusApp.swift, root navigation, tab bar
  Model/          Habit, Schedule, Answer, Settings (SwiftData models)
  Logic/          ScheduleRules, ProgressMath, Projection, EditWindow, Export, Notifications
  Roast/          RoastClient (Claude API), RoastPrompt, RoastLines (built-in fallbacks), GifClient, KeychainStore
  Features/
    Today/        TodayView, TrailScene, CheckInPill
    Habits/       HabitsView, HabitEditor (add + edit), DeleteSheet
    CheckIn/      CheckInView, CardStack, DayDoneView, ChangeAnswerView
    Progress/     ProgressView, ConsistencyChart, HabitRow
    Settings/     SettingsView
  DesignSystem/   Colors (asset names), Fonts, Spacing, reusable buttons and chips
  Resources/      Assets.xcassets, fonts
YouPlusTests/     Unit tests (ScheduleRules, ProgressMath, Projection, EditWindow, Export, RoastLines)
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
- `AccentColor` matches `Did` (light #17885A, dark #5EE6A8) and tints system controls; don't override it per view.
- Fonts: Space Grotesk Bold for titles and big numbers, Inter for everything else. Bundle both and register them in Info.plist.
- **Never redraw the logo or app icon in code.** Use the `LaunchLogo` asset and the app icon in the asset catalog.
- A plus sign shown on its own is never green; green means Did.
- Respect Reduce Motion: no breathing or collapse animation when it's on.
- Minimum tap target 44 pt. Every icon-only button has an accessibility label. Support Dynamic Type.

## Dev mode and Live mode
- **Dev mode = Debug builds** (Run from Xcode). **Live mode = Release builds** (Archive for TestFlight or the App Store).
- All developer tools live inside `#if DEBUG … #endif`, so they are compiled out of Release builds, not just hidden. This includes the Settings "Developer" section, the Test mode logic, the flush actions and the TEST badge.
- Keep dev code in one place: `Features/Settings/DeveloperSection.swift` and `Logic/DevTools.swift`. Elsewhere, read a single flag, `DevTools.isTestModeOn`, which is always `false` in Release builds.
- Never let Test mode change saved data rules in Live mode. Unit tests must cover the Release behaviour (Test mode off).
- Before any TestFlight or App Store upload: archive in Release, install it, and confirm the Developer section and TEST badge are gone.

## Commands
- Build and test: `xcodebuild test -scheme YouPlus -destination 'platform=iOS Simulator,name=iPhone 17'`
- Change the simulator name to whichever one you have installed.

## Definition of done for a feature
1. It matches the design file and SPEC.md.
2. Unit tests pass, and new rules have tests.
3. Previews work in light and dark.
4. It runs on my iPhone without crashing.
5. SPEC.md is updated if anything changed.
