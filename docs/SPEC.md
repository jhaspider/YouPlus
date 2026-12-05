# You+ — product spec (personal version)

You+ is an iPhone app for building habits. During the day it reminds you what to keep in mind; at night you answer one card per habit, Did or Missed, in about 30 seconds. Over time a trail and a line show where your habits are heading.

This spec covers the **personal version**: one user, one iPhone, no account, no server of our own. The only network use is the optional roast writer (section 8). Screens marked "later" are designed but out of scope.

Design source: the You+ design canvas (https://claude.ai/artifact/5ab4yBpT7ueqjBXGaEQ62j) and the matching files in `design/screens/`. When this spec and a design file disagree, this spec wins.

---

## 1. Principles

- **Missing a night never resets anything.** No streaks that break. Progress is a percentage over a window.
- **Calm, not loud.** One main action per screen. Extra details appear only when they matter.
- **The phone is the only copy.** Everything is saved on the phone first. Export is the backup.
- **Light by day, dark by night.** Both themes are first class.
- **Funny about the habits, kind about the person.** The roast teases what you did or skipped, never who you are (section 8).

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
| startDate | Local date | Defaults to today. The habit is never due before this date. "Every few days" counts from it |
| asksAbout | sameDay / previousDay | sameDay: tonight's card asks about today. previousDay: tonight's card asks about yesterday ("Did you sleep by 11:30 last night?") and the answer is saved for yesterday |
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

A habit is **due** on a date if its schedule matches that date, the date is on or after `startDate`, and the habit isn't paused on that date. (Section 3, "Due".)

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
- morningOn (default true), morningTime (default 08:00)
- roastLevel: off / mild / spicy (default) / savage
- roastGIFs (default true)
- Roast writer API key: stored in the Keychain only, never in SwiftData and never in the export

## 3. Rules

- **Due** = the schedule matches the day AND the day is on or after `startDate` AND the habit isn't paused. Use this one rule everywhere: Today, tonight's cards, both notifications and the consistency maths. So a weekly habit set to Friday appears only on Fridays, a monthly one only on its day.
- **Tonight's cards** = habits with `asksAbout = previousDay` that were due yesterday (first, marked "About last night"), then habits with `asksAbout = sameDay` that are due today, each group in `sortOrder`.
- **Editing answers:** answers given in a check-in can be changed until 12:00 noon the day after that check-in, including "previous day" answers. After that they lock.
- **Late check-in:** if you open the app before noon and yesterday has unanswered habits, offer "Answer last night" before today's view. After noon they stay unanswered.
- **Consistency %** for a window = Did ÷ (Did + Missed + unanswered) over due days in that window, rounded. Periods on Progress: Week = the last 7 days; Month = this calendar month so far; Year = 1 January to today (one bar per month).
- **Change** = Week: vs the 7 days before ("↑ 6 vs last week"); Month: vs last month ("↑ 9 vs October"); Year: this month vs January ("↑ 21 since January").
- **Outcome line** per habit on Progress, using the last 14 due days:
  - 70% or more → "Likely feeling it" (the % in the Did colour)
  - 45–69% → "Starting to show" (the % in normal text)
  - under 45% → "Needs a few more nights" (the % in the Warning colour)
- **Day count** ("Day 12") = number of days on which you answered at least one card.
- **Editing a habit** changes it from tomorrow. Past answers keep their values.
- **Pausing** hides the habit from Today and the check-in and stops it being due. History stays. Resume from Edit.
- **App launch** always opens on the **Today** tab (after the first habit exists). If the check-in is open and has cards left, it opens over Today. Before any habit exists, open on Habits.
- **Deleting** removes the habit and all its answers. Ask first (screen 07b).
- **Notifications** (local, two a day, each only if at least one habit is due that day):
  - **Morning heads-up** at `morningTime` (default 8:00, can be switched off): today's due habits, plus a one-line roast of yesterday. Example (Spicy): "Morning. 4 on today: Walk, Water, Read, Phone down at 10. Yesterday you skipped water, so… maybe sip something?" With Roast mode off: "4 on today: Walk, Water, Read, Phone down at 10."
  - **Evening check-in** at `checkInTime`: "Check-in's open. 5 questions. Be honest, we can tell." (Off: "{n} quick cards for today.")
  - Schedule the next 7 days of both after every check-in and whenever habits or times change. The roast text is written right after the check-in (the app is open then) and stored; if it isn't available, use the plain text.
- **Projection** ("Where you're headed"): for each habit take the Did rate over its last 14 due days. A habit counts as "automatic" after 30 Dids in its last 40 due days; give the date that would happen if the current rate holds. Habits under 45% are "side quests". The roast writer turns these facts into one or two sentences; without it use: "At this pace, by {end of next month}: {best habit} becomes automatic. {weakest habit} needs work."

## 4. Screens in scope

Each screen lists what it shows, what you can do, and where it goes. File names are in `design/screens/`.

### Spacing (all screens)
- The design frames are 390 × 844 and **include the status bar area**. A screen's top padding in the design (about 50 px) is measured from the very top of the phone, not from the safe area.
- In SwiftUI: put content **8 pt below the top safe area** and add nothing else on top. Don't add the design's top padding to the safe area; that doubles the gap.
- Title row ("Progress", "Habits", the date on Today) is 44 pt tall at 28 pt Space Grotesk Bold. Side margins are 24 pt. The check-in card is the exception: it runs behind the status bar.

### Today — `05b-today.dc.html` (first day: `05a-today-day-1.dc.html`)
- Shows only habits **due today** (see "Due"). A "previous day" habit shows with the hint "Tonight · asked tomorrow".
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
- **Starts:** two chips, **Today** (default) and **Later…**. Later opens a bottom sheet (`07c-add-habit-start-date.dc.html`): "When should it start?", a month calendar with ‹ › to change month, past days and today dimmed, the picked day filled in the Did colour, and Cancel / "Start Wed 2 Dec". After picking, the chip reads the date ("Wed 2 Dec").
- **Ask about:** two chips, **That day** (default) and **The day before**. Under them: Tonight we'll ask: "Did you {name} today?" or "…yesterday?". Use The day before for things you only know the next evening, like sleep.
- **Next dates line:** counts from the start date: "Next: Fri 4 Dec at 7:00 PM, then Fri 11 Dec".
- **Save** (primary) → back to Habits. Disabled until the name has text and the schedule is valid.

### Edit a habit — `07a-edit-habit.dc.html`
- Same as Add, pre-filled, with "Save changes". No Starts row (it has already started). Ask about is editable; a change applies from tomorrow.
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
- **One full-screen card, no stack.** The current card runs edge to edge across the top of the screen, from behind the status bar down to just above the buttons, with all four corners rounded (see "Card shape"). Close (×), "TONIGHT · 2 OF 5" with a thin white progress bar, and Undo (↶, dimmed on the first card) sit at the top of the card in white. Undo brings back the previous card and removes its answer.
- **The card** is the habit's colour darkened to about 55% brightness, with white text:
  - below the controls: the habit icon in a 64 pt circle
  - bottom: the habit name (Space Grotesk 42 bold), the question under it, then a thin divider and the benefit line in smaller text
  - "previous day" cards add a chip above the name: ↶ "About last night · Thu 26 Nov", and the question talks about last night or yesterday
- **Buttons:** two wide pills under the card: **Missed** (outline, × in the Missed colour) and **Did** (filled Did colour, ✓). Under them a quiet hint: "or swipe the card: right for Did, left for Missed".
- **Card shape:** all four corners rounded (about 44 pt, matching the screen's corners), so it looks full-screen at rest and reads as a card once it moves. While dragging it gets a soft shadow, and the next habit's card shows behind it, growing from 92% to full size as you drag (Tinder-style).
- **Swipe:** the full-screen card stays swipeable. It follows your finger sideways and tilts slightly from its bottom edge. A "DID" stamp (Did colour) fades in at the top left as you drag right, and a "MISSED" stamp (Missed colour) at the top right as you drag left. Past about 110 pt it slides off (right = Did, left = Missed) and the next habit's card slides in; otherwise it springs back. Vertical scrolling isn't used on this screen. Haptic tap on each answer.
- After the last card → Day done.
- If nothing is due today, don't show the check-in; the pill says "Nothing due tonight".

### Day done — `09-day-done.dc.html`
- **Top row:** a small ring with Did out of due ("3/5") and a headline beside it, with one line under it ("Your line went up today."). With Roast mode on, the headline comes from the roast writer ("Mid, but rising."); with it off, use: all Did → "Perfect.", half or more → "Solid.", fewer → "Logged."
- **Roast card** (hidden when Roast mode is off): a GIF on top (if GIFs are on), a small label in the Missed colour ("SPICY ROAST"), the roast in Space Grotesk 20, and two buttons: **Roast me harder** (asks again one level up, Savage at most) and Share (share sheet with the roast text, plus the GIF if any).
- **Where you're headed:** one outlined row with the trend icon and the projection (see "Projection").
- **Done** → Progress. "Change an answer" → Change an answer.
- If the roast writer is slow (over 4 seconds) or offline, show a built-in roast straight away; never a spinner.

### Change an answer — `09a-change-answer.dc.html`
- Title "Tonight" with the live score ("3 of 5").
- Each habit with a Missed | Did switch. Changed rows show "edited" in Warning colour.
- Footer note: "You can edit tonight's answers until noon tomorrow."
- Button is **Done** until something changes, then **Save**.
- Also reachable from Progress by tapping a day block (that habit, that day), within the edit window.

### Progress — `13-progress.dc.html` (first day: `13b-progress-day-1.dc.html`)
- **Header:** "Progress" and a period button on the right showing "This week", with three small dots for where you are in the cycle. **Each tap moves to the next period:** This week → This month → This year → back to This week.
- **Big %** for the period, the change in the Did colour ("↑ 6 vs last week"), and a line under it ("of habits done this week").
- **Bar chart:** one bar per day (Week, Month) or per month (Year). The selected bar is solid Did, the rest faded. **Tap a bar to show its date** above the chart: "Wed 25 Nov · 80% · 4 of 5 done" (Year: "October · 61% of habits done"). By default the latest bar is selected ("Fri 27 Nov · today"). Three axis labels under it (first, middle, last).
- **Where you're headed:** a card with the projection in Space Grotesk 20 and a roast line under it. Hidden when Roast mode is off; then show the plain projection only.
- **By habit:** a quiet list with dividers: name, % on the right (Did colour ≥70, normal text 45–69, Warning colour <45), 14 thin blocks for the last 14 due days, and the outcome under it ("Likely feeling it").
- Swift Charts is fine for the bars; each bar must be tappable and read out by VoiceOver with its date and value.
- Day 1 (no answers yet): unchanged.

### Settings — `06a-settings.dc.html` (light: `L-settings-light.dc.html`)
Opened from the gear button on Habits; back arrow returns to Habits. Plain rows in sections, no cards.
- **Reminders:** "Evening check-in" with − 9:30 PM + (30-minute steps, 7:00–11:30 PM). Then "Morning heads-up" with a switch (on by default) and, when on, "Morning time" with − 8:00 AM + (30-minute steps, 5:00–11:00 AM). Note: "Only on days something is due. Weekly and monthly habits show up on their day only." Any change reschedules the notifications.
- **Appearance:** a four-way switch: System, Light, Dark, Auto. **System is the default** and must really follow the iPhone (don't force a colour scheme; leave `preferredColorScheme` as nil). The line under it: "Default. Follows your iPhone's Light or Dark setting." / "Always light." / "Always dark." / "Light by day, dark from your check-in time."
- **Roast mode:** a four-way switch Off / Mild / Spicy / Savage with a sample line under it that changes with the choice. Then "GIFs with roasts" (switch), and "Roast writer" → a screen with two fields, the Claude API key and the GIPHY API key (GIFs only), each saved to the Keychain. The row shows "Claude · connected" in the Did colour when a test call works, or "Not connected · using built-in roasts" in tertiary text. Note: "Roasts your habits, never you. Habit names and answers are sent to the AI to write them; nothing else leaves your phone. No connection? You get built-in roasts."
- **Export data:** creates `youplus-export-YYYY-MM-DD.json` (habits, answers, settings) and opens the share sheet so you can save it to Files or iCloud Drive. Under the row: "Last exported 8 days ago" in the Warning colour when older than 7 days (or "Never exported"), otherwise in tertiary text; "Saved just now" in the Did colour after exporting.
- **Import from a file:** reads that file back and replaces everything after a confirmation. Needed if the phone is reset.
- Note under the data rows: "Your habits live only on this phone. Export once a week and save the file to iCloud Drive."
- Footer: the small You+ symbol and "You+ 1.0" (the app version).

### Notifications — `14-notifications.dc.html`
What the morning and evening notifications look like on the lock screen, at each roast level (see "Notifications" in section 3).

### Developer tools — Debug builds only
A **Developer** section at the bottom of Settings, above the footer. It exists only in Debug builds (see "Dev mode and Live mode" in CLAUDE.md) and never appears in TestFlight or App Store builds.
- **Test mode** (switch, off by default):
  - The check-in is open at any time of day, so you can test it before the check-in time.
  - The Today pill reads "Test mode · check-in open" and tapping it opens the check-in.
  - A small "TEST" badge in the Warning colour shows beside the date on Today, so you never forget it's on.
  - Answers are saved normally; use the flush actions to clear them.
  - Turning Test mode off brings back the normal timing straight away.
- **Send test notifications:** fires the morning and evening notifications 5 seconds later, so you can see them without waiting.
- **Roast preview:** pick a level and generate a roast from the current data, showing the raw reply, so you can tune the prompt.
- **Delete last check-in:** removes every answer for the most recent day that has answers, so that night can be done again. Asks first: "Delete the check-in for {date}? Habits stay." with Delete (Missed colour) and Cancel.
- **Delete all check-ins:** removes every answer from every day. Habits and settings stay. Asks first: "Delete all {n} nights of check-ins? Habits stay. This can't be undone." with Delete all and Cancel.
- After either delete, Today, Progress and the reminder refresh straight away.

## 5. Light and dark
Use the semantic colour sets (`AppBackground`, `Surface`, `TextPrimary`, `Did`, …); they switch automatically. Light-mode references: `L-*.dc.html`. Check-in cards keep their rich colours and white text in both themes. In light mode the trail scene uses a pale sky: sky #D7E6F7, peaks #A3B4E0 and #7F92C8, snow cap white.

## 6. Out of scope for the personal version ("later")
Onboarding 01–04 (`later/0*-onboarding`), sign-in and the night-3 backup 10–12 (`later/1*`), a server of our own for the roast writer (needed before going public), payments, analytics, widgets, Apple Watch, iPad layout, Android. For first launch, open straight on Habits with an empty-state line "Add your first habit" and the + button.

## 7. Preset habits (for picking icons, colours and words)
| Name | Icon (SF Symbol) | Colour | Benefit | Question |
| --- | --- | --- | --- | --- |
| Walk | figure.walk | teal | Lifts your mood and energy | Did you get out and move? |
| Drink water | drop | blue | Fewer headaches, steadier focus | Around 8 glasses? |
| Sleep by 11:30 | moon | indigo | Sharper mornings, calmer days | Did you sleep by 11:30 last night? (asks about the day before) |
| Read 20 minutes | book | amber | A quieter mind before bed | A book, not a feed? |
| Phone down at 10 | iphone | rose | Fall asleep sooner | Screens off by 10? |
| Work out | dumbbell | olive | More energy, stronger heart | Did you train today? |
| Meditate | figure.mind.and.body | indigo | Less stress, more patience | A few quiet minutes? |
| Call family | phone | amber | Feel closer to the people you love | Did you call them? |
| Review spending | creditcard | olive | No surprises at month end | Looked at the month? |

## 8. Roast mode (the AI roast writer)
You+ is presented as a playful app that roasts you about your habits and shows where you're heading. Seen on Day done, Progress and the notifications.

**Levels**
- **Off:** plain, kind copy everywhere (the old wording).
- **Mild:** gentle teasing, no slang overload. "Water: 2 of 7. Your plants are drinking more than you."
- **Spicy (default):** cheeky, current slang. "Water: 2 of 7. Your kidneys just left you on read."
- **Savage:** sharper, more slang, very mild swearing allowed. "Bestie, you are 60% iced coffee and 40% excuses."

**Rules for every roast** (put these in the system prompt and check replies against them)
- Roast the habit and the numbers, never the person: nothing about looks, body, weight, food amounts, money, race, gender, religion, health or mental health. No slurs.
- One or two short sentences. British or US spelling to match the phone's region.
- Always grounded in real data from tonight or the last 14 days. No made-up facts.
- **Kind switch:** after 3 nights in a row with less than a third done, or the first night back after 3+ days away, skip the roast and send a warm line instead ("Welcome back. One card at a time.").
- Only Did/Missed data and habit names are sent. No name, no location, no device data.

**How it works (personal version)**
- Provider: Anthropic's Claude API, model `claude-haiku-5-5` (fast and cheap for short text). You paste your own API key in Settings → Roast writer; it lives in the Keychain.
- One request right after each check-in returns JSON: `{ "headline", "roast", "gifQuery", "projection", "morning", "evening" }`. Day done uses headline, roast, gifQuery and projection; `morning` and `evening` become tomorrow's notification texts. "Roast me harder" makes one more request at the next level.
- Progress reuses the latest projection and roast; refresh at most once a day.
- Timeout 4 s. On any failure use built-in lines: `RoastLines.swift` with at least 20 lines per level, each a template filled with the real numbers.
- GIFs: search a GIF service (GIPHY) with `gifQuery`, rating G only, and show its required attribution. Cache the file. Reduce Motion → show the first frame. GIFs off → no image.
- **Before going public** the key must move to a small server we run (so it isn't in the app), with rate limits. That's a go-public task, not now.
