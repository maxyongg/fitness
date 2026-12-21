# Matchday for iPhone

The phone page as an app: its own icon, full screen, opens with no signal, and no Safari
storage to lose. GitHub's Mac builds it and sends it to TestFlight, so no Mac is needed
after the one-off setup below.

## How it works

- The app shows the live page (https://maxyongg.github.io/fitness/) in a web view. It
  saves a copy each time, so it opens instantly and offline; when you come back to it, it
  checks for a newer page and swaps it in. It waits if you are typing, and sets you have
  typed survive anyway (the page keeps a draft). Re-prescriptions are `rx.json` since
  2026-12-17, not the page: the page keeps its last copy and re-reads it each time it
  comes to the front, so a new prescription arrives without a new page.
- **Page changes need no new build.** Re-prescriptions, page fixes and new tabs arrive
  in the app like in Safari. A new build is only for changes in this folder.
- Links that leave the page (GitHub, Shortcuts) open in their own app.
- **Native chrome** (build 11 on, `Shell.swift`): the system tab bar (Train, History,
  Progress, Sleep, Info) and a title bar on each tab, with the cog, and a + on Train and
  History that opens Import as a sheet. There is one web view; it moves into the tab on
  screen and the page is told which view to show (`window.matchdayChrome.show`). With
  `window.matchdayApp.chrome` set the page hides its own header, bottom nav and big
  titles (`html.chrome` in `index.html`) and sits between the bars by
  env(safe-area-inset-*), which now include them. Every screen's content is still the
  page, so it still changes without a build.
- **Train is the app's own screen** (build 12 on, `Train.swift`), drawn in UIKit over the
  web view with **the page as its engine**. The screen reads the page's Train as data
  (`window.matchdayTrain.state()`) and hands every tap and keystroke back
  (`window.matchdayTrain.act(...)`), which the page applies to its own fields and buttons.
  So drafts, swaps, the short version, saving to the inbox, the debrief and the watch are
  still the page's code, and a re-prescription, a review or a debrief changes the screen
  with no build. The page says when its Train changed (the bridge's `train.changed`, from a
  MutationObserver) and the screen reads it again. **The switch:** `TRAIN_NATIVE` in
  `index.html`. Set it to `false` and push, and the app shows the page's own Train again,
  no build. The screen also steps aside while a page sheet is up (settings, the rotate
  sheet) and for a state it can't read. **The trade-off:** what the Train screen *says*
  still changes with the page, but how it is *laid out* is now Swift, so a layout change
  there needs a build. A field the page adds is ignored until a build draws it.
- **Any exercise, and the own workout** (build 13 on): every slot's ⇄ menu ends in "Any
  exercise…", the app's picker (`ExercisePicker.swift`: the page's list from
  `window.matchdayTrain.exercises()`, searchable, and a typed name not in it can be
  added). The Own tab (a workout he builds: a class, the gym with others) is drawn by the
  app too, with the same picker for "+ Add exercise". The app says it can draw Own with
  `native: ["train", "own"]`; build 12 says only `"train"`, and the page then shows its
  own Own view in place of the native screen. From build 21 the app's session bar shows
  the five of the week only, and the own workout starts from the title bar's +, a menu of
  Own workout and Import (his ask: the bar was cramped on the Duo upright). The page's
  own bar, in Safari or with `TRAIN_NATIVE` off, keeps its Own tab. Some of the look is from Strong's workout
  screen (his recording, 2026-12-17): the ··· menu on an exercise, a full-width "+ Add
  set", a confirm before an exercise with sets typed in it is removed, set boxes that turn
  green once filled, and − and + on the keyboard bar (reps by 1, kg by 2.5, minutes by 5).
- **Set rows** (build 14 on; his ask, 2026-12-17: "follow Strong's UI a bit more
  closely"). Each set is a row: last time's set, kg, reps, and a tick that greens the row.
  Kg and reps come pre-filled grey (the page's rule, `docs/workflows.md`); the tick takes
  them, or what's typed. Typing alone ticks nothing, as in Strong: Save asks about rows
  typed in and left unticked. A slot's ··· menu adds or drops a set, swaps, and takes
  it out for today (a line with Put back); "+ Add exercise" adds one to a session too, all
  for that session only. Last time is dated rows, not one line. The page's adaptor is
  version 3 (`state().v`) with ops `kg`, `rep`, `tick`, `sets`, `remove`, `restore`,
  `add`, `swap`. The app says it draws them with `"sets"` in `native`: **builds 12 and 13
  don't, so they show the page's own Train**, which has the same rows; a version below 3
  (an offline copy of an older page) does the same in build 14.
- **Previous and Delete** (build 15 on; his ask on build 13, 2026-12-17). A tap on last
  time's set fills that row's kg and reps (no tick); a set swiped left shows Delete, and
  the sets under it move up (ops `prev`, `delset`). The page's ··· is now a short menu
  (add a set, remove the last, Swap exercise › the list, out for today), floats above the
  app's tab bar, and holds the page still while it's open. The page now asks for
  `"sets2"`, so **build 14 shows the page's Train too**: its native rows have neither
  gesture.
- **Train's design and native pop-ups** (build 16 on; his picks A–E from the design
  proposal, and "change all the pop up boxes to actual pop up boxes … no longer a need
  for the three dots menu", 2026-12-17). The session header is the title, two lines of
  the brief (More), two tiles (the coach's note, last night) and one line of sets and
  minutes; a bar under the sessions fills as sets are ticked. An exercise card is its
  name, its target and today's line, then the sets; Why and Last time are a tap away. A
  finished exercise folds to one line ("30 × 12, 11, 10") a moment after its last tick,
  and a tap opens it again (ops `fold`, `unfold`). A tick starts the rest timer: a bar
  above the tab bar with −15, +15 and Skip, green when it's up, and a notification if the
  phone is locked (asked for at the first tick). The page keeps the rest's end time
  (`state().rest`; ops `rest.add`, `rest.skip`), so the page and the app agree; its
  length is in Settings, default 1:45 (his choice), Off turns it off. **No ··· any
  more**: a tap on the exercise's kind ("Anchor ⇄", "Added ⇄") opens a system sheet
  (`SlotSheet.swift`, half height, dragged up for more) with the slot's own choices, "Any
  exercise…" (the picker, pushed in the same sheet) and Out for today; sets are + Add
  set and a swipe. Settings is a system sheet too (`SettingsSheet.swift`: the rest timer,
  the token, the PIN), from the cog or from the page's own links to it (op
  `settings.open`); the page still keeps the values (`matchdayTrain.settings()`,
  `saveSettings()`). The app says it has them with `"rest"` and `"settings"` in `native`.
  The page has the same design, with the ··· gone there too and Out for today in its swap
  sheet, so build 13 has it, in the page's own sheets.
- **The Duo's wide screen and tab switches** (build 18; his screenshots of 1.1 on the
  Duo's inner screen, "previously it was more duo oriented", and a recording of a flash
  on leaving Train, 2026-12-17). From 760pt wide (the Duo unfolded on its side, a large
  iPhone on its side) Train is two panes: the session's header and an outline of its
  exercises (sets ticked, a tick when done, a tap scrolls to the card) down the left, the
  cards down the right, as the page's own Train had it before Train went native
  (`TrainScreen.place()`, `Outline` in `TrainViews.swift`); football stays one panel. On
  the page, Info and Progress's muscles go two columns from 760px. **The flash:** one
  web view serves every tab, and moved into a tab it showed its last view (the page's
  own Train, leaving Train) for a frame or two before the page switched. Each tab now
  keeps a still of itself when the web view leaves, and holds it (a blank on a first
  visit) over the web view until the page has drawn that tab's view (`Page.show(view:)`
  waits two animation frames, at most half a second; `Holder.hold`/`uncover`). For the
  still to match, each page view keeps its scroll place (`switchView`); tapping the tab
  that's up goes to its top.
- **Supersets** (build 26; his ask, 2026-12-21: "need to add capability on the logger to
  create supersets", the day he noted two by hand). An exercise's sheet has "Superset
  with…", a list of the session's other exercises pushed in the same sheet (ticked if in
  its superset; a tap adds one, or takes a ticked one out), and "Leave the superset" when
  in one. The page keeps them, for that session only, in the draft (`plan.ss`, the own
  workout's `own.ss`), and sits each one's cards together in the programme's order where
  the first of them is. A card in one has "SUPERSET" at the top right and an accent edge
  down its left (the outline's row too), 4 points from its partner. A tick starts the rest
  only once every exercise in it has that round's set ticked; a tick mid-round ends any
  rest running. Saved as each exercise's `supersetGroup`; `drain.py` writes a `superset:`
  line into the log. Ops `superset {i, with}` and `unsuperset {i}`; each slot's state has
  `superset` (`pos`, `label`, `options`). Builds before 26 draw no way to make one, but
  show a superset's cards together and follow the rest rule (both are the page's).
- **Fonts:** the page's Barlow Condensed (headings, titles) and IBM Plex Mono (labels,
  numbers) are bundled (`Matchday/Fonts/`, SIL Open Font Licence, the licences beside
  them) for the native screens and the title bars.
- **The watch is read by itself** (page change, 2026-12-17): when the app opens or comes
  back to the front (at most every 10 minutes), and after a lift is saved, every 30 s for
  4 minutes until that session's workout is in, then the debrief starts on its own. A
  read commits only what is new; unchanged nights aren't sent again.
- **The watch's data with the app closed** (build 19, version 1.2; his ask: "auto import
  of sleep data and workout data"). `Sync.swift`: at every launch, background ones too,
  the app sets up Health observers for workouts, sleep and resting heart rate, with
  background delivery (the `healthkit.background-delivery` entitlement). When the watch
  hands the phone one, iOS wakes the app, even if it isn't running, and it uploads what's
  new by itself: workouts Health hasn't handed it before (an anchored query, the last 3
  days) as Apple's records with the watch's readings, and the nights that are new or
  changed, in one `inbox/watch-*-bg.txt` for the Watch upload Action (`docs/workflows.md`,
  watch data). It always tells Health it's done, or Health stops waking it after three
  misses. While the phone is locked, Health can't be read (Apple: the store is encrypted
  while locked): the wake is noted and it asks iOS for a background app refresh to try
  again (`fetch` mode, `com.maxyongg.matchday.sync`). In front, the page reads as before
  and the app only tells it to read now (`matchdayWatchNew`), marking those workouts seen
  so they don't go up twice; the nights always go up from the app (`health.nights`).
  Settings → Background import shows the last wakes (when, what woke it, what went up or
  why not) and any type Health refused to deliver. Untested here: no Claude session can
  run the app, so what iOS actually does is read from that log and from "watch upload
  (background)" commits.
- **Widgets and the rest timer on the Lock Screen** (build 22, version 1.3; his ask on the
  roadmap: "native widgets for workouts and sleep"). A widget extension, `Widgets/`,
  SwiftUI as WidgetKit requires (the app stays UIKit), its own App ID
  `com.maxyongg.matchday.widgets` with no capabilities. **Next session** (small, medium,
  large, extra large from build 23; Lock Screen rectangle, circle, line): the session he's owed, by the picker's rule
  ported from the Claude-app widget (`Widgets/Plan.swift`), each lift's load and sets ×
  reps from `state.json`, the match tonight or tomorrow, "New loads after 10pm" while a
  logged session waits on the review. **Last night** (the same sizes): time asleep, bed to
  up, the stages as a bar or, from medium up, over time (`data/hr/sleep-YYYY-MM.json`),
  HRV and resting heart rate, from `data/health.json`'s nights; a night that isn't last
  night's says which it is ("Tue night"). Both read main on raw.githubusercontent.com with
  no login, as the Claude-app widget does, and keep the last good copy for no signal; the
  app asks them to read again each time it goes to the background. A tap opens Train or
  Sleep (`matchday://train`, `matchday://sleep`). **Rest timer**: a Live Activity
  (`Shared/RestActivity.swift`, `Rest.swift`'s `RestLive`, `Widgets/RestLive.swift`) from
  a tick to the end of the rest, moved by −15/+15, ended by Skip or once the app is open
  after the rest; it counts down by itself and shows "Rest’s up" when it's over. If the
  repo goes private (Next builds 6), the widgets need the token: a keychain group shared
  with the app. **The look, from build 25**, is the Claude-app widget's, his pick: the
  system font in sentence case ("Tomorrow, 19 Dec", "Upper C" in bold), each load on a
  chip, "This week" as cells, rows spread down the height, a ↻ at the top right
  (`Refresh.swift`: an App Intent that does nothing, after which iOS reads the widget
  again). Colours go through `Paint` (`Look.swift`): the app's in full colour, and on a
  tinted or clear Home Screen, where iOS keeps only each thing's opacity and paints it
  all one colour, see-through fills under solid text. Solid fills there come out as
  blank blocks, as build 24's week did.
- **"Send watch data" reads Health directly** (build 8 on): no trip to Shortcuts, and it
  works whenever the app is open. Workouts arrive as Apple's own records (exact start, end
  and type) through the Import tab's code; nights go up in the shortcut's format for
  `watch.py`. Details in `docs/workflows.md` (watch data).
- The GitHub token and PIN are kept in the Keychain as well as the page's storage, so they
  come back if the web view's data is ever cleared.
- The page sees `window.matchdayApp` when it runs in the app: `version`, `build` (from
  build 10), `health` (Health can be read), `saved` (token and PIN from the Keychain) and
  `call(op, args)`, the bridge. The foot of the Info tab shows the build.
- No status bar when the screen is wider than tall (`PageController`): the Duo's inner
  screen otherwise keeps it in landscape as a floating cluster over the page's date and
  cog, and reports no safe-area inset for it.

Files: `project.yml` (XcodeGen spec; the `.xcodeproj` is generated, not committed),
`Info.plist`, `Matchday/` (Swift, icon, colours, privacy manifest, entitlements),
`make_icon.py` (draws the icon). In `Matchday/`: `AppDelegate.swift` (window),
`Shell.swift` (tab bar, title bars, the web view's holders), `Page.swift` (the web view,
saved copy, `window.matchdayApp`, the Train state and actions), `Bridge.swift` (the ops
the page can call), `Health.swift` (HealthKit reads), `Keychain.swift`; the Train screen
is `Train.swift` (the screen), `TrainViews.swift` (its cards), `TrainState.swift` (the
page's state as Swift types), `ExercisePicker.swift` (any exercise) and `Style.swift`
(the page's colours and faces), `SlotSheet.swift` (an exercise's sheet),
`SettingsSheet.swift` and `Rest.swift` (the rest bar and its notification; `SlotSheet.swift`
also holds `SupersetPicker`, build 26), `Sync.swift` (build 19:
sends the watch's workouts and nights when Health wakes the app). `Widgets/` (build 22): the
widget extension (`Widgets.swift` the bundle, `SessionWidget.swift`, `SleepWidget.swift`,
`RestLive.swift`, `Plan.swift` the picker, `Store.swift` the reads, `Look.swift` the
colours and faces and `Paint`, `Refresh.swift` the ↻, `Info.plist`); `Shared/` holds what both targets compile. The workflow is `.github/workflows/ios.yml`; Claude can't edit
`.github/`, so a change to it is drafted for Max to paste in.

## Status

- **Build 5 (2026-12-17)** signed, uploaded and installed through TestFlight, so the
  whole pipeline works. It crashed on every tap on iOS 27.3 (iPhone Duo): the crash log
  shows UIKit's gesture handling inserting nil
  (`-[UIGestureRecognizer _delayTouchesForEvent:inPhase:]`), with the web view hosted in
  SwiftUI.
- **Build 6** hosts the web view in plain UIKit instead (`AppDelegate.swift`: app and
  scene delegate, the web view as the root view controller's view), the way Safari
  does, and declares `UIApplicationSupportsIndirectInputEvents`.
- **Runner:** `xcode-27` since build 7 (2026-12-17: Xcode 27.3, iOS 27 SDK; Max changed
  `runs-on` from `macos-26`). GitHub names its Xcode images by Xcode, not by macOS.
- **Build 7** = build 6 built with Xcode 27.3. **Confirmed working on his phone
  (2026-12-17): no more crashes.**
- **Build 8** adds the bridge, HealthKit and the Keychain (Next builds). Needs HealthKit
  ticked on the App ID first (step 3; ticked 2026-12-17). Run 8 compiled, signed and
  exported with the HealthKit entitlement, then App Store Connect refused the upload: an
  app with HealthKit must carry `NSHealthUpdateUsageDescription` too, even read-only.
  Added in **build 9** (2026-12-17), the first build with the bridge: compiled, signed
  and uploaded, and installed on his phone. He couldn't find Send watch data (it was only
  on History, Football, the debrief card and the sleep card's Update), so the Import tab
  now leads with it in the app. **Health reading confirmed 2026-12-17** (15:11): three
  workouts saved as Apple's records, replacing the shortcut's guesses, whose ends ran 3–8
  minutes late (56 not 63 min, 104 not 107, 73 not 76) and whose type was just
  "Workout"; three nights matched the shortcut's within a minute. Shortcut kept as a
  fallback until a lift and a match have each gone through the app.
- **Build 10** hides the status bar in landscape (the Duo's inner screen put it over the
  date and cog) and tells the page its build number.
- **Build 11** is the native chrome: tab bar, title bars, Import as a + sheet (Shell.swift,
  replacing PageController). **On his phone 2026-12-17.** His notes, landscape on the
  Duo's inner screen: the top-right bar was clunky (the + and cog stacked in a pill, the
  tabs a rail down the right) and the title font was ugly (SF Pro). Build numbers are run
  numbers, so "build 8" elsewhere in this file means the bridge build, which is 9 in
  TestFlight.
- **Build 12** (2026-12-17): the native Train screen (How it works), the titles in
  Barlow Condensed, and the iPhone layout everywhere: `Shell` overrides the horizontal
  size class to compact, which should put the tab bar back along the bottom and the
  title bar's buttons in a row on the Duo's inner screen. That last part is a reading of
  his screenshot (regular width puts the tabs in a rail), not something seen, so check
  it in landscape. The web view's alert() and confirm() now show as system alerts; before
  this, confirm() answered no in the app ("debrief before the watch data is in?").
  **On his phone 2026-12-17.** The compact override changed nothing in landscape on the
  Duo's inner screen: the + and cog still stacked in a column, the tabs still a rail. It
  is gone again in build 13.
- **Build 13** (2026-12-17): any exercise and the own workout (How it works), and the +
  and cog as one title-bar item holding a row (`Shell.barButtons`), so the bar has one
  item to lay out, not two to stack. That is another try at landscape, not something
  seen: check it there. The tabs' rail in landscape is iOS's own and was left alone.
  The page side (the History, Progress and Sleep pages' top spacing, the swaps, Own) went
  live with no build.
- **Build 14** (2026-12-17): set rows (How it works). The page went first, so from that
  push until build 14 is installed, builds 12 and 13 show the page's Train. Check: the
  tick on a set with no grey reps opens the reps box; a slot taken out with a ticked set
  asks first; the ··· menu's swap list; "N more" on the last-time rows.
- **Build 15** (2026-12-17): Previous and Delete (How it works), from his recording of
  build 13: the ··· sheet scrolled the page under it and ran under the tab bar, and a
  set couldn't be taken out. Check: a sideways swipe on a set, and that an up-and-down
  drag starting on one still scrolls.
- **Build 16** (2026-12-17): Train's design A–E, the rest timer and native pop-ups (How it
  works). He goes from 13 straight to 16. The page went first: build 13 shows the page's
  Train with the new design, and its own sheets. Check: the rest bar after a tick, over
  the keyboard while typing; the notification with the phone locked (the permission
  prompt comes at the first tick); a finished exercise folding and opening again; the
  kind's sheet at half height, "Any exercise…" growing it to full; the cog's sheet saving
  the rest timer; the bar under the sessions filling.
- **Build 17, version 1.1** (2026-12-17; his ask: "push down the newest build at v1.1").
  **On his phone 2026-12-17.**
  The app is as build 16; the version is what's new. His recording of 16 showed set rows
  with reps typed and no tick coming back ticked after a tab switch, + Add set or a
  delete: the page read a draft with no tick in it as one from before the set rows. A page
  fix (`restoreDraft`, by the draft's time), so build 13 and 16 have it too.
- **Build 18** (2026-12-17): the Duo's two panes and the tab-switch flash (How it works).
  With it, a page fix any build has: the Info page's Wed Rest row was drawn as the rest
  timer's floating bar (the timer's class was `rest`, the row's too; the timer's is
  `restbar` now). Check on the Duo's inner screen on its side: Train in two panes, the
  outline's tap, typing in a set with the keyboard up; then switching tabs, from Train
  above all, with no flash; History's place kept after a trip to another tab.
- **Build 19, version 1.2** (2026-12-17): the watch's workouts and nights with the app
  closed (How it works). Needs nothing from him but installing it and opening it once
  (that first launch sets up the observers; the Health permission is the one he already
  gave). The page side went first and works on any build: each night goes up once, and
  again only when it changed (it had gone up ten times on 2026-12-17). Check over the
  next days: Settings → Background import should fill with wakes after a night and after
  a workout, and `git log --grep "watch upload (background)"` show uploads with the app
  closed. If it says "not allowed" for a type, the entitlement didn't survive the cloud
  signing: check the uploaded build's entitlements (Next builds 1, Risk). Next, if it
  works: native widgets (Next builds 5) would read the same data.
- **Build 20, version 1.2** (2026-12-17): build 19 with its privacy declaration. Build 19
  uploaded green but never reached TestFlight (over half an hour, on his word "over an
  hour"): it was the first build to use a "required reason" API (`UserDefaults`, in
  `Sync.swift`) and `PrivacyInfo.xcprivacy` declared none, which App Store Connect
  refuses after the upload (ITMS-91053, by email to the account, not in the run's log).
  Now declared (CA92.1, the app's own data), and `project.yml` names the file as a
  resource so it is certainly packed. **Rule for every build:** a new use of
  `UserDefaults`, file dates, system uptime, disk space or the keyboards list needs its
  reason in `PrivacyInfo.xcprivacy` first (Apple's "required reason API" list).
- **Build 21, version 1.3** (2026-12-17): from his screenshot of build 20 on the Duo's
  inner screen upright, where the tab bar is a rail down the right and six sessions
  shared what was left: Upper A against the left edge, Football's days cut to "TUE·F…".
  Own is out of the session bar and under the title bar's + (a menu: Own workout, which
  opens Train on it, from History's + too; Import), and the bar has 8 points either side.
  Check: the five fit with Football's "TUE·FRI" whole; + → Own workout from History.
  **Uploaded 2026-12-17.**
- **Build 22, version 1.3** (2026-12-17): the widgets and the rest timer's Live Activity
  (How it works). **Uploaded 2026-12-17**: compiled first time, and the export's automatic
  signing registered the extension's App ID and profile by itself (nothing ticked by hand).
  The first build with a second target: if a later export fails on
  `com.maxyongg.matchday.widgets` (no App ID, no profile), register it by hand as in
  Setup step 3 (description `Matchday Widgets`, no capabilities) and run the workflow
  again. Check: add both widgets (long-press the Home Screen → Edit → Add Widget →
  Matchday), and the Lock Screen ones; a tick with the phone then locked shows the rest
  counting down, and "Rest’s up" at the end; a tap on each widget opens its tab.
- **Build 23, version 1.3** (2026-12-17; his ask: "an XL widget, that's the size i'll be
  using"): both widgets in the extra-large size. **Next session XL**: the session and the
  line under it, this week (Monday first: each day's lift or match, a tick on a lift done
  this week, the planned day lit, today outlined, as the Claude-app widget), and every
  lift with last time under it ("12 Dec · 30kg × 12, 10, 8", the newest of state.json's
  `review` lines, read apart from the rest so a change there can't blank the widget;
  without the lines when they don't all fit). **Last night XL**: time asleep and his
  usual, the stages over time with the hours along the bottom, each stage's share
  against his usual share, and tiles for HRV, resting and sleeping heart rate and time
  awake with his usual (the Sleep tab's: the median of up to 28 nights before, from 14).
  Neither size was seen here: each lays out side by side when the widget is much wider
  than tall, else one under the other. Check both on the Duo's inner screen. **Uploaded
  2026-12-17** on the third try: twice GitHub found no `xcode-27` Mac in 15 minutes ("The
  job was not acquired by Runner of type hosted even after multiple attempts") and
  cancelled it; a re-run (Actions → the run → Re-run failed jobs) keeps the build number.
  **On his phone 2026-12-18: no XL offered, only S, M, L.** `.systemExtraLarge` is the
  iPad's size; an iPhone never shows it.
- **Build 24, version 1.3** (2026-12-18): the iPhone's XL. iOS 27 gave the iPhone an
  extra-large widget of its own, `.systemExtraLargePortrait` (4×6, most of a Home Screen
  page; read from reports of it, not Apple's page, which this network can't reach), so
  both widgets now offer it (`Sizes.all` in `Widgets.swift`, behind iOS 27.2, the SDK the
  runner builds with) and draw their XL view for it. Upright and over 480 points tall,
  Next session goes bigger and spreads the lifts down the page; Last night's chart takes
  the height. Check: the XL in the gallery, and how both fill the page. **Uploaded
  2026-12-18**; the compile proves the SDK has the size. His word on seeing no XL in 23:
  "the xl size i'm talking about is for iphone duo specifically i believe". Reports say
  the iPad's XL shows on the Duo's inner screen in landscape, as on an iPad, and the 4×6
  on any iPhone on iOS 27; 24 offers both, so look in both orientations. **On his phone
  2026-12-18: the XL shows** (Next session: Tomorrow Upper C, football tonight, right),
  but the week was seven blank white blocks, and he sent the Claude-app widget's XL
  beside it: "the widget claude did for the first iteration xl widget on webapp, which i
  think is nicer".
- **Build 25, version 1.3** (2026-12-18): both widgets in the Claude-app widget's look,
  and the blank week fixed (How it works, "The look"). His Home Screen is the clear one,
  so the widgets draw in one colour there: the cells, chips and tiles are now
  see-through with solid text on them. Next session: the day, the session in bold, the
  match or "New loads after 10pm" with an icon, ↻; on the XL "This week" (a tick on a
  lift done, ⚽ and 7s/9s on football nights, the day he's owed lit, today outlined);
  then every lift, each with an even share of the height (up to 64 points; the type goes
  up from 44, last time shows under the name from 58). Last night: the same type, the
  usual beside bed-to-up, tiles as see-through wells, the stages in one colour by
  opacity on a clear screen (deep solid, awake faintest). Check: the week reads on the
  clear Home Screen, ↻ spins and reloads, a tap elsewhere still opens Train or Sleep. **Uploaded
  2026-12-18**, compiled first time.
- **Build 26, version 1.3** (2026-12-21): supersets (How it works). The page side went
  first and works in Safari and any build. Not compiled here (no Claude session can run
  Xcode): if the run fails, the log names the line. Check: on Upper A, Chest Fly's kind →
  Superset with… → Reverse Fly; the two sit together with the edge and SUPERSET; a tick on
  the fly's set 1 starts no rest, the reverse fly's does ("After round 1 · …"); Leave the
  superset parts them; the saved session's log entry has the `superset:` line. **Uploaded
  2026-12-21**, compiled first time.
- The workflow starts on pushes to `ios/`, on the 2nd of each month, and from Actions →
  ios → Run workflow. A change to the workflow file alone doesn't start it. Every run
  with the secrets set uploads a build; TestFlight gives it to the `Me` group by itself.
- A crash report from the phone: Settings → Privacy & Security → Analytics &
  Improvements → Analytics Data → `Matchday-<date>-<time>.ips`.

## Setup (Max)

1. **Add the workflow**: done 2026-12-16 (`.github/workflows/ios.yml`).
2. **Enrol** in the Apple Developer Program: Apple Developer app → Account → Enroll
   (individual, US$99 a year, charged in local currency). Approval can take up to 48 h.

Steps 3–6 take about 20 minutes in one sitting, once Apple has approved you. They work
in Safari on the iPhone; if a page is cramped, tap **aA** in the address bar → **Request
Desktop Website**. The friend's Mac makes steps 5 and 6 easier (copying the key file).

Keep a note (the Notes app is fine) of three IDs as you go: **Team ID**, **Key ID** and
**Issuer ID**. They are not secret on their own. The key **file** from step 5 is.

### Step 3. Register the app's ID (5 min)

This tells Apple the app exists and gives it its unique name.

1. Open https://developer.apple.com/account/resources/identifiers/list and sign in with
   the Apple ID you enrolled with.
   - If a banner asks you to review or accept an agreement, accept it first. Nothing
     else works until you do.
2. Tap the blue **+** next to "Identifiers".
3. Choose **App IDs**, then **Continue**.
4. Choose **App**, then **Continue**.
5. Fill in:
   - **Description:** `Matchday`
   - **Bundle ID:** tap **Explicit**, then type `com.maxyongg.matchday` exactly.
   - **Capabilities:** tick **HealthKit** (nothing under it). Leave the rest.
   - Made the App ID before build 8? Open it from the list instead, tick **HealthKit**,
     tap **Save**, then **Confirm**.
6. Tap **Continue**, check it says `com.maxyongg.matchday`, then tap **Register**.
7. Get your **Team ID**: open https://developer.apple.com/account, scroll down to
   **Membership details**, and note the **Team ID** (10 letters and digits, like
   `A1B2C3D4E5`).

### Step 4. Create the app in App Store Connect (5 min)

1. Open https://appstoreconnect.apple.com, sign in with the same Apple ID, and tap
   **Apps**.
2. Tap the blue **+** (top left, next to "Apps"), then **New App**.
3. Fill in the form:
   - **Platforms:** tick **iOS**.
   - **Name:** `Matchday Training`. This is the name on the App Store and in TestFlight,
     and no other app may use it. Your Home Screen still says "Matchday". If it says the
     name is taken, try `Matchday Training Log`, or add your initials.
   - **Primary Language:** English (U.K.).
   - **Bundle ID:** choose **Matchday - com.maxyongg.matchday** from the list. If it
     isn't there, step 3 didn't finish; or wait a minute and reload.
   - **SKU:** `matchday` (your own reference, never shown).
   - **User Access:** **Full Access**.
4. Tap **Create**. You land on the app's page. Leave the rest empty: TestFlight for
   yourself needs no screenshots, description or review.

### Step 5. Make an API key for GitHub (5 min)

The key lets GitHub's Mac sign the app and upload it as you.

1. In App Store Connect, tap **Users and Access** in the top menu (on a phone it may be
   behind the **☰** menu).
2. Tap the **Integrations** tab, then **App Store Connect API** in the list on the left,
   then **Team Keys**.
3. First time only: tap **Request Access**, tick the box, and tap **Submit**. As the
   account holder you get access straight away (reload if the page doesn't change).
4. Tap **Generate API Key** (or the **+**):
   - **Name:** `GitHub`
   - **Access:** **Admin**. Lower roles can't sign with Apple's cloud-managed
     certificate, and the upload would fail.
   - Tap **Generate**.
5. Copy two IDs from this page into your note:
   - **Issuer ID:** above the list of keys, a long ID with dashes. Tap **Copy** next
     to it.
   - **Key ID:** in the new key's row, 10 letters and digits.
6. Tap **Download** in the key's row, then **Download** again. The file
   `AuthKey_<Key ID>.p8` lands in the Files app → Downloads.
   - Apple lets you download it **once**. If it is lost, revoke the key on this page
     and make a new one; nothing else breaks.
   - This file is the secret: whoever has it can act on your App Store Connect
     account. It goes only into GitHub's secret form in step 6. Never put it in a chat,
     an email or a note.

### Step 6. Give GitHub the four secrets (5 min)

1. Copy the key file's text:
   - Open the **Files** app → **Downloads**. Long-press `AuthKey_….p8` → **Rename**,
     change the ending from `.p8` to `.txt`, tap **Done**, then **Use ".txt"**.
   - Tap the file to open it. Long-press the text → **Select All** → **Copy**.
   - It should start with `-----BEGIN PRIVATE KEY-----` and end with
     `-----END PRIVATE KEY-----`, with about four lines of letters in between.
   - If the iPhone won't let you select it, do this on the Mac instead: open the file in
     TextEdit, then ⌘A, ⌘C.
2. In Safari (the GitHub app can't add secrets), open
   https://github.com/maxyongg/fitness/settings/secrets/actions/new
3. Add the first secret: **Name** `ASC_KEY_P8`, paste the key text into **Secret**, tap
   **Add secret**.
4. Open the same link again for each of the other three. Type each **Name** exactly as
   below, in capitals with underscores:

| Name | Secret |
|---|---|
| `ASC_KEY_P8` | the key file's whole text, BEGIN and END lines included (done in 3) |
| `ASC_KEY_ID` | the Key ID from step 5 |
| `ASC_ISSUER_ID` | the Issuer ID from step 5 |
| `APPLE_TEAM_ID` | the Team ID from step 3 |

5. Check that https://github.com/maxyongg/fitness/settings/secrets/actions lists all four.
   GitHub never shows a value again. To fix a typo, tap the pencil next to the secret and
   paste the value again.
6. Delete the key file: Files → Downloads → delete `AuthKey_….txt`, then delete it from
   **Recently Deleted** too.

### Step 7. Build and upload (about 30 min, mostly waiting)

1. Open https://github.com/maxyongg/fitness/actions/workflows/ios.yml, tap **Run
   workflow**, leave the branch on `main`, and tap the green **Run workflow**. Or ask
   Claude to start it.
2. Wait 5–10 minutes, then tap the run:
   - **Green tick, and "Archive and upload to TestFlight" ran:** the build is with Apple.
   - **That step says "skipped":** GitHub has no `ASC_KEY_ID` secret. Check the names in
     step 6.
   - **Red cross:** tell Claude, who will read the log. The log contains no secrets.
3. Apple then processes the build for 10–30 minutes and emails you when it "has
   completed processing". It shows in App Store Connect → Apps → Matchday Training →
   **TestFlight** tab, as its version (1.1 from build 17; `MARKETING_VERSION` in
   `project.yml`) with the run's number as its build number.

### Step 8. Install it with TestFlight (5 min)

1. In App Store Connect → Apps → Matchday Training → **TestFlight** tab, tap the **+**
   next to **Internal Testing** in the list on the left.
2. Name the group `Me`, tick **Enable automatic distribution**, and tap **Create**.
3. In the new group, tap the **+** next to **Testers**, tick yourself, and tap **Add**.
4. If the build isn't in the group yet: in the group, tap the **+** next to **Builds**,
   choose the build, and tap **Add**. From now on new builds arrive by themselves.
5. On the iPhone, install **TestFlight** from the App Store and open it. It uses the
   Apple ID you're signed in with on the phone, which must be the one you enrolled with.
   **Matchday Training** is listed: tap **Install**. (Apple also emails you a link.)
6. In TestFlight → Matchday Training, turn on **Automatic Updates**, so the monthly
   builds install themselves.

### Step 9. First open (5 min)

The app has its own storage, separate from Safari and the Home Screen page, so it
starts without your token and PIN.

1. Finish any half-logged session in the old Home Screen page first. Its draft doesn't
   carry over.
2. Open **Matchday** from the Home Screen. The first open needs signal; after that it
   opens without.
3. Tap the **cog** and fill in:
   - **GitHub token:** the old page keeps its token masked, so make a new one (or paste
     the old one if you saved it). Open
     https://github.com/settings/personal-access-tokens/new and set:
     - **Token name:** `Matchday app`
     - **Expiration:** the longest it offers. Put a reminder in your calendar for that
       date.
     - **Repository access:** **Only select repositories** → `maxyongg/fitness`.
     - **Permissions** → **Repository permissions** → **Contents** → **Read and write**.
     - Tap **Generate token**, then copy it and paste it into the app.
   - **Debrief PIN:** the same PIN as now.
   - Tap **Save**.
4. Check that the Train tab shows the next session's prescription and that History
   loads. After your next session, check that the debrief appears.
5. Once it all works, remove the old Home Screen page (long-press its icon → **Delete
   Bookmark**). Later, delete its old token at
   https://github.com/settings/personal-access-tokens.

The workflow also builds on every push to `ios/` and on the 2nd of each month, because
a TestFlight build stops opening after 90 days.

**With a Mac instead** (e.g. to try a change before pushing): `brew install xcodegen`,
then in this folder `xcodegen generate && open Matchday.xcodeproj`, choose your team under
Signing & Capabilities, and Product → Archive → Distribute App.

## Next builds

**Decided 2026-12-17.** Max asked whether to rebuild the app fully native instead of the
page in a web view. His call: follow the plan below, and **the app should eventually feel
like a native iPhone app**. So native screens are the stage after the bridge, not parked.

Why not a rewrite: every page change (re-prescriptions included, from the nightly
routine) reaches the app with no build, and the page is about 4,900 lines over six tabs.
A native screen turns each change to it into push → 5–10 min build → 10–30 min Apple
processing → install, and nothing in a Claude session can run Xcode. So native code goes
where it is felt and rarely changes, and the logic stays in the page.

1. **Build 8: the bridge, HealthKit, the Keychain.** The bridge is one message handler
   (`Bridge.swift`) with small generic ops; what to do with the answers is the page's, so
   changing that needs no build:
   - `health.workouts {from, to}` → workouts as the Health export writes them (`a`,
     `stats`), so the page's `healthWorkout()` reads both alike.
   - `health.quantity {type, unit, from, to, watch}` → `[[ms, value]]`, series opened up
     (the watch stores a workout's heart rate as series). Units: count/min, ms, kcal, km,
     count.
   - `health.category {type, from, to}` → `[[start ms, end ms, value]]` (sleep).
   - `keychain.set {key, value}` for `pat` and `pin`.
   Why HealthKit first: the shortcut's automation fails most days (iOS blocks Health while
   the phone is locked), Shortcuts can't read workout records so `watch.py` has to find
   the workout in the readings (two false-positive fixes so far, 11-16 and 11-30), and the
   debrief waits on the upload. Keep the shortcut until both routes have agreed for a
   couple of weeks.
   **Risk:** the archive is ad-hoc signed and the export re-signs it in the cloud. If the
   HealthKit entitlement doesn't survive, the build still uploads green and only the
   phone shows it (no permission sheet; the page reports the error). Then check the
   uploaded build's entitlements, and ask Max to add a step to the workflow that prints
   them (`codesign -d --entitlements - <the .app in the archive>`).
2. **Native feel, first the chrome (build 11, decided 2026-12-17).** The system tab bar
   and title bars around the page, ahead of any native screen: the tab bar is what makes
   an app read as native, and this needs no change to `RX` or the nightly routine. Six
   page views, five tabs: Import is a + in the title bar that opens a sheet (his call).
   Inline titles, not large ones: a large title collapsing on scroll would change the
   page's top inset as it scrolls.
3. **Then native screens, only where the chrome still leaves one feeling webby**, starting
   with Train. Before the first one, `RX` moves out of `index.html` into a data file that
   the page, the app, `drain.py`, `represcribe.py`, `review.py`, `watch.py` and the
   nightly brief all read (the nightly routine would then edit a small JSON file).
   **Done 2026-12-17: `rx.json`.** The routine's steps were run against a copy of the repo
   before it went live (pending, prompt, edits, `finish`, its own `git add`, commit), and
   `finish` refuses an `index.html` edit, broken JSON, a changed anchor and a flat slot
   with no `call`. Its stored step 6 still says `git add index.html …`; `finish` stages
   `rx.json` itself.
   **Train: build 12** (How it works). Native layout, the page's logic: the nightly
   routine and the Worker are untouched, and `TRAIN_NATIVE` turns it off with no build.
   Next candidates, if one still feels webby once Train has been used for a while:
   History (a list, rarely changes), then Sleep. Progress (the muscle map) stays the
   page's.
4. **The rest timer: done.** On Train from build 16 (his ask, default 1:45), on the Lock
   Screen and in the Dynamic Island from build 22.
5. **Native widgets: build 22** (version 1.3). The Claude-app widget (`widget/claude/`,
   2026-12-15) still works beside them. Still parked: Control Center controls, App
   Intents (−15/+15 and Skip on the Live Activity itself would need one, run in the app)
   and a Watch app.
6. **Earmarked for a later release: the data out of public view** (discussed 2026-12-17,
   his call: "let's not do that right now but earmark it"). The repo is public, so
   `log.md`, `data/` (heart rate, sleep) and `debriefs/` are readable by anyone. The plan
   that came out of it:
   - **Make `fitness` private, and put the page and the app's code in a new public repo
     with no data** (`matchday`, say). This repo is the one to make private because its
     history holds every past log; moving files out would leave them readable in old
     commits. Private repos cost nothing; what would cost is hosting Pages from a private
     repo (a paid plan, and the site would still be public, data included) and the Mac
     builds on a private repo's Actions allowance (17 builds on 2026-12-17 alone; once
     it runs out every job on the repo stops, Drain inbox and Watch upload included). The
     data jobs themselves used about 100 Linux minutes a month (measured 2026-12-17).
   - The data, docs, scripts, the nightly re-prescription and Claude sessions stay here,
     unchanged. The page moves to `maxyongg.github.io/matchday/`: one build for
     `Page.address`; the token, PIN, drafts and rest setting carry over (same origin).
     The page reads `rx.json` through the token like the other files.
   - His part: create the repo, copy in `ios.yml` (Claude can't touch `.github/`),
     re-add the four App Store secrets, turn on Pages. Order: new site and build first,
     installed, then `fitness` private, or the app goes dark in between.
   - The Claude-app widget reads `state.json` with no login and would go blank: native
     widgets (5) would replace it, which moves them up. A token made for public repos
     only would need replacing.
   - **Not this:** the phone or iCloud holding the data. The trainer is Claude reading
     the repo (these sessions, the nightly re-prescription); with the data on the phone,
     either a copy goes back to a repo anyway or the programming moves into the app
     (`review.py`, `represcribe.py`, the picker, the routine rewritten). That only pays
     if others are to use the app, which is a much larger project (a plan built per
     person, programming per person, someone paying for each person's AI use, sign-in,
     App Review with HealthKit), undecided. Apple's rule 5.1.3(ii) (no personal health
     information in iCloud) matters there, not on TestFlight.

A commit that only changes docs under `ios/` should carry `[skip ci]`; otherwise the
push builds and uploads a TestFlight build.
