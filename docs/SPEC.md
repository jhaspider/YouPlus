# You+ — product spec (personal version)

You+ is an iPhone app for building habits. During the day it reminds you what to keep in mind; at night you answer one card per habit, Did or Missed, in about 30 seconds. Over time a trail and a line show where your habits are heading.

This spec covers the **personal version**: one user, one iPhone, no account, no server. Screens marked "later" are designed but out of scope.

Design source: the You+ design canvas (https://claude.ai/artifact/5ab4yBpT7ueqjBXGaEQ62j) and the matching files in `design/screens/`. When this spec and a design file disagree, this spec wins.

---

## 1. Principles

- **Missing a night never resets anything.** No streaks that break. Progress is a percentage over a window.
- **Calm, not loud.** One main action per screen. Extra details appear only when they matter.
- **The phone is the only copy.** Everything is saved on the phone first. Export is the backup.
- **Light by day, dark by night.** Both themes are first class.

## 2. Data

### Habit
| Field | Type | Notes |
| --- | --- | --- |
| id | UUID | |
| name | String | e.g. "Read 20 minutes" |
| icon | String | SF Symbol name, picked automatically from a small set; user can't change it in v1 |
| color | Enum | teal, indigo, blue, amber, rose, olive (see `design/tokens.json`) |
| benefit | String? | One short line, e.g. "A quieter mind before bed". Preset habits have one; custom habits have none |
| question | String | Shown on the check-in card. Default: "Did you do it today?" Preset habits have tailored ones |
| schedule | Schedule | See below |
| time | Minutes since midnight? | Optional. Shown on Today; doesn't create its own notification in v1 |
| createdAt | Date | |
| pausedAt | Date? | When set, the habit is paused |
| sortOrder | Int | |

### Schedule
One of:
- **daily**
- **weekdays** (Mon–Fri)
- **weekly** (one or more weekdays, e.g. Fri)
- **monthly** (a day of the month, 1–31; if the month is shorter, use its last day)
- **yearly** (a month and day)
- **everyNDays** (N from 2 to 30, counted from the habit's start date)

A habit is **due** on a date if its schedule matches that date, the date is on or after `createdAt`, and the habit isn't paused on that date.

### Answer
| Field | Type | Notes |
| --- | --- | --- |
| habitId | UUID | |
| day | Local calendar date | The day the answer is about, not when it was typed |
| value | did / missed | |
| answeredAt | Date | |
| editedAt | Date? | Set when changed in Change an answer |

One answer per habit per day. A due habit with no answer is "unanswered", which counts as neither Did nor Missed.

### Settings
- checkInTime (default 21:30)
- appearance: system (default) / light / dark / auto (light until the check-in time, dark after)

## 3. Rules

- **Tonight's cards** = habits due today, in `sortOrder`. Daily habits first, then the rest.
- **Editing answers:** answers for a day can be changed until 12:00 noon the next day. After that they lock.
- **Late check-in:** if you open the app before noon and yesterday has unanswered habits, offer "Answer last night" before today's view. After noon they stay unanswered.
- **Consistency %** for a window = Did ÷ (Did + Missed + unanswered) over due days in that window, rounded. Windows: 7, 30 and 90 days.
- **Change vs previous window** ("↑ 9") = this window's % minus the window before it.
- **Outcome line** per habit on Progress, using the last 14 due days:
  - 70% or more → "{benefit} · likely feeling it" (Did colour)
  - 45–69% → "{benefit} · starting to show" (secondary text)
  - under 45% → "{benefit} · needs a few more nights" (Warning colour)
  - no benefit line → show only the percentage
- **Day count** ("Day 12") = number of days on which you answered at least one card.
- **Editing a habit** changes it from tomorrow. Past answers keep their values.
- **Pausing** hides the habit from Today and the check-in and stops it being due. History stays. Resume from Edit.
- **Deleting** removes the habit and all its answers. Ask first (screen 07b).
- **Reminder:** one local notification a day at the check-in time, only if at least one habit is due. Text: "{n} quick cards for today."

## 4. Screens in scope

Each screen lists what it shows, what you can do, and where it goes. File names are in `design/screens/`.

### Today — `05b-today.dc.html` (first day: `05a-today-day-1.dc.html`)
- **Header:** the date (e.g. "Friday, 27 Nov"), then one line: "{Count in words} things to keep in mind today." If any answers are waiting to be exported for longer than 7 days, that line becomes the export reminder in the Warning colour instead.
- **Trail scene:** a mountain with a trail. Progress along the trail = days answered so far this week (day 1 = start, 7 = flag). Large "Day N" over it. On day 1, no filled dots.
- **Scrolling:** the trail scene scrolls away with the list like normal content; it does not shrink or change. As it leaves the screen, a round 56 pt Day badge beside the date fades and grows in proportion to the scroll (fully visible once the scene is gone). Scrolling back fades it out.
- **Today list:** one card per due habit: icon in a tinted circle, name, benefit line (if any), and on the right a hint: the schedule for non-daily habits ("Weekdays", "Fridays", "Monthly"), the time if set, else "Anytime". **No checkboxes.** Cards aren't tappable in v1.
- **Check-in pill:** lives in the tab bar as its bottom accessory (see "Tab bar"). Text "Check-in at 9:30" with "in 9h 01m" on the right; a soft Did-coloured fill behind it grows from 06:00 to the check-in time; it breathes (motion). After the check-in time it reads "Check-in is open" and tapping it opens the check-in. After you've checked in it reads "Done for today ✓" and stops breathing. On other tabs it shows the same text without the countdown.

### Tab bar (all tab screens)
Apple Music style, using the iOS 26 floating tab bar.
- A glass capsule with three tabs: Today, Progress, Habits. The check-in pill floats above it as the **bottom accessory** on every tab.
- **Scrolling down** minimises the tab bar into one round button showing the current tab's icon on the left, and the check-in pill moves down beside it. Scrolling up, or tapping the button, brings the full bar back.
- There is **no separate right-hand button** (Apple Music's search). That spot is only meant for search, and You+ has nothing to search with 3–8 habits. "Add a habit" stays as the + on Habits.
- SwiftUI: `TabView` with `.tabBarMinimizeBehavior(.onScrollDown)` and `.tabViewBottomAccessory { CheckInPill() }`. Read `@Environment(\.tabViewBottomAccessoryPlacement)` to show the shorter pill text when it's inline.

### Habits — `06-habits.dc.html`
- Title "Habits" with a + button (→ Add a habit) and a gear button (→ Settings).
- List: colour dot, name, schedule on the right, chevron. Tap → Edit a habit.
- Paused habits stay in the list with a "Paused" tag instead of the schedule, in tertiary text.

### Add a habit — `07-add-habit.dc.html`
- Close (×) top left → back without saving.
- **Name:** large text field ("What do you want to do?").
- **How often:** chips: Daily, Weekdays, Weekly, Monthly, Yearly, Every few days. Only the chosen option's extra control shows:
  - Weekly → 7 day circles (M T W T F S S), at least one required
  - Every few days → − N + ("Every 3 days")
  - Monthly → defaults to today's day of month
  - Yearly → defaults to today's date
- **Time (optional):** "+ Add a time" button; once added, − 7:00 PM + in 15-minute steps and "Remove".
- **Next dates line:** "Next: Fri 4 Dec at 7:00 PM, then Fri 11 Dec".
- **Save** (primary) → back to Habits. Disabled until the name has text and the schedule is valid.

### Edit a habit — `07a-edit-habit.dc.html`
- Same as Add, pre-filled, with "Save changes".
- Quiet line under the next dates: "Changes start tomorrow. Past nights stay as they were."
- "Delete habit" text link in the Missed colour → Delete sheet.
- If paused: a "Resume" button replaces "Save changes" until something is edited.

### Delete a habit — `07b-delete-habit.dc.html`
- A sheet over the dimmed edit screen.
- Title: Delete "{name}"? Body: "It leaves Today and your nightly check-in, and its {n} nights of history are deleted. This can't be undone."
- Note: "Need a break instead? Pausing stops the reminder and keeps every night you've done."
- Buttons: **Delete habit** (Missed colour) → delete, back to Habits · **Pause instead** (outline) → pause, back to Habits · **Cancel** → close the sheet.

### Check-in — `08-check-in.dc.html`
- Opens from the notification, the check-in pill, or automatically when you open the app after the check-in time with cards left. Full screen, no tab bar.
- **One full-screen card, no stack.** The current card runs edge to edge across the top of the screen, from behind the status bar down to just above the buttons, with only its bottom corners rounded (36 pt). Close (×), "TONIGHT · 2 OF 5" with a thin white progress bar, and Undo (↶, dimmed on the first card) sit at the top of the card in white. Undo brings back the previous card and removes its answer.
- **The card** is the habit's colour darkened to about 55% brightness, with white text:
  - below the controls: the habit icon in a 64 pt circle
  - bottom: the habit name (Space Grotesk 42 bold), the question under it, then a thin divider and the benefit line in smaller text
- **Buttons:** two wide pills under the card: **Missed** (outline, × in the Missed colour) and **Did** (filled Did colour, ✓). Under them a quiet hint: "or swipe the card: left for Missed, right for Did".
- **Card shape:** all four corners rounded (about 44 pt, matching the screen's corners), so it looks full-screen at rest and reads as a card once it moves. While dragging it gets a soft shadow, and the next habit's card shows behind it, growing from 92% to full size as you drag (Tinder-style).
- **Swipe:** the full-screen card stays swipeable. It follows your finger sideways and tilts slightly from its bottom edge. A "DID" stamp (Did colour) fades in at the top left as you drag right, and a "MISSED" stamp (Missed colour) at the top right as you drag left. Past about 110 pt it slides off (right = Did, left = Missed) and the next habit's card slides in; otherwise it springs back. Vertical scrolling isn't used on this screen. Haptic tap on each answer.
- After the last card → Day done.
- If nothing is due today, don't show the check-in; the pill says "Nothing due tonight".

### Day done — `09-day-done.dc.html`
- A ring showing Did out of due ("3/5"), a one-word headline and one line.
  - All Did → "Perfect." · "Every one, done."
  - Half or more → "Solid." · "Your line went up today."
  - Fewer than half → "Logged." · "Showing up counts. Tomorrow's a new card."
- **Done** → Progress. "Change an answer" → Change an answer.

### Change an answer — `09a-change-answer.dc.html`
- Title "Tonight" with the live score ("3 of 5").
- Each habit with a Missed | Did switch. Changed rows show "edited" in Warning colour.
- Footer note: "You can edit tonight's answers until noon tomorrow."
- Button is **Done** until something changes, then **Save**.
- Also reachable from Progress by tapping a day block (that habit, that day), within the edit window.

### Progress — `13-progress.dc.html` (first day: `13b-progress-day-1.dc.html`)
- Title "Progress" with a 7D / 30D / 90D switch.
- Big consistency %, change vs the previous window, the line "of habits done, last 30 days", and a line chart of daily consistency over the window.
- **By habit** (last 14 due days): name, %, 14 small blocks (Did = habit colour, Missed or unanswered = Track), and the outcome line.
- Day 1 (no answers yet): a faint dotted line with one marker, "Your line starts tonight." and "One dot per check-in."

### Settings — `06a-settings.dc.html` (light: `L-settings-light.dc.html`)
Opened from the gear button on Habits; back arrow returns to Habits. Plain rows in three sections, no cards.
- **Nightly check-in:** "Check-in time" with − 9:30 PM + (30-minute steps, 7:00–11:30 PM). Note: "One reminder a night, only when something is due." Reschedules the notification.
- **Appearance:** a four-way switch: System, Light, Dark, Auto, with one line under it explaining the choice ("Light by day, dark from your check-in time." for Auto).
- **Export data:** creates `youplus-export-YYYY-MM-DD.json` (habits, answers, settings) and opens the share sheet so you can save it to Files or iCloud Drive. Under the row: "Last exported 8 days ago" in the Warning colour when older than 7 days (or "Never exported"), otherwise in tertiary text; "Saved just now" in the Did colour after exporting.
- **Import from a file:** reads that file back and replaces everything after a confirmation. Needed if the phone is reset.
- Note under the data rows: "Your habits live only on this phone. Export once a week and save the file to iCloud Drive."
- Footer: the small You+ symbol and "You+ 1.0" (the app version).

### Developer tools — Debug builds only
A **Developer** section at the bottom of Settings, above the footer. It exists only in Debug builds (see "Dev mode and Live mode" in CLAUDE.md) and never appears in TestFlight or App Store builds.
- **Test mode** (switch, off by default):
  - The check-in is open at any time of day, so you can test it before the check-in time.
  - The Today pill reads "Test mode · check-in open" and tapping it opens the check-in.
  - A small "TEST" badge in the Warning colour shows beside the date on Today, so you never forget it's on.
  - Answers are saved normally; use the flush actions to clear them.
  - Turning Test mode off brings back the normal timing straight away.
- **Delete last check-in:** removes every answer for the most recent day that has answers, so that night can be done again. Asks first: "Delete the check-in for {date}? Habits stay." with Delete (Missed colour) and Cancel.
- **Delete all check-ins:** removes every answer from every day. Habits and settings stay. Asks first: "Delete all {n} nights of check-ins? Habits stay. This can't be undone." with Delete all and Cancel.
- After either delete, Today, Progress and the reminder refresh straight away.

## 5. Light and dark
Use the semantic colour sets (`AppBackground`, `Surface`, `TextPrimary`, `Did`, …); they switch automatically. Light-mode references: `L-*.dc.html`. Check-in cards keep their rich colours and white text in both themes. In light mode the trail scene uses a pale sky: sky #D7E6F7, peaks #A3B4E0 and #7F92C8, snow cap white.

## 6. Out of scope for the personal version ("later")
Onboarding 01–04 (`later/0*-onboarding`), sign-in and the night-3 backup 10–12 (`later/1*`), analytics, widgets, Apple Watch, iPad layout, Android. For first launch, open straight on Habits with an empty-state line "Add your first habit" and the + button.

## 7. Preset habits (for picking icons, colours and words)
| Name | Icon (SF Symbol) | Colour | Benefit | Question |
| --- | --- | --- | --- | --- |
| Walk | figure.walk | teal | Lifts your mood and energy | Did you get out and move? |
| Drink water | drop | blue | Fewer headaches, steadier focus | Around 8 glasses? |
| Sleep by 11 | moon | indigo | Sharper mornings, calmer days | In bed before 11 last night? |
| Read 20 minutes | book | amber | A quieter mind before bed | A book, not a feed? |
| Phone down at 10 | iphone | rose | Fall asleep sooner | Screens off by 10? |
| Work out | dumbbell | olive | More energy, stronger heart | Did you train today? |
| Meditate | figure.mind.and.body | indigo | Less stress, more patience | A few quiet minutes? |
| Call family | phone | amber | Feel closer to the people you love | Did you call them? |
| Review spending | creditcard | olive | No surprises at month end | Looked at the month? |
