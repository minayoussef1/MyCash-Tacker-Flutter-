# CHANGELOG

## 557 - the accounts live inside the blue card, and home is three blocks

- The standalone accounts card is gone from home. Its wallets now sit inside
  the blue balance card: a small «حساباتك» chevron under the figure, and when
  it opens the card grows to show a share bar across its width and one row per
  wallet. Collapsed by default, and the open state lives in memory for the
  session only, so the app always starts closed.
- The share bar is proportions and nothing else: each wallet's slice of the
  card width, in that wallet's own system colour. No number is printed on it
  or beside it, and the total is still written once, in «رصيد النهارده» in the
  stat strip at the bottom of the same card.
- New `lib/ui/blue_accounts.dart` holds the fold, the bar and the rows. The
  card itself does not change shape while it grows: same corner constant, same
  single shadow, and the card's own gradients fill the new area because they
  are painted by `Positioned.fill` inside the card's stack. Height and chevron
  animate together at 300ms easeInOut.
- The chevron announces itself as a button with its expanded state, and each
  row reads its name then its amount. A row opens the whole wallets screen;
  there is no per-wallet screen to open.
- The forecast and the tip of the day become one card with two tabs,
  «توقع نهاية الشهر» and «نصيحة اليوم», in `lib/ui/forecast_tip_card.dart`. The
  chosen tab is remembered for the session only, and the default is the
  forecast when it has something to say, otherwise the tip.
- `showForecast` in appearance settings stops being a switch nothing reads: it
  now removes the forecast tab, and a new «نصيحة اليوم» switch does the same for
  the tip. Both off, or the tip switch off with no forecast to show, and the
  card is not there at all. One tab left, and the card renders as the plain
  single card with no segmented control.
- The source suggestion row that used to sit at the end of the accounts card
  moved to the bell sheet instead of disappearing with the card.

## 556 - the tip of the day comes back as a card at the end of home

- `getTip` in `lib/core/logic/home_logic.dart` was still there with its whole
  rotation and every string in four languages, but nothing called it since the
  old section was removed. The home now calls it with the values it already
  computes and renders the result as the last block, after the transactions
  card.
- New `lib/ui/tip_card.dart`: icon and «نصيحة اليوم» on one line with the icon
  in a 32 tinted square at the trailing edge, the tip underneath at reading
  weight across the card. No chevron, no header, no button.
- The card takes its surface, corner and shadow from `homeCardDeco` in
  `home_skin.dart`, which the transactions card now uses too. That decoration
  was copied inside `today_actions.dart` before; there is one place for it now,
  so a second card shape cannot drift in.
- The icon square is coloured by the tip's own branch: `Tip` carries a `kind`
  (`start`, `income`, `budget`, `bill`, `habit`, `debts`, `tithe`) set where the
  tip is chosen, and `tipTint` maps it to one of Apple's system colours as a
  quiet tint over the card surface, stronger in dark so it stays visible.
- An empty tip renders nothing at all: no empty card.

## 555 - alerts live in the bell, and the home has nothing between the cards

- The renewal section leaves the home completely: no header, no card, no line.
  `RenewSoon` stays in the tree (nothing is deleted) but nothing mounts it.
- The bank message card leaves the home feed too. A bank message now opens as a
  sheet when the app starts, only while it is still unconfirmed, with the three
  decisions it used to carry: confirm, edit, ignore. Closing that sheet by any
  route records that it was shown for that message and never removes the
  message: only a completed confirm or edit takes it out.
- The bell is one list with one row shape, sorted by time: near renewals (three
  days, the same window the home section used), bank messages waiting for a
  decision, and the reminders that were already there. Tapping a renewal opens
  the plan screen, a bank message opens the bank messages screen, and the rest
  route as they did.
- The × removes a row: a renewal records its snooze for this cycle, a bank
  message is dismissed and marked seen, anything else is marked done by key.
- The badge counts the rows of that list, so the number is the list.
- The sheet surface is an inset grouped list now: light grouped grey behind
  white rows with hairline separators, the opposite of the grey rows on a white
  sheet it had.

## 554 - the app follows the screen's own refresh rate

- Nothing in the app was asking Android for a refresh rate, so the window
  stayed on the mode it started in and he had to force 120 from system settings
  before it felt usable.
- The app now reads the refresh rate of the display's **current** mode and asks
  for exactly that one. Nothing is forced: phone at 60 means the app at 60,
  phone at 120 means the app at 120. A faster mode is never requested, even
  when one exists at the same resolution.
- New `native/display/DisplayBridge.kt` + `native/display/install.py`, the same
  shape as the other `native/*` bridges. The channel reports the display's
  modes, and applies the rate through `Surface.setFrameRate(rate,
  FRAME_RATE_COMPATIBILITY_FIXED_SOURCE)` on the view's surface when it can be
  reached, falling back to `preferredDisplayModeId` for the mode that matches
  both the current resolution and the current refresh rate. A build without the
  bridge, an old API level, or a refusal leaves the app exactly as it is today.
- The choice is made in one tested place, `lib/core/perf/display_mode.dart`:
  same physical width and height as the current mode, same refresh rate, no
  nearest-match guessing. When the current rate cannot be read, nothing is
  requested at all.
- Re-applied at start, on every resume, and on a configuration change, so
  changing the phone's setting while the app is open is followed instead of
  being ignored.
- The perf rig now stamps each frame with its own
  `timestampInMicroseconds(FramePhase.vsyncStart)` instead of the time the
  timing batch arrived, which gave every frame in a batch the same timestamp.
  `fps`, `stillPct`, `p50` and `p90` keep their names and meaning; only the
  per-frame spacing got real.
- The renderer is untouched: no Impeller change in this phase.

## 553 - one gate for the voice reply, on both voice paths

- `saySaved(context, ref, items)` in `lib/ui/tx_actions.dart` is the only place
  that decides whether the app speaks after a save: it reads `rest['ttsOn']`
  itself, so no caller decides and no screen can forget the switch.
- Both voice save points call it: the home voice card (`voice_card._done`,
  which saved silently in 552) and `AddScreen(voice: true)` (`_saveNow`).
  Manual saves, quick add, duplicate, transfer, recurring entries and bank
  messages stay silent, and a test asserts each of those.
- A source guard reads the files: every voice save point must call `saySaved`,
  and any file that turns voice items into transactions must speak. A new voice
  path added later fails the test instead of failing quietly in his hand.
- When the switch is on and the engine cannot speak, both paths show «الصوت مش
  متاح» with the reason; the card shows it before it closes, the form after it
  closes.

## 552 - the voice reply comes back, and the blur slider is heard

- The spoken confirmation returns. After a successful save on the voice path
  (`AddScreen(voice: true)`, the flow that replaced `voice_sheet.dart` in 441)
  the app reads `rest['ttsOn']` and, when it is true, speaks the saved entry
  through the existing `Tts.speakAndWait(ttsReply(...))`: «تمام، سجلت ١٠٠٠ ج.م
  سلفة لمندي». Off means silence, with no channel call at all.
- If the switch is on and the engine cannot speak, the save shows «الصوت مش
  متاح» with the reason that already existed (`tts_why` + `tts_r_*`) instead of
  failing quietly. The old result keys `tts_spoke` / `tts_no` have a use again.
- `Tts.replyIfOn` holds the gate in one place: off, no call; on and ready,
  speak; on and not ready, the line.
- «قوة التمويه» reaches two places that hardcoded it: the navigation bar
  (26) and the log's scroll shade (12) now multiply by `blurScale`. The third
  site already used `blurScale` through its own `amt`, so it is unchanged. The
  blur on/off switch is untouched, and the default strength is 1.0, so nothing
  moves until someone picks «خفيف».

## 551 - the dismissal closes in place

- The fly-to-bell is gone. Swiping the renewal section away now closes it where
  it stands: the header fades out in the first 120ms (easeOut), the card shrinks
  to 0.92 around its own centre while it fades over 200ms
  (Cubic(0.4, 0.0, 0.2, 1)), and the section's height closes from 140ms to
  260ms (easeOutCubic) so what is below settles up into the gap. Nothing crosses
  the screen and the card never leaves its own bounds.
- The bell swings 6 degrees and back over 240ms (easeInOut), the badge scales
  0.6 to 1.15 to 1 over 300ms on Cubic(0.2, 1.6, 0.35, 1), and the count rolls
  180ms on the existing DigitRoll. The reminder logic is untouched: when the
  bell already counted the renewal, the bell and the badge still move and the
  number stays where it is.
- DigitRoll takes an optional roll duration; every amount in the app keeps 260ms.
- The overlay travel path, its entry, its timers and the anchor measuring are
  all removed with the motion they served.

## 550 - the renewal section

- The renewal card is an inset grouped section now: a quiet «الجاي قريب» header
  (13, w600, muted, 6pt under it, a little more air above it) over one white
  card, the same surface, radius and shadow as «حساباتك» under it.
- The row carries a 30pt bell tile, the name at 16 w600, the date at 12 w500
  muted, the amount at 16 w600 in the primary text colour and a 13pt chevron.
  The amount is no longer 20 w700 and no longer red: a scheduled renewal is not
  a loss, and 250 should not out-shout a 44,000 balance.
- More than one renewal is a row each, separated by the same hairline as the
  wallet rows, nearest first. The whole card opens the plan screen.
- Swiping the section away flies it into the bell: 360ms on
  Cubic(0.35, 0.0, 0.85, 0.35), the shrink done in the first 30%, the header
  gone by 40%, the card fading over the last 40%, and a 220ms easeOutBack pulse
  on the bell from 300ms.
- The dismissed renewal becomes a real unread reminder: it enters the bell's
  list with the renewal date in its line, the badge counts it, and «تم» clears
  it. The badge number changes at the peak of the pulse, not before.
- The home is 6pt longer than 549 with one renewal (the header line and its
  6pt gap, less the 12pt gap the old card needed).

## 549 - the source suggestion moves into the accounts card

- The "this number sends you money messages" card left the home feed. Nothing
  sits between the balance card and «حساباتك» now except the renewal card.
- The question is a single row at the end of the accounts card instead: the
  sender, a 30pt tile, a 13pt chevron, 44pt tall, hairline above it at the same
  insets as the wallet rows. It exists only while a detected sender is not
  registered yet.
- Tapping the row opens the app's own sheet with the full explanation,
  «أضفه كمصدر» and «تجاهل», at the same metrics as the app's other sheets.
- «تجاهل» now records the sender in a skip list, so a later message from that
  number never asks again; before, ignoring only removed the current entry.
- The renewal card keeps its styling; only the 12pt gap above it stays.
- VoiceOver: the row reads as one button with the sender and a hint, and both
  sheet buttons carry their own labels.
## 548 - the debts cell

- The balance card's third cell now shows the debts net (owed to you minus
  what you owe) instead of the month budget: red FFFF7B72 when you owe more,
  green 4BE07A when you are owed more, the ordinary cell colour at zero.
- The sign carries an LRM so it sits on the left of the number in Arabic
  ("-700 ج.م", "+4,200 ج.م").
- Tapping the cell opens the debts screen, which until now had no entry
  point anywhere in the app. The month plan keeps its way in through the
  wallet illustration.
- The month-income field is gone with the cell it fed; month-spent stays.
  Two tests moved to the new cell, and a new test covers the net and the
  sign.
## 547 - the two gradients that were still live

- The home background gradient and the balance card's four gradients now draw
  through a painter that keeps one shader per size instead of letting
  DecoratedBox rebuild the shader on every paint. Same shader, same rect:
  a home still before and after is pixel-identical (0 differing pixels).
- The new painter counts its own paints; on a scroll the background gradient
  paints exactly once (before=1, after=1), so the layer is not being
  invalidated frame by frame.
- The measurement switch now also covers the card's gradients.

## 546 - the timing ladder, one step faster

- press 120 -> 90, state 180 -> 160, appear 220 -> 200, big 500 -> 340,
  num 700 -> 400 (Mina's call, Dec 24).
- Dock: capsule lift release 400 -> 260, and the tab spring goes from
  omega = 2pi/0.4 to 2pi/0.3 (stiffer, settles near 300ms) with the same
  damping ratio.
- Because sheets use Mot.big, every sheet now opens in 340ms instead of 500
  (inside the 320-350 target); transfer, wallets-enter, row-flash and
  onboarding animations shorten with it.
- Unchanged: Mot.move 300, stack sheet 280, voice card 240, carousel 2400,
  refresh spinner 350. Blur, glass, shadows and colours untouched.
- motion_402's counter range moves to 350-450 with the decision recorded in
  the test.
## 545 - gradients without rebuilding their shaders

- The three home glows build their shader and Paint once per size instead of
  on every paint.
- The wallet illustration is recorded into a Picture once and replayed; its
  eight gradient shaders and path building no longer run per paint.
- Both changes replay the same drawing commands on the same surface, so a
  home still at a fixed scroll offset before and after is pixel-identical
  (0 differing pixels).
- Pre-rendering the gradients into a ui.Image was tried and rejected for now:
  Skia dithers gradients, so the baked image differs from the live shader by
  up to 20/255 on 638k pixels. It is the only way to make radial gradients
  truly free, and it needs a decision.
## 544 - isolation switches instead of guesses

- Three measurement-only switches in the card, all off by default so the
  build looks exactly like 543 (a home still before and after is
  pixel-identical): no shadows, no gradients, no home content.
- They flip while recording, so four readings fit in one session.
- A builds-per-frame figure for the home tab joins frames/s, still % and p50.
- The switches and the counter are temporary; they come out once the number
  names the cause.
## 543 - the home background stops being repainted on every scroll frame

- The home backdrop (a full-screen gradient plus three blurred glow circles,
  `MaskFilter.blur` 40) shared a layer with the scrolling viewport, so it was
  painted again on every scroll frame. It now sits behind a RepaintBoundary
  and is cached: scrolling only moves the layer.
- Same for the bottom fade above the list, the composer, and the dock bar.
- Nothing was redrawn differently: a still of the home tab at a fixed scroll
  offset before and after is pixel-identical (0 differing pixels, max channel
  delta 0).
- No file removed, no layout or colour touched.
## 542 - the home tab no longer disappears from the card

- The per-screen and per-navigation numbers were read out of the 600-frame
  ring buffer, so the screen measured first was evicted before the user
  pressed stop: Home vanished from the card while Reports, Log and Settings
  stayed. They are now accumulated over the whole run; the ring buffer only
  feeds the live chip.
- frames/s, still % and p50 are whole-session too.
- No visual change and no other behaviour touched.
## 541 - measuring the blur instead of guessing

- The card now answers the question the numbers asked: `frames/s` and
  `still %` (share of 100ms windows with no frame at all) next to p50. High
  still means nothing is drawing while the app stands idle; zero still means
  something is looping.
- Glass has three states instead of on/off: full (exactly 540), lighter
  (8/14 of the radius, so the dock goes 3.5 to 2 and the back bar 14 to 8),
  and off (no filter at all, the solid path). Default is full, so nothing
  looks different unless the switch is touched. It changes live, so three
  measurements fit in one session.
- `FrameRec` timing: the recorder keeps each frame's offset in ms, which is
  where frames/s and still % come from.
- No other file changed; no deletions.
## 540 - a silent frame recorder

- The readout is silent now: a ring buffer keeps the last 600 frames (build
  and raster) without drawing anything while it records. Nothing on screen
  changes, so the tool adds no cost to what it measures.
- Settings, About: one card with a single button, «ابدأ قياس» / «وقف». After
  you stop it shows the worst frame, p90 and p50 per screen, and the same for
  each tab transition, so «open Settings, go back, open it again» answers by
  itself.
- Each frame is tagged with the screen it happened on, and the 900ms after a
  tab change is tagged as that navigation, so a transition's worst frame is
  attributed to the transition, not to the screen it landed on.
- The live chip (534/539) is still there as a second option in the same card,
  off by default.
- New file: `lib/ui/perf_report_card.dart`; `frame_stats.dart` became the
  recorder.

## 539 - the frame readout no longer measures itself

- The readout moved out of the shell's Stack into its own OverlayEntry,
  wrapped in a RepaintBoundary. Before, every number change dirtied the
  layer holding the whole screen, so the tool was adding the cost it was
  reporting.
- The numbers update four times a second (a 250ms window average) instead
  of on every frame, and the peak is still the worst single frame in that
  window.
- Nothing else changed: same chip, same place above the dock, same toggle.

## 534 - frame time readout

- الضبط ← عن التطبيق has a toggle, «قارئ زمن الفريم», next to the glass
  condition card. It turns on a two-line readout in the shell showing the
  last frame's build and raster milliseconds and the peak since it was
  turned on.
- The numbers come from `SchedulerBinding.addTimingsCallback`, so they work
  in the build Mina installs: `showPerformanceOverlay` is a no-op in release.
  New files: `lib/core/perf/frame_stats.dart`, `lib/ui/perf_hud.dart`.

## 533 - dock glass, and content that dissolves before it

- Content approaching the dock fades out over the 24pt above the bar's top
  edge on every screen the dock sits over, so nothing is cut on the bar's
  edge. The 28pt below the bar is covered the same way.
- The dock is glass in every state: 40% white with a 7pt backdrop blur, 66%
  without blur on low-performance devices, and still glass when the blur
  switch is off instead of falling back to a solid 86% surface.
- `test/dock_glass_531_test.dart`, `test/dock_231_487_test.dart`,
  `test/dock_338_test.dart` and `test/dock_rules_493_test.dart` were updated
  from the 531 contract ("blur off means a solid surface") to this one.

## 532 - the composer band

- The white band that sat above the composer capsule is gone. The
  transactions card's own surface reaches the composer's edge, and with no
  card above it there is nothing to draw.
- The divider between rows moved down 12pt so it falls under the composer's
  edge; the last visible row keeps 16pt of card under it, like the wallet
  rows.

## 529 - iOS conformance pass, and the hardening audit

1. Grouped sheet surface everywhere: `showAppSheet` paints the iOS grouped
   background (#F2F2F7 light, black dark) with white cards on top, and a field
   inside a grouped sheet takes its surface from the sheet (`AppScope.form`),
   so no sheet carries a second copy of that rule.
2. Rows: the filter sheet's local row lost its split flex (`Spacer` plus
   `Flexible` were sharing the free space, which floated the value and the
   chevron mid-row); picker chevrons are the directional chevron everywhere
   instead of a down caret.
3. The account sheet is one card with hairline separators, a sheet nav bar
   instead of a big blue button, a red delete row, no clear button on the
   balance field, and provider and brand as rows instead of chips.
4. Reports: both groupings that used the interactive donut now render one
   stacked bar at full card width with a legend of dot, name, percentage and
   value below it; tapping a segment or a row selects it.
5. Data: the transfer screen is gone (backup and export live in the backup
   screen), and the wallet-to-account rename ran across 63 Arabic strings with
   the agreement fixed on the ones that referred to the old feminine noun.
6. Home: the subscription alert is wired behind `hw.subs`, off by default; it
   had a widget and a toggle but was never on Home. `daysTo` now parses an ISO
   date that carries a time, which used to read the day as 1 and report a
   renewal due tomorrow as overdue.
7. Hardening audit: batch 1 (visible save failures, corrupt file never opens as
   an empty app, flush on pause, one undo stack, restore preview) and batch 2
   (launch, lazy lists, retry, empty states) were already satisfied in the
   tree; the evidence table went to the parent. The 80 helper scripts that had
   accumulated in the repository root are removed from the tree.

## 378 - Large text: the sweep, the hero card, and the eye at 44

1. Swept every screen at text 1.0/1.3/2.0 and display zoom 100/115/130 before
   changing anything. Six screens overflowed, everything else was clean. The
   full table went to the parent first, including the note that the app clamps
   display zoom to 0.85-1.15 and text to 1.40, so the 130 column is a stress
   test and text 2.0 is only reachable through the system text size.
2. profiles was the worst of them and the only one broken at default settings:
   21px at text 1.0 and zoom 100, up to 421px at text 2.0. Two Rows holding
   text with no flex policy. They are Wraps now, so the second group drops to
   its own line instead of being clipped, and the layout at default is
   unchanged. All nine configs clean.
3. The home hero card no longer has a fixed height. The mock ratio (2.25:1)
   is a floor, not a cap: the card is 162pt at default exactly as before, and
   grows with its content when the text needs more room (164.5pt at display
   zoom 115 instead of overflowing 8.5px). The single-card carousel wrapper is
   gone from the hero (it held one card and its tap-to-cycle did nothing).
4. The eye is 44x44 now, as promised when the card lost its fixed height. Its
   test changed from asserting 28 to asserting 44.
5. The wallets total row lets the number shrink instead of pushing the
   currency out of the row: found by the new Row-flex audit with a 1.33M
   total at text 1.3 and zoom 115, where the row had exactly 0px to spare.
6. A permanent gate: test/large_text_gate_378_test.dart runs every screen at
   text 1.3 and zoom 115 (the numbers the app can actually reach) with a long
   merchant name and a 1,234,567.89 amount, and fails on any overflow. It also
   fails when a Row with two or more Texts has no flex policy and under 4px of
   slack. The wider 9-config sweep stays as a manual report
   (test/large_text_sweep_report.dart), not a gate.

## 377 - Touch targets, and the audit that was not looking at the tabs

1. The semantics audit covered 26 sub-screens and never the five tabs, so
   "160 nodes, all named" was true of the sub-screens only. The audit now runs
   on 31 screens, and the five tabs are in it for every future build.
2. On the tabs it immediately found what it had been missing: the home
   show/hide eye (28x28, no name), the two week-card chevrons in the log
   (29x29, no names), and later the reports month chevrons and the wallets
   back row. All are named now. The eye's name follows its state: «إخفاء
   الأرقام» when the amounts show, «إظهار الأرقام» when they are hidden.
3. Touch targets measured, not assumed: 31 screens, 200 tappable nodes, and
   every one under 44pt on its short axis listed with its rect. The instrument
   reads the semantics rect, which is the area the OS gives the finger.
4. Raised to 44: the appearance theme segmented control (32pt paint, 44pt
   target, the iOS size), the reports period chips, the log filter chips, the
   log search bar, the settings search field, the log month pill, and every
   chip in the shared Seg control.
5. The wallets header back was a bare CupertinoButton making a 365x44 unnamed
   node around a named one; it is the app's IosBackButton now, one node, 44x44,
   named «رجوع».
6. The reports period capsule is one announcement: its inner nodes are
   excluded, and the month chevrons are named «السابق» and «التالي».
7. Not fixed, and documented in code with the reason: the home hero card has a
   fixed height, so a 44pt eye overflows it by 2.5px at 115% display zoom. The
   eye stays 28x28 with its name until that card stops having a fixed height.
   The week-card chevrons stay 29x29 because the row above the day strip is 29
   tall and growing it moves the strip.
8. The log header grew (search bar 38 to 44, filter strip 30 to 46), so the
   report-to-log test now scrolls before it looks for the rows it asserts on,
   and scrolls back before tapping the filter chips. The behaviour it checks is
   unchanged; only the position of the rows moved.

## 376 - Empty states: what the app says before it has anything to say

1. WALLETS was a bug, not a copy problem: the empty state said "add your first
   wallet from below" and the add row was not built in that state, because
   _actions only renders when the wallet list is not empty. Anyone who deleted
   their last wallet had no way to make another. The empty card now carries the
   action itself, and the copy is «مفيش محافظ لسه» / «محفظة واحدة كفاية
   للبداية — كاش أو بنك أو فودافون كاش» / «ضيف محفظة».
2. PLAN, no bills: «مفيش فواتير ولا مصاريف متكررة» with «ضيف أول واحدة،
   والتطبيق يفكّرك قبل ميعادها» and an action that opens the plan form.
3. DEBTS, nothing open: «مفيش ديون ولا سلف مفتوحة» with a sub that says what
   to do with the screen. No action, because the action does not belong here.
4. SMS, no messages: «مفيش رسايل لسه» with «أول ما توصلك رسالة من البنك
   هتلاقيها هنا، والتطبيق هيسألك دي كانت إيه». The card already existed; only
   the words changed.
5. REPORTS, a period with no movements: both sentences stay, the export
   control is gone in that state instead of producing an empty PDF, and the
   action is recording a transaction.
6. HOME, an account with no transactions at all: the greeting, the balance,
   and «لسه مفيش عمليات، دوس + وسجّل أول واحدة». The month blocks, the upcoming
   and forecast numbers, the debts row, the week summary and the spent footer
   are all absent until there is one transaction. They come back on the first
   one.
7. One component, one shape: every state above uses the existing EmptyState
   (icon, title, sub, optional action), the same one the wallets card already
   used, so the set reads as one app.
8. The new strings are in Arabic and English, the two languages the app offers
   (Tr.langs). The other five maps exist but are about 16% complete and cannot
   be selected, so they were left alone rather than half-filled.

## 375 - Scroll physics: iOS behaviour, in one place

1. One shared configuration, IosScrollBehavior in main.dart: bouncing at both
   edges, no glow and no stretch on either platform. The missing piece was the
   AlwaysScrollable parent: without it a screen whose content fits does not
   accept a drag at all, so short lists could not be pulled and never bounced.
   Home and log carried their own copy of the same physics; they now inherit it,
   so the behaviour is defined once.
2. Measured, not asserted. A pinned nav bar stays at 0.0 with the same height
   under a 120 pull and the list reaches -60 and returns. A screen with
   maxScrollExtent 0 pulls to -60. A horizontal strip inside a vertical list
   takes the sideways drag and leaves the list at 0, and the vertical drag moves
   the list and leaves the strip alone. The keyboard opening with the list at
   125 leaves it at 125.
3. Sheet versus list, which used to be wrong: the sheet now claims a downward
   drag when the inner list is at its top, and the list keeps every other drag.
   A private physics locks only the sheet list's top edge and reports the excess
   as overscroll; the sheet turns that into its own movement, so the list stays
   at 0 and the content does not move twice. The bottom edge still bounces. A
   horizontal strip inside a sheet never drags the sheet, and a sheet dismissed
   mid-drag does not throw.
4. The sheet body's padding stays outside its scroll view, as it was. Moving it
   inside would have made the padding scroll with the content, which is a pixel
   change, and this build changes no pixels.
5. Status bar tap to scroll to top is deliberately not built: on Android that
   strip belongs to the system. Re-tapping the active tab stays as the app's
   half of the gesture.

## 374 - The delivery build: every control named, and the audit measured right

1. The three unnamed controls on the appearance screen are the three home-style
   previews. Each preview is now one node that announces what it is and whether
   it is the current style: «شكل الرئيسية: هادي ومجمّع، ١ من ٣». Its inner tiles
   are excluded, so a preview is one stop instead of a puzzle.
2. The two colour slots inside the two-colour mix card announce themselves:
   «اللون الأول» and «اللون التاني», with the selected one marked. The mix row
   (label plus switch) is one node, which also names the switch that was the
   unnamed 327x38 node.
3. The profiles screen: the pencil says «إعادة التسمية» and the bin says
   «حذف <name>», so a member card is not two anonymous buttons.
4. card_colour was not a grid bug. The sixteen tiles already run right to left:
   the default tile is the rightmost of the first row, then 1, 2, 3 to its
   left. The audit was the thing that was wrong: its harness pumped the screen
   inside a MaterialApp with no locale, so the semantics root was LTR and
   Flutter's own default-order sort read the Wrap left to right. The harness
   now sets the app's real locale (ar), the way main.dart does.
5. That correction exposed a real defect it had been hiding: with the app's
   real direction the back button was the LAST stop on every screen, not the
   first. Its OrdinalSortKey(0) never applied because its sibling (the content
   sliver) had no key, so the geometric sort decided, and in RTL Flutter's knot
   sort puts the content before the pinned header. The nav bar is now one
   semantics node carrying the same sort key, so the bar comes first in either
   direction. Measured: back is stop 0 on all 25 screens that have one.
6. The two home metrics that speak their value now say the currency with it:
   «12,500 جنيه مصري» instead of a bare number, in the app's current language.
7. Audit after all of the above: 26 screens, 160 tappable nodes, 160 named, 0
   unnamed, back first on all 25, no invisible nodes except the known salary
   semantics rect (0x31) that the parent settled as a pre-merge artifact.

## 373 - The last labels, traced one by one

1. IosSwitch takes a label, so a switch is never announced without the thing it
   turns on. Labelled: the mobile-data backup switch (backup hub), the
   notification capture switch and every per-app switch (notifications), the
   salary switch, the glass-dock and no-animation switches (appearance).
2. The delete button on each SMS source is a named button: «حذف <source>».
3. Still unnamed and named here so they are not forgotten: 3 nodes on the
   appearance screen, 2 on the colours screen (inside the two-colour mix card),
   1 on the profiles screen. The audit's widget trace is inconclusive for these
   because the hit test at their reported position lands on the nav bar surface
   above them, so their position in the audit is wrong, not their existence.
4. The audit itself was corrected: it now walks the semantics tree in
   accessibility traversal order (debugListChildrenInOrder) instead of raw
   child order, which is what produced the wrong "back button is last" reading
   in the previous run. With the corrected walk the back button is the first
   stop on all 25 screens that have one.

## 372 - Colour names, spoken amounts, and two more audits

1. 36 accent names, Arabic and English, keyed by the existing slug
   (kAccNames). A swatch is announced as its name plus its place: «أزرق، ١ من
   ٣٦». The six swatches inside the accent row say «١ من ٦» because that is the
   group they are in. The card colour tiles have no names in the app, so they
   announce their place: «لون الكارت، ٣ من ١٥»، and the default one says
   «الافتراضي».
2. spokenAmount in lib/core/util/spoken.dart: Latin digits, no thousands
   separator, decimal point only when there is a fraction, then the currency's
   spoken name - «1250 جنيه مصري». The OS turns that into words in whatever
   language it is in. The visible string is untouched.
   Wired into the transaction row (with the currency name) and the two home
   metric tiles (digits only: those builders do not receive the currency yet).
3. Segment items are labelled with their own text and selected state.
4. The audit now also measures focus order (tree order against paint order),
   reachable-but-invisible nodes (zero-size or under 2pt), and counts
   GestureDetectors against tap nodes per screen.

## 371 - Accessibility pass, first batch

1. New `test/semantics_audit_371_test.dart`: walks the semantics tree of every
   sub-screen and prints, per screen, how many tap targets exist, how many have
   a name, and every unnamed one with its size. The numbers in the report come
   from this, not from reading code.
2. A tappable row is now one accessibility node: `PressHighlight` merges its
   subtree, so the title, the subtitle and the value read as one element and
   the chevron is excluded from semantics entirely.
3. Switch rows are one node too (`_switchRow`), so a switch is never announced
   without the name of the thing it turns on.
4. The back button has a name: «رجوع» / "Back", button role.
5. The nav bar title is a heading in both states (large and compact), so a
   screen reader can jump to it and VoiceOver announces "heading".
6. Still unnamed and left for the next batch: the accent swatches (20 on the
   colours screen, 15 on the card colour screen). The app has no names for its
   24 accents in any locale, and inventing Arabic colour names is a product
   decision, not a fix.

## 370 - The bar is a material again, and the password is shown once

1. The bar surface is back to the iOS material values: 86% light, 80% dark
   (was 98/92), with the blur at sigma 26. On a phone the content passing under
   the bar is blurred and shows through, which is what iOS does. The harness
   cannot render BackdropFilter, so a still from here shows a semi-transparent
   surface with no blur under it: that is the harness, not the build.
2. No golden asserts the bar any more. The notifications golden is captured
   through a test-only crop that cuts the top 155pt (safe area 59 + compact 44
   + large title 52), so both goldens now start below the bar and are 393x623
   instead of 393x450. The drag in those tests moved up into the visible part.
3. The Drive backup password is shown once, with a copy action and a required
   acknowledgement that it was saved outside the phone, before the first
   backup runs - on the manual path and on the auto-backup path. The dialog
   cannot be dismissed from outside and has no skip: its only button stays
   disabled until the box is ticked.
4. The copy that said the password lives on this device now says what is true:
   the backup lives in Drive and outlives the phone, and the password is the
   one thing that does not.
5. The transfer screen footer (bk_howto) now says the menu is inside the old
   app: open the old app, then in it go to Settings, then Transfer between
   devices, then "Show and copy my data". Same in Arabic. Those are the only
   two locales that define the string; the other five fall back to English.

## 369 - The bar on the other 26 screens

1. `IosNavPage` is the one shared body for every sub-screen: a `CustomScrollView`
   with the pinned `IosNavBar` sliver and one padded sliver list. The 26 screens
   that used to open with `IosSubHeader` now use it, and so does the
   notifications screen, so the bar is written once instead of 27 times.
2. The `SafeArea` wrapper is gone from those bodies. The bar takes the top
   inset from `MediaQuery` itself, and `IosNavPage` adds the bottom inset to the
   scroll padding, so the list runs to the screen edge and its last row can
   clear the home indicator - the way an iOS list behaves.
3. Same geometry everywhere, measured per screen by the new test
   `test/nav_bar_batch_369_test.dart`: minExtent = safeTop + 44 (103 at a 59pt
   inset), maxExtent = safeTop + 44 + 52 (155), the surface is flush with the
   top edge at 0, and the compact title sits in the middle. 27 screens, 27
   passing checks, no drift between screens.
4. Screens that put a grey line under the title (appearance, colours) keep it:
   the title moved to the bar, the line stayed as the first row of content.
5. `IosSubHeader` stays for the three places that use it as a section header
   inside a list (crash log entries, the app picker, the environment card).
6. The screen behind `set_transfer` is now called «نقل البيانات من النسخة
   القديمة» / "Move data from the old version" in all seven locales, in the
   settings row and in its own header. It is the old-app migration screen
   (`TransferScreen`: copy as JSON, restore from text, Excel export), so the
   name now says where the data comes from. `bk_file_err` points at the new
   name; `bk_howto` and `help_q3` keep «التحويل بين الأجهزة» because they
   describe the old app's menu. The comment on the profile backup row no
   longer claims backup lives in one place: the Drive hub and this migration
   door do different jobs.
7. New `test/drive_roundtrip_369_test.dart`: the Drive payload path end to end
   (exportFull -> encryptText -> decryptText -> parseFull -> restoreData) with
   a populated state, asserting transactions, wallets, categories, bills,
   budgets, recurring, subscriptions, goals, currency and language come back,
   and that a wrong password or a truncated payload leaves the existing data
   untouched. The http/GoogleSignIn layer is not in the test.

## 368 - The navigation bar holds up without its blur

1. The bar's surface is no longer a faint tint over a BackdropFilter. It is the
   page surface at 98% (92% dark), ramped in over the first third of the
   collapse, with the blur still underneath. In the harness the blur produced
   no smear at all: at 86% the content behind stayed sharp and readable, which
   is exactly the "blur unavailable" case, and it is now covered by the surface
   alone.
2. Measured on the scrolled state: the band between the compact title and the
   hairline has no dark pixel; the first content pixel is below the bar, which
   is content passing under and being clipped by the bar edge.
3. Compact bar height is 44pt on top of the safe area, unchanged:
   minExtent = safeTop + 44, maxExtent = safeTop + 44 + 52 (large title).
   Printed by the test and asserted, so a later change cannot drift silently.

## 367 - A real navigation bar on the notifications screen

1. New shared widget `lib/ui/ios_nav_bar.dart`: a pinned sliver bar with the
   large title at rest, collapsing into the compact centred title as the
   content scrolls, over a blurred surface with a hairline bottom border. It
   reads the safe-area top itself and mirrors for RTL, so the back chevron sits
   on the leading edge and the title stays centred.
2. The fade windows do not overlap: the large title is gone by 70% of the
   collapse and the compact title starts after 62%, so there is no moment with
   both visible.
3. Applied to NotifDataScreen only (settings_screen.dart). Its ListView became
   a CustomScrollView: `IosNavBar` then one SliverPadding + SliverList with the
   same children and the same paddings, minus the old IosSubHeader row. The
   screen's scroll-to-section on open still works.
4. Tests: `test/ios_nav_bar_367_test.dart` asserts the large title is at full
   opacity and the compact one at zero at rest, and the reverse after a scroll.
   Two goldens added under `test/goldens/` (rest and scrolled) and both match.

## 366 - Rows stop carrying two icons

1. The transfer rows lost the emoji that was the old button's icon: `bk_copy`,
   `bk_restore_text`, `bk_xlsx` and `bk_undo` no longer start with one, in
   Arabic and English. `bk_undo` had a `replaceFirst` at its call site doing
   this by hand; the string is clean now, so the hack is gone.
2. Audited every string that still starts with an emoji against where it is
   rendered. One more sat inside a row that draws a tile: `quick` («تسجيل
   سريع») in the new-transaction sheet's bolt row. Cleaned in both languages.
   The rest are notification titles, sheet buttons or the emoji-as-tile case in
   the voice chooser, and are unchanged.
3. The tile position needed no change: it is already at the leading edge, 14pt
   from the card edge with the label beside it and the chevron alone at the
   trailing edge, the same IosRow the categories screen uses. What made the row
   read wrong in the 365 still was the emoji box sitting between the tile and
   the label.

## 365 - The transfer screen is a group of rows, not three blue bars

1. TransferScreen (backup_screen.dart) was three 52pt full-width blocks stacked
   in a card, the first one a filled accent bar with centred text. It is now an
   inset group: one row per action (copy the backup, restore from text, share
   Excel), label on the right, tinted icon on the left, trailing chevron, and
   the row height comes from IosRow. The group title uses IosGroupHeader.
2. The how-to paragraph moved out of the card and sits under the group as a
   footer, same 12pt muted style the settings footers use.
3. Removed the two helpers this screen alone used, `_bigBtn` and `_group`; no
   other file referenced them.
4. Nothing else changed: recent-errors already shows the spinner with
   `log_loading` and the empty state with the shield, so it needed no code.

## 364 - The categories subtitle stops advertising a picker that is gone

1. `cat_manage_sub` no longer says «باسم وأيقونة ولون». The icon is automatic
   now, so the line reads «زوّد تصنيف باسم ولون، أو عدّل اللي موجود. الرمز بيجي
   من الاسم، والتصنيفات الجاهزة بتفضل زي ما هي». English follows the same
   change. Nothing else in the build.

## 363 - One symbol source for categories

1. The categories list now draws the same Cupertino symbol the picker draws:
   `builtinCategorySymbols` for every built-in id. The stored emoji is no longer
   rendered anywhere, so a category he never gave an icon to stops showing the
   default tag next to the ones that have one.
2. Custom categories get their symbol from the name through a keyword table in
   `category_symbols.dart` (marketing, travel, coffee, restaurants, fuel,
   clothes, maintenance, subscriptions, tax, insurance, gifts, education, and
   so on), falling back to `CupertinoIcons.tag_fill`. No emoji in any list:
   mixing emoji and Cupertino glyphs in one column is what read as icon-less.
3. The emoji row is gone from the category editor, along with the emoji in the
   name field. The icon is automatic. `CatDef.icon` stays in the model and is
   preserved on save, so existing data still parses.
4. The categories screen layout is unchanged: same rows, same 3-column preset
   grid, same capsule chips (`_presetChip`), which now carry the symbol inside
   the existing capsule instead of an emoji prefix.

## 362 - The week row opens the week, and the ring stops inventing a zero

1. «ملخص الأسبوع» now opens Reports on the same seven-day window the row
   computes (today-6 through today). ReportsScreen takes an optional
   `initialRange` and starts on its custom range with that window, so both
   «أرقام» rows carry a chevron and neither is a dead end. The chevron rule is
   unchanged: a row shows one when it opens something.
2. The hero ring shows «—» instead of «0%» when income is zero. There is no
   denominator, so a zero reads as "you spent none of it" when the truth is
   "there is nothing to divide by". With income the real percentage is
   unchanged. The forecast block already worked this way.

## 361 - Home is panel 1: one hero, month blocks, and a numbers list

1. Home's body is now the layout Mina picked from the mock sheet (panel 1). The
   two swipeable stat stacks and the "نظرة سريعة" list are gone from the default
   Home. In their place: a 2x2 of month blocks (income, days left, the next
   unpaid bill, end-of-month forecast) and a grouped "أرقام" list (debts and
   loans, week summary).
2. The arrangement lives in one place, `lib/ui/home_layout.dart`: `kHomeLayout`
   is a list of sections, each either a `tiles` grid or `rows` group, with the
   item keys in display order. Changing the order, or turning the blocks into
   panel 3's widget tiles, is a change to that list or to `_MetricTile`, not to
   the screen.
3. Every number comes from real state (`sumsOf`, `daysLeftIn`, the unpaid bills
   from `PlanData`, `forecast`, `weekSummary`, `openOf`). The forecast block
   shows a dash with the reason as its caption when there is no income yet,
   because "سجّل دخلك الشهر ده..." does not read at 172pt.
4. Blocks use `iosSurfaceOf` and `cardRadiusOf`, so they follow the card tint,
   the corner slider and dark mode instead of a fixed white.
5. Blocks size to the tallest block in their row (`IntrinsicHeight`), so a
   longer label or a bigger font grows the row instead of clipping it.
6. Font sizes and paddings come from the tokens; `tokens_guard_test` is green.

## 360 - The food preset stops depending on a font fallback

1. `أكل` now uses U+1F374 (fork and knife) instead of U+1F37D + U+FE0F. U+1F37D
   is a text-presentation-default codepoint: it needs the variation selector and
   still loses to a monochrome face when the font stack resolves before the
   system emoji font, which is why it rendered as a grey outlined plate. U+1F374
   has Emoji_Presentation=Yes, so no fallback can pick a monochrome glyph.
2. The rest of the presets were audited: every other one is already
   Emoji_Presentation=Yes (U+1F68C, U+1F9FE, U+1F6D2, U+1F3AE, U+1F393, U+1F4BC,
   U+1F4BB, U+1F381). The only two text-default codepoints left are U+2764 (the
   heart) and U+21A9 (in the debt icon map), and both already carry U+FE0F.
   U+22EF is the `أخرى` marker, not an emoji, and stays as text on purpose.

## 359 - One card, one dim, exact sheet insets

1. Home: the hero is one static card. The 1/3 badge, the vertical page stripes,
   the swipe between the three cards and the outer glow are gone, so the card
   sits flat on the page. The two half-width stat cards are a fixed two-column
   row with no pager and no dots; each card keeps its tap and long-press menu.
2. Sheets: the visible inset is now exactly 8pt on every side at any UI zoom.
   The default is the padding model (8pt in from the sides and the bottom, 36pt
   radius); the Apple transform model stays behind
   `--dart-define=MYCASH_SHEET_SCALE=scale`. The frozen backdrop blur is
   removed: iOS 26 dims the page, it does not blur it. The dim stays on the
   route barrier so it covers the whole screen.
3. Settings rows: the icon and the chevron now sit the same distance from the
   card edges (14pt start, 10pt end, which puts the chevron's glyph at ~13.5pt
   against the icon's 14pt), and the first group header has the same 20pt above
   it as the other three.
4. Settings search: the magnifier is on the leading (right) edge in Arabic with
   the text to its left, instead of the mirror image.

## 358 - Backup stamps carry the time

1. `lastBackup` is now a full timestamp instead of a bare day. All four write
   sites (`backup_screen`, `drive_backup_screen`, `drive_auto` twice) go through
   one helper, `backupStampNow()`, so the shape stays identical everywhere.
2. Migration is read-only: a value written before this build is `yyyy-mm-dd`
   with no `T`, so it keeps parsing and shows the day without a time («امبارح»
   or «1 ديسمبر»). Nothing is rewritten until the next real backup, which then
   writes the full stamp.
3. Display goes through `backupWhenLabel()`: «امبارح 9:40 م» / «النهارده 9:05 ص»
   / «1 ديسمبر 1:00 م», with the local clock and the app's digit style, in both
   Arabic and English. The profile screen, the settings account row and the
   backup screen all use it, so the three can no longer drift apart.
4. Eight tests cover the old value, the new value, the conversion, the two
   language paths and the unparseable case.

## 357 - The floating sheet, and the settings that fit

1. Sheets float: every sheet now sits 8pt in from the sides and the bottom and
   uses a 36pt radius on all four corners. The 8pt comes from Apple's own model,
   a single transform of the sheet and its contents (`scale = 1 - 2*8/393 =
   0.95929`), so the text inside is 4% smaller exactly as iOS does it. At full
   height the sheet anchors back to the edges, its top radius grows to 38 and
   its surface turns solid instead of glass. The padding variant is still
   available for comparison with `--dart-define=MYCASH_SHEET_PAD=pad`.
2. Settings main screen: five groups and twelve rows became four groups and six
   rows. `المال` moved into the profile screen (same five rows, same actions),
   and the backup row now exists in one place only. `عن التطبيق` opens the about
   hub directly instead of scrolling a second screen to a section.
3. `التنبيهات والبيانات`: thirteen rows became ten. `عن التطبيق` is gone (it
   lives in `المزيد`), `النسخ الاحتياطي` moved to the profile screen, and
   `ذاكرة الصوت` merged into `التطبيق يرد عليك بصوت` as a value on the same line
   (`شغال · 12 كلمة`); its door moved into that row's sheet so nothing lost a way
   in. The screen no longer scrolls on 393x852: 710pt of content in 759pt.

## 356 - The pending redesigns land together

1. Wallets: the chosen layout (A) is live. Large title, total above the stack,
   then three labelled action rows (add, transfer, currencies) at 50pt instead
   of the full-width blue button, the grey currency pill, the duplicated wallet
   list and the two instruction lines. Card motion is untouched: 172pt face,
   34pt strips, 280ms `easeOutCubic`, swipe threshold 250, tap a back card to
   bring it forward, tap the front card to edit. The pencil is a Cupertino
   icon. With one wallet the transfer row is inert and says why.
2. Ledger search and filter: one door. The blue advanced-search button and the
   round search button are gone; the lens sits inside the search bar at the
   start, the filter next to the mic at the far left. The filter sheet has one
   grabber, three groups (operation, period, amount), `تمام`/`مسح` in the
   header, and the date wheel opens inline under `من`/`إلى` instead of pushing
   a second sheet. All nine filter values and the time toggle are preserved.
3. Reports date picker: tapping the period label opens one sheet with a
   month/year wheel and a custom-range tab whose from/to wheels open inline.
   Picking a month moves the report to that month.
4. Home: the duplicated `خطط شهرك` heading above the tip card is gone (the
   Quick Look row keeps the name), and Recent Operations starts 36pt below the
   previous group instead of touching it.
5. Contrast, as the user asked: every grey `#8E8E93` icon chip is now the
   accent colour, and accent text is darkened (lightened in dark mode) until it
   reaches 4.5:1 on its surface (`accentText` in `palette.dart`). Settings, Add
   and Appearance use it for accent text.
6. Category chips, sheet blur, Display Zoom and the report date board shipped
   in the same tree; tests cover each behaviour above.

All notable changes to My Cash Tracker. One entry per phase; the build number in
`pubspec.yaml` follows the phase number.

## Unreleased - Restore Display Zoom for readability

- Restore Appearance → Size & font → Display zoom (85%-115%, default 100%).
  It scales and reflows the whole interface, including safe area and keyboard
  insets, as in 350. Text size remains an independent control. The two
  controls serve different accessibility needs. The existing `uiZoom` value
  is reused and Reset returns both size controls to 100%.
- Sheet snapshots use the effective pixel ratio so Display Zoom stays sharp.

## 355 - The voice flow answers out loud and never loses an entry

1. `ttsOn` is on from the first launch when the device has an Arabic voice:
   if the setting was never written, boot asks `Tts.check()` and stores `true`
   only when the engine answers ok. No voice = stays off with the same reason
   shown as before.
2. The Kotlin bridge got an `UtteranceProgressListener`, a `speakWait` method
   that returns when the utterance is done (30s safety net), and `speak` now
   returns false when the engine is not ready instead of claiming success.
   Dart side: `Tts.speakAndWait`, with a 25s timeout, so the microphone opens
   after the last word rather than on a guessed duration.
3. The spoken flow: after a parsed entry the app says «تمام، ضفت {x}. حاجة
   كمان؟» and reopens the mic itself. «لا» or «خلاص» asks «تحب تحفظ دي؟» and
   keeps listening. «آه» saves, says the saved line and closes. A second «لا»
   says «تمام، لغيت» and leaves the sheet open with its entries - it no longer
   closes and drops them.
4. Yes/no words (Arabic and English, matched on `vNorm` output) live in
   `voice_logic.dart` as `voiceAnswer`: آه/أيوه/تمام/ماشي/أكيد/yes/ok/yeah and
   لا/لأ/خلاص/لغى/الغي/اقفل/قفل/no/cancel. A sentence longer than two words is
   never treated as an answer, so «لا قهوة ٢٥» stays an entry.
5. One new string, `voice_cancelled` («تمام، لغيت»). Everything else reuses
   the existing voice strings, so what is said is what is written.

flutter analyze: No issues found. Tests: 231/231 (10 new in voice355_test).

## 354 - iOS motion: no overshoot anywhere, and the sheet slides its own height

Five motion fixes, no visual redesign:

1. Sheet (stack_menu): the page used to translate by its own full height (852pt)
   with `easeOutBack`, so the sheet was off-screen for the first ~80% of the
   curve and popped in during the last 110ms with a 74pt overshoot. It now slides
   with `SlideTransition` by the sheet's own height with `easeOut`: visible from
   ~45ms, settles at 340ms, no overshoot. The blur ramp follows the same curve.
2. Toast (ios_feedback): `easeOutBack` -> `easeOut` on the entry curve (24pt
   travel, the overshoot was 2pt).
3. Onboarding checkmark: `elasticOut` 220ms -> `easeOut` 300ms, no oscillation.
4. Onboarding badge float removed: `_Float`/`_FloatState` (3600ms, dy 5, 0.012rad)
   deleted, replaced by the static `_Still` passthrough. Elements stay still.
5. After all of the above the tree contains zero `easeOutBack`, zero
   `elasticOut`, zero `Curves.elastic*` and zero `Curves.bounce*`.

flutter analyze: No issues found. Tests: 221/221.

## 353 - flutter analyze is clean: no issues found

The user's CI runs `flutter analyze` before anything else and it fails on any
issue, so every warning and info is gone: 59 → 0, with no `// ignore`.

Removed dead code rather than silencing it: unused imports and duplicate imports
across 26 files, the unused `_UndoButton` widget in home_screen, the unused
`_i` field and two unused locals, `_down`/`_tapSlop`/`n` in stack_carousel, and
the unused `_shotKey` in the local render harness. Dead optional parameters
(`skip`, `actionWidth`, `dy`, `rot`, `period`, `padding`) were removed and their
call sites updated. Four redundant `!` in salary_screen dropped. `Share.shareXFiles`
became `SharePlus.instance.share`. `DriveAuto.setCellAllowed` no longer reads the
notifier's protected `state`: it takes the AppData from the caller.

221 tests green.

## 352 - iOS list metrics: 44pt rows, 10pt corners, no card shadow

Numbers taken from the iOS HIG and applied everywhere the shared list widgets are
used:
- Row height 50 → 44 (29pt icon + 7.5 padding). Settings, appearance, profile.
- Grouped-card corner radius 14 → 10 (cardRadiusOf).
- IosCard shadow removed: iOS grouped lists carry no shadow.
- Separator inset 54 → 45 so it starts at the text, not before it.
- Row icon 28 → 29 with radius 7.
- Chevron 14 → 13.

Measured effect: settings content 964 → 890 (scroll 112 → 38), appearance
1263 → 1227 (scroll 411 → 375). Home, log and reports do not change: their rows
are tiles, not the shared list row.

Dock and FAB untouched. Sheets (10pt + grabber) are the next piece, not here.

## 351 - Settings spacing, duplicates removed, dead screens deleted

Spacing: 36pt between groups (was 68) and 22pt under the search field, with the
group title inside the gap. Row height untouched. The tight header is a variant
used by Settings and its sub-screen only; other screens keep the old padding.

Duplicates gone:
- The five rows that also lived in Settings left the profile screen: currency,
  start day, week start, tithe, and the lock row.
- The «الرئيسية» row left Settings; its four switches moved into the Home group
  of the appearance screen, so home has one door.
- The 3 notification rows got a one-line description each, and the automatic
  report switch is now named «تقرير شهري تلقائي» so it stops reading like the
  month report row.

One writer per setting:
- Blur: `setBlur` in app_state writes the flag and the strength together; no
  screen writes `noBlur` or `blurScale` any more.
- UI zoom is gone: one size knob (`fontScale`). The whole-UI scale transform in
  main.dart was removed, so uiZoom no longer applies to anyone.
- `glassDock` (never written anywhere) was removed.

Deleted from the tree: lib/ui/customise_screen.dart (the whole file),
ModePickerScreen and _BlurScreen (appearance_screens.dart), StackPicker
(look_widgets.dart). CardColourScreen moved from customise_screen.dart into
appearance_screens.dart so the card colour stays reachable.

Fixed: `digits_title` was missing from the strings map, so the digits row showed
the raw key; and build 350 shipped with kBuildNumber 349, so the About screen
reported the wrong phase.

## 350 - Settings rebuilt on variant (ج): five titled groups

The screen had eight untitled groups and twenty-five rows, so nothing told you
where one idea ended and the next began.

Now five titled groups and thirteen rows, in Mina's order:
- الحساب: مدخلي (family and salary live inside it, unchanged).
- المال: العملة، بداية الشهر، بداية الأسبوع، النسبة، التصنيفات.
- المظهر: المظهر واللغة (opens the 349 appearance screen)، الرئيسية.
- الأمان: القفل، منع لقطات الشاشة.
- المزيد: التنبيهات، النسخ الاحتياطي، حول التطبيق — each opens the new
  «التنبيهات والبيانات» screen at its own section.

«التنبيهات والبيانات» carries the rest in three sections: التنبيهات (التذكيرات،
رسائل البنك، إشعارات التطبيقات، ردّ الصوت، ذاكرة الصوت)، البيانات (تقرير الشهر،
النسخ الاحتياطي، النقل، مسح البيانات)، التطبيق (حول التطبيق، المساعدة، الجولة،
سجل الأخطاء). تقرير الشهر stays here, not in the reports tab.

All twenty-five functions are still reachable; nothing was deleted. Group titles
are visible for the first time.

## 349 - Appearance is one screen with four groups

The screen had the same setting three times and hid seven of its own rows behind
a second screen («التخصيص») that repeated them.

Now, four titled groups, twelve rows, one screen:
- المظهر: mode segment, language, accent swatches inline with a ring on the
  selected one.
- الحجم والخط: font size, UI zoom, font. The reset is a plain text button under
  the group instead of a card that looked like a row.
- الرئيسية: one card-style control (the three previews, one variable, homeStyle)
  and the widgets row.
- المؤثرات: glass switch, blur as off / soft / strong, reduce motion, digits.

Removed: the «التخصيص» hub row and screen (its seven duplicates), the duplicate
«الكروت» row and the StackPicker, so the card style has one control and one
variable. The two rows that existed only in «التخصيص» (card colour and corners)
now live in «ألوان متقدمة», opened from the accent row.

Digits now always occupies its row. It used to appear only in Arabic, which
shifted everything below it on a language change.

Blur is stored as noBlur plus blurScale 0.55 / 1.00, named constants in
display_prefs.dart so no screen holds a hand-written strength.

## 348 - the balance card flips like the mock

Card size (mock frame 576 wide)
- width 92.2% of the screen (531/576), height = width / 2.25 (236).
- measured at rest on a 576x1412 frame: 530x236 at (23, 206). Mock: 531x236 at
  (23, 206).
- the extra horizontal padding only applies when the screen is wide enough that
  16pt a side is not already 3.9%; at 393 the card is 362x161.

Flip
- rotateY 13.1 degrees at the peak, perspective setEntry(3, 2, 0.0006).
- vertical squash 5.2% at the peak. That number is measured, not derived: with
  perspective the near edge magnifies and the card gets taller, so the squash
  compensates to land the mock's 232 height.
- 8pt downward shift at the peak, scaled to the card width.
- 8pt horizontal compensation at the peak: perspective pushes the rendered box
  right by 8pt, so the box is pulled back to stay centred like the mock.
- timing: peak at 145ms, back at rest at 300ms. Content swaps at the peak.
- face B is rotated by -angle, so no frame shows a mirrored face.
- shadow expands and softens at the peak; lightImpact at the start.
- cards behind stay put until the peak, then shuffle to their new ranks, so at
  the peak there is one card on screen, not two stacked.

Measured at the peak on the mock's frame: 517x232 at (31, 216) to (547, 447).
Mock: 517x232, 31/547, 216/447. Frames: 18 rotation frames of the 300ms, first
frame after the tap is frame 1 (16ms).

Tests: test/phase348_test.dart (motion frames, swap at the peak, no mirrored
face, settles upright) and test/phase346_test.dart rewritten for the 3D motion.

## 346 - the card flip actually animates

Measured on the device from the user's video: the tap registered, then the card
swapped between two consecutive frames with no motion at all.

Cause, in `stack_carousel.dart`: the controller's listener only ever wrote `_dx`,
and only when `_tween` was non-null. `_tween` is set only by the drag-settle path
(`_release`). The tap path (`_flip`) started the controller but nothing read
`_anim.value` into `_t`, so the build kept the pre-flip depths for the whole
480ms and the completion callback advanced `_front` in one frame. The controller
was running the entire time; nothing was listening for the value that matters.

Fix
- the listener now writes `_t = _anim.value` while `_flipping`, and clears
  `_tween` in `_flip` so a stale drag tween cannot drive a flip.
- the depth now uses `settleCurve.transform(_t)`, so the 480ms runs on the
  mock's Cubic(0.22, 1.15, 0.36, 1) with its overshoot, not linear.
- content still swaps once, at the end, when the front card has reached the back.

Measured with `test/_flip_diag_test.dart` (local harness, not shipped)
- before: 0 moving frames out of 45; content swapped 496ms after the tap.
- after: 29 moving frames; first moved frame 16ms after the tap; content swaps
  at 480ms.

`test/phase346_test.dart` locks it: the flip must show intermediate positions
within the first 160ms, must not swap content while moving, and must settle on
whole slots. It fails on the pre-fix code.

## 345 - dock: one notch more transparent, and the capsule stops hitting the ends

Two device findings on 344.

- bar tint 86% -> 78% white (dark 88% -> 80%). Behind the bar now reads as a
  blurred shape instead of a solid surface. Blur stays at 10 logical px so what
  shows through stays soft and unreadable.
- bar end padding 0 -> 10pt (`_refPad`). The tab slots are inset from each end,
  so the selected capsule no longer sits against the rounded corner at the last
  tab, where the corner curve was cutting it. Everything else about the capsule
  is unchanged: 50 tall, slot width -8, radius 25, 58%/46% fill, 68% rim,
  1.2pt accent rim along its bottom edge, press scale 1.10.

## 345 - dock reads as one material, and the tab switch gets its motion back

Device findings on 344.

Bar
- tint 86% -> 78% white (dark 88% -> 80%). A blurred shape shows through now
  instead of a solid surface; blur stays at 10 logical px so it stays soft.
- end padding 0 -> 10pt (`_refPad`). The tab slots are inset from each end, so
  the capsule no longer sits against the rounded corner at the last tab where
  the corner curve was cutting it.

Capsule - a lens sunk into the bar instead of a flat white shape on top
- no uniform white border any more; the hard edge at the bottom was what made
  it read as a separate layer.
- body gradient inverted: 40% white at the top -> 66% at the bottom (dark
  26% -> 42%), so it is darker at the top edge and lighter at the bottom.
- 1.5px specular line on the top edge itself, white mixed 22% with the accent.
- 3px inset shadow under that top edge, black 7% fading out.
- the accent rim along the bottom edge stays.
- the lens now renders at rest, not only while pressed: refraction amount 16 /
  band 5 (index about 1.03) so the selected label reads as refracted through the
  capsule rather than hidden behind a flat surface. Press adds the existing
  14 / 10 on top.

Tab switch motion
- the switch was a hard cut between two frames. The content now enters on 380ms
  (Curves.easeOut, opacity 0.15 -> 1) while the tabs stay mounted, so state and
  scroll position survive.
- the balance card flip already ran 480ms on Cubic(0.22, 1.15, 0.36, 1), which is
  the mock's timing, so it was left alone.

## 344 - the dock gets its body back (SukiSU Nova reference)

The bar was see-through: at 8% white the page behind it read straight through and
it looked like a hole in the page. The reference is the other way round - a
near-solid white surface, and the glass does its work at the edge.

Bar (`_LensBar`)
- tint 8% -> 86% white (dark 88%). Behind the bar is now a ghost, not text.
- blur 2 -> 10 logical px. What little shows through is softened.
- refraction index 1.35 -> 1.08, band 26 -> 10, magnification 1.12 -> 1.0.
  No duplicated text behind the bar.
- shadow 10% -> 12%, blur +2. The bar has an edge again.
- 1px rim kept as it was.

Capsule (`_DropLens`)
- split into two layers: the light fill draws *below* the tabs, the lens layer
  above them. The white fill used to sit on top of the icon and wash it out.
- fill 95%/72% -> 58%/46% white (dark 30%/20%): one shade lighter than the bar,
  never brighter than it.
- rim 55% -> 68%, shadow 6%/8 -> 10%/10.
- a 1.2pt accent rim along its bottom edge only, clipped to the capsule.
- size 56 -> 50 tall, slot width -8 (was slot width -6), radius 25.

Selection
- the selected icon and label keep the accent at full strength because nothing
  paints over them any more.

Measured, not visible in a still: the shader path has no render in the test
harness, so the stills show the flat fallback for the bar. Numbers above are the
shipped ones.

## 343 - the shell stops building all five tabs before the first frame

Home is the expensive screen (619-632ms of Dart build on its own), and the shell
used to build all five tabs in the first frame, so the app paid for Settings and
the Log before anyone opened them.

- The shell now builds a tab the first time it is visited, and keeps it alive
  afterwards, so scroll position, day filters and search survive switching
  exactly as they did in 285.
- After the first frame it prewarms the rest in the background, one tab every
  120ms, so the first visit to a tab is not the one that pays for it. The first
  frame shows Home only.
- Measured with the real Shell, headless, 400 transactions, same harness both
  ways: startup 1397ms with all five tabs built eagerly, 770ms with lazy build
  plus prewarm. Tab switches: 106/31/32/19/20ms eager, 90/28/34/25/38ms after
  prewarm. So the first frame costs about 630ms less and switching does not get
  slower.
- What this does not fix: Home's own build cost, which is still ~620ms and is
  the next thing to attack. It also does not touch the paint or the shader
  compile that happen on the device, which the headless harness cannot measure.

Tests: 2 new in test/phase343_test.dart (only Home is built on the first frame;
a tab is built on first visit and stays in the tree after switching away).
Suite 216/216, analyze 0 errors.

## 342 - Home: the header, the tip, and the collapsed «الجاي قريب»

Mina approved the mocks and added one condition: keep it light, put any new
weight inside a tab, and do not make Home's first build worse. This is the
approved shape, built, with the cost measured before and after.

- Header: the profile circle and the undo button are gone. The greeting and date
  start at the edge and the bell sits alone. `availState` and `heroGrad` existed
  only for the removed avatar's ring, so they went with it.
- «نصيحة اليوم» has its own section, «خطط شهرك»: the title on one line and the
  full tip underneath, wrapping as far as it needs. The row that truncated it
  with an ellipsis is gone.
- «الجاي قريب» is a collapsed card above «نظرة سريعة»: calendar icon, title, a
  count badge, a chevron, and one muted line saying what is next and when. It
  opens in place to the next three items with their dates. The detail column is
  built only when it is open, so the collapsed state costs one row, not a list.
- «خطة الشهر» and the bell are untouched, as he asked.

Cost, measured the same way before and after, headless, 400 transactions, Dart
build only: Home 673ms before, 619-632ms after (three runs). So the new pieces
cost nothing and the screen got about 45ms cheaper, because two rows with their
own text and callbacks became one collapsed card and one card.

Tests: 5 new in test/phase342_test.dart. Suite 214/214, analyze 0 errors.

## 341 - the capsule stops being a grey blob, and the glass says why it is off

Device verdict on 339: the selection capsule is a grey smear, and the bar does
not bend what is behind it. Both real. Diagnosis first, then the two fixes.

Why the glass was not running, and how the pixels say so
- The dock gates the lens on four things: kGlassDock, liquidGlass,
  glassShaderOk, and ImageFilter.isShaderFilterSupported. When that gate is
  false the bar is painted by the blur bar and the capsule by the flat fill.
- What the video shows is exactly that pair: a translucent grey bar with a faint
  row through it and no bending at the edge, and a capsule that is a solid grey
  fill across its whole slot. So the lens path was not live on his phone.
- The gate hid which condition failed, because main.dart called
  LiquidGlassShaders.ensureLoaded() inside try/catch and threw the exception
  away. ensureLoaded also compiles the blender's program, which the lens does
  not draw with: if that one fails, the lens is fine and our flag stayed false.
  We disabled a working lens and recorded nothing.

The fixes
- main.dart now calls ensureLoaded, records any exception into the crash log
  and into glassFailReason, and then reads the truth from the package
  (LiquidGlassShaders.isLoaded) instead of assuming. A blender failure no longer
  takes the lens down with it.
- dockLensDiag() now starts with the gate itself: glass on/off, shader
  loaded/MISSING, filter ok/NO, and the reason string. The environment card
  shows it, so the next "the glass is off" answer comes with a reason.
- The bar's no-lens fallback is 217's near-solid fill, not a blur bar. A blur
  with no refraction reads as half-finished glass, which is what he saw.
- The capsule at rest is 217's capsule: a white gradient, a white rim and a soft
  shadow, with the icon and label tinted. It was a black 10% scrim at rest and a
  15% accent fill when the shader was off, and both read as a grey smear. The
  lens now fades in with the press only, so at rest there is no scrim at all.
- Dead code removed with the fallback change: the blur bar, the refraction bar
  and the saturation matrix they used.

Tests: 209/209, analyze 0 errors. The stills cannot show the shader, so they
prove the capsule and the bar's shape, not the refraction.

## 340 - the dock tests that described 335 are updated, not deleted

- test/dock_335_test.dart is back. 338 deleted it because the dock it guarded
  (five slots, + inside the bar between two tabs, a label under the circle) was
  removed on Mina's instruction. That was the wrong call: the file is the guard
  for the dock's shape, and CI still had it, so the four assertions that encoded
  the old shape failed against 339.
- The file now guards the shape we actually ship: four tabs and no Debts tab,
  the tabs in one unbroken row on one baseline, the Arabic order mirroring, the
  + as its own 58 circle outside the bar in the margin and not one of the tabs,
  no label of its own, tapping it opening the add chooser, and the selection
  following the index it is given (checked through the semantics flag, not
  through pixels).
- test/dock_338_test.dart stays for now and covers the same dock from the lens
  side (drop present or not, the no-shader fallback, the glass switch, drag
  across the bar). The two files overlap; they get merged once Mina's CI tree
  and this one are reconciled, which is the real open issue, not the tests.
- No app code changed in this phase. The dock is exactly 339's.

## 339 - the dock is 217's look with 234's water drop

Mina's words: take the water drop and what it breaks from 234, and the dock
itself and what it breaks from 217, and mix them. This is that mix.

From 217, the look
- Bar 68 tall, corner 30, 14 from each side, 8 off the bottom, no inner padding.
- Four tabs with labels under the icons, and + as its own 58 circle outside the
  bar in the margin (left in Arabic).
- The selection is a capsule behind the icon and the label together, slot + 6
  wide, capped at 92.

From 234, the drop
- _DropLens and its press spring, its drag across the bar, its velocity stretch
  and its 1.2 icon scale come across unchanged.
- Rest: refractionIndex 1.2, band 4, dispersion 0, magnification 1.0, tint 2.4%.
- Pressed, with p = pressProgress: index from 14p, band 10p, dispersion .5p,
  magnification 1 + .02p, lens colour transparent.
- The magnification is deliberately not pushed past 234's: 223 was rejected on
  his device for doubling and unreadable text at 1.18.

The bar, which neither file had as a lens on top of this geometry
- 217's lens widget, turned up so the page behind is enlarged and bent: index
  1.35, band 26, magnification 1.12, tint down to 8%, blur 1.2, saturation 1.2.
- With no shader on the device it falls back to 217's near-solid fill, not to a
  broken bar.

Changes I made to 234's file, all of them forced
- Press scale 1.10, not 78/56 = 1.3929. At 393 wide the slot is 74.25 and the
  capsule 80.25, so 1.3929 reaches 111.8 and runs into the next tab; 1.10 gives
  88.3 and stays clear.
- The + circle had no semantics label at all in 234, so a screen reader skipped
  it. Wrapped in Semantics(button, label: t('add_tx')), as 290 did later.
- The tab slots got the 290 wrapper (button, selected, label, excludeSemantics)
  so a label is not read twice.
- Three hand-written numbers replaced with tokens (Fs.cap, Sp.x12, Sp.x14),
  which the 308 guard requires.
- dockClearance(inset) added with this geometry (bar 68 + 10 + margin + 16),
  because kit.dart reads it.

Tests: the 8 dock tests from 338 still describe this dock and pass against it.
Shipped suite 202/202, analyze 0 errors.

What a still cannot prove: the harness has no shader, so every still shows the
fallback fill and a flat capsule. The refraction and the magnification in both
layers only show on the device.

## 338 - the dock goes back to 331, drop lens and all

- The dock is 331's own file again, restored whole: the glass bar that refracts
  the page behind it (_RefBar), the drop lens that follows the finger and bends
  the icons inside the bar (_DropLens over the tabs), and 331's spring motion and
  drag-across-tabs. 333-336 had replaced the file entirely with a new 486-line
  dock, so this is the old one coming back, not a rewrite of it.
- 332 was the phase that killed the drop (_kDropLens = false) and also floated
  the + 26pt above the bar and widened the tab gap from 10 to 12. All three are
  back to 331.
- The four tabs are home, reports, log, settings, and + is its own 58pt circle
  at the end of the bar (left in Arabic). That is still five destinations; no
  screen was dropped, Debts stays out of the dock as Mina asked in 335.
- Seams to the current app, and nothing else: dockClearance(inset) now returns
  331's numbers (bar 64 + 10 + margin 8/28 + 16) and kit.dockBottomPad reads it;
  the Appearance «الزجاج السائل» switch now stores liquidGlass (the variable the
  dock reads) and is on unless it is turned off.
- test/dock_335_test.dart is gone: it described the five-slot dock that Mina
  asked us to remove. Its intents moved to test/dock_338_test.dart (tab count,
  no Debts, order and mirroring, where the + sits, taps, drag, and the
  glass-off fallback). ledger_334_test no longer expects a centred +.
- The still harness cannot render the shader, so a still shows the flat capsule
  and the bar's shape, not the refraction. The effect is only provable on the
  device.

## 337 - the screenshot block becomes a switch, off by default

- The fixed FLAG_SECURE from 269 is gone: screenshots and the recents thumbnail
  work again by default.
- The block is one switch now, in Settings under Lock & security:
  «منع لقطات الشاشة» / "Block screenshots", off unless it is turned on. It
  reaches Android over a `mycash/priv` channel, which sets or clears the flag
  on the window. Missing key = off, and no Android side = off, not an error.
- `native/priv/install.py` no longer writes a fixed `setFlags` in `onCreate`.
  It registers the channel in `configureFlutterEngine`, and it strips the 269
  block when it runs on a project that already has one, so re-running it on an
  existing checkout really does unblock the phone. Running it twice changes
  nothing.
- iOS is untouched.
- Turn the switch on before release; it also blanks the app in the recents list.

## 336 - Home and Settings to the mocks, and the liquid-glass dock switch

### 336b - the mock's numbers, ported verbatim

### 336c - the mock's motion, and the sheet's soft blur

### 336h - the mini stack gap, and the PDF keeps its Arabic font

- The two mini cards sit 12 apart, not 10: the mock's grid-cols-2 gap-3 makes
  each card (361 - 12) / 2 = 174.5 instead of 175.5.
- The default app font is the platform font, with SF Arabic then IBM Plex Sans
  Arabic then Cairo as the fallback stack; Cairo stays selectable in Appearance.
- Exported PDFs keep an embedded Arabic font (resolvePdfFont): the PDF writer
  falls back to Helvetica, which has no Arabic, so it must not follow the
  platform font.

### 336d - the flip stays in the deck

- A flip no longer flies the outgoing card off the screen. The card that was in
  front sinks to the deepest slot, the middle card comes to the front, and the back
  card rises to the middle, all over the same 480ms curve, with the dim following
  the mock's faster 0.38s ease. The dragged card springs from wherever the finger
  left it into its new slot. Nothing leaves the deck, and the furthest a card
  travels is 19pt instead of the width of the screen.
- The drag follow, the rotation and the 32/28 flip thresholds are unchanged.
- New test: dragging the hero on Home by 90pt flips 1/3 to 2/3 with every card
  still inside the stack.


- The stack's drag now follows the mock: while the finger is down the front card
  tracks it at 0.45 across and 0.35 down with 0.04 degrees of rotation per pixel,
  and on release it flips past 32pt across or 28pt down, otherwise it springs home
  on the same 480ms overshoot curve (cubic-bezier .22 1.15 .36 1). The back cards'
  dim fades over 380ms ease instead of snapping, and the dots animate their width
  and height over 150ms on the platform's curve.
- Every card in a stack sits in its own RepaintBoundary, so a flip repaints the
  card, not the page.
- Anything that opens over a page now dims it 42% black and blurs it 2px, on the
  sheet and on the card menu alike, instead of the heavier frosted panel.
- Presses scale: header buttons 0.95, the hero's eye 0.90, both over 120ms.
- Pushed screens use the platform's own iOS push again (CupertinoPageTransitionsBuilder)
  instead of the hand-rolled slide, which brings the interactive edge swipe and the
  previous screen sliding underneath.
- Home's hero-to-mini-stack gap is the mock's 24pt, and the mini stacks use the
  mock's peek geometry (8/15 translate at 0.94/0.88) instead of the hero's.


- Every value in the hero and the mini stacks is now the mock's own CSS number,
  not an approximation: radius 24, hero 176 tall at 20 padding on a 155deg
  three-stop gradient (#4B8BFF / #326DF6 / #2256E2) with only its 14/28/-10 shadow
  and a 1px top highlight, label 12.5, chip 10 at 6x2 radius 6, value 30 with a
  16 currency, a 28pt eye button, 12 subtitle, a 0.5 divider, a 36pt ring at 3pt
  stroke, an 11.5 caption and a frosted pill with no shadow. Minis are 148 tall at
  14 padding on 160deg gradients (teal for income, indigo for days), title 12.5,
  a 24pt icon circle, 22/23 values with a 13 currency and a 10.5 caption.
- The stack dots moved into the card's top row at the RTL end, so they no longer
  push the layout, and the front card now fills its box (the old 12pt lift is a
  parameter the older stack still uses).
- The card body is one list of card definitions for the hero and one per mini
  stack; adding a card is a single entry.
- Home fixes: the fifth quick row no longer repeats «فواتير الشهر» (it is the plan
  row now), the greeting lost its emoji, the income stack sits on the right where
  the mock puts it, and the mini value no longer prints the currency twice.


- Home is measured to the Smart Stack mock: 16pt page padding, hero radius 24 with
  a 30pt value and a 16pt currency, a 36pt progress ring and a frosted wallet pill,
  mini stacks 148 tall with radius 24, back cards at 0.95 / 0.90 with the mock's
  brightness and no sideways peek, stack dots moved inside the card, and the quick
  rows get their 28pt squircle icons, 14pt labels, 52pt divider inset and 50pt row.
- The stack settle uses the mock's 480ms overshoot curve. Releasing a drag still
  throws the card off; the mock discards the drag, which its own review called a
  defect, so that part stays as it was.
- Settings is measured to the iOS Settings mock: a live search field that filters
  every row, the mock's 18pt group spacing with no section headers, and row metrics
  applied app-wide: 28pt icon, 15pt label, 14pt value, 14pt chevron, 140ms press,
  54pt divider inset, and no hairline border on the grouped card.
- Settings and Appearance are one screen now, in the mock's order: theme as an
  inline segmented control, language, the two size sliders, a centred reset row,
  the stacked-vs-open cards, the digits cards and reduce motion. The second screen
  that was also called «المظهر» is gone, and its content (home style previews,
  widgets, blur, font, colours) sits below the mock's block on the same screen.
- The dock gains a «الزجاج السائل» switch in Appearance. On: the bar turns glass and
  the drop lens comes back, following the finger across the tabs and picking the tab
  under it on release. Off, or on a device without shader-filter support: the opaque
  dock from 335, unchanged, with no restart either way. The + stays a normal dock
  item at icon size, the five tabs and labels stay, and glass and blur stay separate
  switches.
- The Home hero is the mock's three-card stack now: balance, spendable and the
  savings goal, with the «1/3» counter chip, the vertical page bars in the card's
  corner, one wallet pill and the spent-from-income ring line. Real values on all
  three, and the value itself is its own tap target.
- Home stack taps follow the mock: the card body cycles the stack, the number opens
  that stat's editor (balance to wallets, spendable and savings to the plan, income
  to salary, tithe to the tithe sheet, days left to the month-start stepper, loans to
  debts). Daily available and total expense have no editor of their own, so their
  numbers stay non-tappable.
- The glass dock's motion is the 332 core, ported onto the five-slot bar: the same
  position and press springs (mass 1, stiffness 1000, ratio 1, 0.5px / 40px/s
  settle), the same velocity stretch, the same press scale 64/56, and the same
  press-progress optics (14px displacement, 10 x press band, 0.5 x press dispersion,
  specular and glow scaling with press) over the same 10% scrim.
- Not done in this phase: the nav-bar backdrop blur on scroll (the mock's 34pt
  threshold) needs the bar to overlay the scroll view, which changes the layout of
  the approved Ledger and Reports, so it waits for a decision.

## 335 - the dock, the date range, and Reports into the Ledger

- The dock drops the Debts tab and the Ledger takes that slot, one Ledger tab only:
  home, reports, +, log, settings. The Debts screen and its data are untouched and
  still open from the Home loans row, the Home debts section and a loan
  notification.
- The Add button is a normal dock item now: a 23pt accent circle on the icons line
  with the label «إضافة» under it in the same style as the other four labels. It
  no longer floats above the bar, so the dock reserves no extra height and
  `dockClearance` shrinks by the old lift.
- Tapping a category row in Reports (the «أين تذهب أموالك؟» card and the full
  category list) opens the Ledger filtered on that category and on the report's
  exact period, custom range included. The Ledger shows it as two removable chips.
  No new control was added to Reports.
- Advanced Search gains a from/to date range: two fields under «التاريخ», each a
  day wheel, with a «بالوقت» switch beside the label that adds a time wheel and
  compares against the transaction's real timestamp. Untouched, a bound covers the
  whole day from 00:00 to 23:59. The range shows as one removable chip, and the
  preset periods, wallet/category/payee/tag/amount filters, voice search and the
  drill-down all keep working.
- Reports was aligned to the reattached reference: the donut draws the inner
  mini-ring again (the same category split at a smaller radius), the net amount
  shows two decimals, the three hero pills carry +, - and no sign as the mock
  draws them, the category rows read the percent after the number (36%) with 7pt
  bars, and the hero, section headers, category rows and advanced rows were pulled
  in so all three advanced rows clear the dock.

## 334 - Ledger and shared Add button

- Ledger follows the original screenshot's density, with Advanced Search in the former bills slot and voice search when supported.
- Header, filters and day groups scroll together. Date selection filters actual transactions, quick segments slide, and day groups expand.
- Tap a transaction for details. Swipe to reveal Duplicate and Delete, or swipe the other way to edit. Delete still supports undo.
- The Add button sits above the middle of the opaque dock, without a label. All five navigation tabs remain, including Debts.

## 333 - Reports reference and five-tab dock

- Reports follows the reference's compact header, 14pt card inset and tighter rows.
  Category rows use solid 44pt tiles with white glyphs and rounded 10pt bars.
- The four-way period control includes a custom date range. Pick both dates and apply to filter the report; dismissing the sheet leaves the previous period unchanged.
- The small expenses chart aggregates all selected dates in up to seven bins instead of sampling and missing expenses. Zero bins do not draw dots.
- The shared dock is opaque, with a thin edge, five working tabs and a raised Add button on the right. Debts keeps its standalone route and is also a tab. The old glass dock choices have been removed from onboarding and Appearance.

## 332 - the dock and the operation count

- The selected tab in the dock is the accent-tinted rounded rectangle the mock draws, spanning
  the icon and the label together. The glass "drop" that was drawing a grey capsule behind the
  icon only is off (`_kDropLens = false`), so the bar uses its existing `_Bubble`: accent fill at
  14% in light and 26% in dark, radius `Rd.l`, sized to the tab slot. The trade-off: the
  drag-a-finger-across-the-tabs gesture belongs to that drop and goes with it; tapping a tab is
  unchanged.
- The + button floats above the bar instead of sitting on the label row: the dock reserves 26 of
  extra height (`_lift`), the bar starts at that offset and the + sits at the top of it, so no tab
  label can run into it. `dockBottomPad` grew by the same 26 so lists still clear the dock.
- "N عملية" is pluralised properly: 1 عملية, 2 عمليتان, 3-10 عمليات, 11+ عملية, and
  operation/operations in English. `rep_ops` and `log_ops_month` now carry a `{w}` placeholder
  filled by `opsWord()` instead of a hard-coded singular.

## 331 - the reports fixes and the log's rows

- The dock's tab labels now inherit the app text style instead of setting a style with no
  font family, so they render in the app's own font like every other surface. On device they
  stop falling back to the system family.
- Reports, the hero ring is the month's expenses broken down by category, in the same colours
  and the same order as the "المصروفات حسب البند" card below it: the top five categories and
  one grey slice for the rest. The empty inner ring is gone; it carried no data.
- Reports, the three chips under the hero card sit on one row, each taking a third of the
  width and shrinking its text rather than wrapping to a second line.
- Reports, the export pill reads "تصدير PDF" instead of "تصدير" (new `export_pdf` key).
- Reports, the month navigator is two bare chevrons at the edges of the row instead of the
  app's square buttons, as the mock draws it.
- The log's rows now carry what the mock has and they did not: the time under the amount,
  a chevron at the far end of the row, and the transaction's tags as small chips under the
  subtitle.
- The log's search field is above the month summary card, in the order the mock draws:
  search, month summary, week card, quick filter row.
- The month summary's "N عملية في ديسمبر 2026" fits one line at 393: the year is already in
  the pill above, so the line names the month only when it is the current year.
- One calendar control instead of two. The week card navigates days, the "ديسمبر 2026" pill
  opens the month grid to jump to a month, and picking a day in the grid now scrolls the list
  to that day instead of filtering it. Date filtering stays in the advanced filter, so the
  day filter, its chip and the day summary strip are gone with it.
- `feel_test`'s lazy-list test looked for the pending list with the default finder, which
  skips slivers outside the viewport; the pending section now sits below the fold at the
  test's 393x800 canvas, so the finder found nothing. The screen was right, the finder was
  not: it now searches the whole tree and finds the builder with its 40 items.

## 330 - the log's day cards

- One card per day in the log. The tinted band at the top of the card carries the day label
  on the right and the day's net on the left, the day's rows follow inside the same card
  separated by separators inset from the icon side, and "عرض N كمان" is the last row of the
  card and expands it. The restructure the previous pass described: `_dayHeader` no longer
  draws its own shell, `_dayUnits` returns bare rows instead of wrapping them in `IosGroup`
  or `StackGroup`, and a new `_DayCard` owns the card, the band and the footer.
- The grey notch down the left edge of the rows is gone with the row shells. A row now paints
  the card surface as its own background, so the swipe reveal underneath it shows nothing
  while the row is closed and appears only as the row is dragged. Swipe right for delete and
  swipe left for edit are the same gesture, the same settle and the same delete animation as
  before; only what the reveal paints behind a closed row changed.
- Day labels for every day, not just today and yesterday: "اليوم — الجمعة، 3 ديسمبر",
  "أمس — الخميس، 2 ديسمبر", and for older days the weekday and the date in Arabic, with the
  year only when it is not the current year. No ISO date appears on the screen. Two new keys
  (`log_today` = اليوم, `log_yesterday` = أمس) so the "النهارده/امبارح" wording the other
  screens use is untouched.
- The compact week card from the mock, between the filter chips and the quick-filter row:
  the month and year between two bare chevrons, and a strip of seven day pills: weekday above,
  day number below, the selected day filled with the accent colour and a dot under the number
  when that day has transactions. Tapping a day scrolls the list to that day's card; the list
  stays lazy, so the scroll estimates the position from the built cards' average height and
  then corrects with `ensureVisible`.
- The "N عمليات · الصافي" line above the list is gone; the month summary card already carries
  both numbers.
- `n_more` reads "عرض {n} كمان" instead of "و{n} كمان", which read backwards in RTL.

## 329 - reports and the log to Mina's mocks

- Reports, main view: a hero card with the net left, the transaction count, a two-ring donut
  and income / expenses / loans chips; "where your money goes" with the top three categories
  as rows with a share bar and a see-all link; and "analysis & advanced stats" with three
  rows that open the daily chart, the month comparison and the summary. The header carries
  the range as a caption and an export pill plus a button that opens the analyses the mock
  does not show (payee, tags, net worth), so nothing became unreachable.
- The log: an always-visible full-width search field with the advanced filter beside it, a
  month summary card, and the advanced filter moved into the header as its own button. Each
  filter that is on shows as a chip with an × under the search field.
- Voice search in the log: the mic in the field uses the same `speech_to_text` the add screen
  already depends on, and fills the query as you speak, so the list filters live. It is only
  shown when the recogniser initialises; no permission or no recogniser means no button.
- The dock's selected tab is a light accent rounded rectangle instead of the white gradient
  capsule, as the mocks draw it. The dock is shared, so this shows on every screen.
- `IosSegment` now inherits the app's font family instead of dropping to the system default.
- The type segment's track in dark mode is #2C2C2E so it reads against the card.

## 328 - the category chips get a card

- The category chip strip is now the last card of the add form: white surface, the same
  radius helper and the same margins as the other four cards, with 12 of padding on all
  four sides inside it.
- The strip's scroll is clipped to that card's rounded rectangle, so a chip that runs off
  the edge is cut at the card, not at the screen edge.
- Chip fills changed to read against the card: unselected is systemGray6 (#EFEFF4) with a
  #1C1C1E label in light, #2C2C2E with a white label in dark; selected is a solid accent
  fill with a white label. The emoji still sits before the label and the order is
  unchanged.
- Nothing else on the screen changed: the other four cards, the sheet surface and the
  separators are as they were in 327.

## 327 - the grouped background on the add sheet

- The add sheet now sits on the grouped background: `#F2F2F7` in light, black in dark,
  while the cards stay white. Before this the sheet surface and the cards were both white,
  so the rounded rectangles had no edge and the rows did not read as grouped iOS lists.
  It is a per-sheet option (`grouped:` on `showAppSheet`), so no other sheet changes.
- Row separators are drawn with `EdgeInsetsDirectional` instead of `Divider.indent`, which
  is fixed to the physical left and therefore inset the wrong side in Arabic. A separator
  now starts 54pt from the leading edge, after the row's icon and gap, and runs to the
  trailing edge.
- The type segment is a card like the other three, as drawn, so all four cards share the
  one radius from `cardRadiusOf`.
- The chips that sit on the sheet itself rather than inside a card (the category strip and
  the saved templates) take the card surface, because their old fill was the same value as
  the new background.

## 326 - templates move into extra options

- "Save as template" is no longer a chip under the category strip. It is a row inside the
  "extra options" section of the add screen, in the same style as the rows around it, with
  no chevron because it acts immediately rather than opening anything. It saves the same
  template it always did.
- The screen now ends on the category chip strip. Saved templates, when there are any,
  still sit under the strip in their own row.
- The template block is skipped entirely when there are no saved templates, instead of
  leaving an empty padded row.

## 325 - the save moves to the header

- The full-width blue "Save transaction" button is gone from the add screen. It was the
  loudest Android-shaped thing on the screen, and with it out the sheet ends on the
  category chips and the template chip.
- Save is back in the header, where Mina drew it: "Cancel" in red on the left, the title
  centred, "Save" on the right. It is a plain accent text action rather than a filled
  pill, which is what iOS does; `kHeaderSavePill` in `lib/ui/add_screen.dart` puts the
  pill back in one line.
- The header title is now centred on the screen itself rather than in whatever space the
  two sides left over, so it no longer shifts when a side label changes width.
- Bottom spacing under the chips was re-measured now that nothing sits below them.

## 324 - the add screen to Mina's design

- The add screen is rebuilt to the design Mina drew: a header with cancel, title and save,
  an amount card with the currency chip and quick-add chips, a three-way type segment, an
  account card with icon rows, a date and note card, an "extra options" row that opens
  payee, tags, quick entry, split, camera, gallery, voice and due date, then the category
  chips and the template chips.
- Rows that open a picker carry a chevron; rows you type into do not. The amount row opens
  for typing on tap.
- The screen keeps every field and every behaviour it had before the redesign; nothing was
  removed.

## 323 - the iOS type scale

- Two new font tokens: `Fs.navTitle` at 17 (the navigation bar title, semibold) and
  `Fs.largeTitle` at 34. They are separate tokens, so the numbers and emoji that share
  `titleL` and `huge` did not move.
- The navigation bar title now reads `navTitle`.

## 322 - Material controls out

- Every Material button is gone from the screens that had one: TextButton, FilledButton,
  OutlinedButton and IconButton are now CupertinoButton (or the app's own press widget),
  with the same size, colour, hit box and disabled state.
- The three sheets that still opened with `showModalBottomSheet` now use the app's own
  sheet route: the filter sheet through `showAppSheet<T>` (which now returns a value, so
  its seven-value result is preserved), and the add and PIN sheets through a new `bare`
  variant that keeps their own container, handle and height.
- The PIN keypad's InkWell is replaced with a quiet press tint that respects `noAnim` and
  adds no haptics.

## 321 - corner radius

- A real "Corners" setting: the corner radius of every card drawn by the shared
  card shells (`IosGroup` and `IosCard`) follows a slider from 0 to 28px. The
  default is 14, the app's current radius, so nothing moves until it is used.
- A slider row in the customisation hub, in the same group as the card colour,
  showing the radius in pixels rather than a percentage.

## 320 - arrows and the colour grid

- One rule for every directional chevron in the app: the arrow points at the
  edge it sits on. In Arabic the back arrow (top right) points right and a row
  chevron (left edge) points left; in English it is the mirror image. The rule
  lives in one helper, `chevIconOf` in `lib/ui/kit.dart`, and all eleven places
  go through it.
- The card colour grid is a full 4x4 now: sixteen tints instead of twelve, and
  every tint sits far enough from its neighbours in Lab space that the pale ones
  no longer read as the same square. Text contrast is unchanged (the darkest is
  11.5:1 against dark text).

## 319 - card colour

- A real "Card colour" setting: the card surface of every card in the app takes
  the chosen colour. In light mode the colour is used as is; in dark mode it is
  blended at 16% over the dark surface so text contrast never breaks.
- A new row in the customisation hub with a swatch of the current colour, and a
  picker screen with twelve tints plus "Default".
- Tapping a swatch applies it at once, like every other choice in the app.

## 318 - a customisation hub

- A new "Customisation" screen gathers everything that changes how the app
  looks in one place: theme, colours, font, font size, interface size, blur and
  blur strength, and the home widgets.
- Every row drives a setting that already exists, through the same calls the
  older screens use. No new setting, no new behaviour, and the rows that open
  a screen keep their chevron.
- Reached from a new "Customisation" row at the top of the Appearance screen.

## 317 - iOS pickers instead of dropdowns

- Every dropdown in the app (10 of them, 6 screens) is now an iOS-style picker:
  the field looks like any other field and shows a small chevron, and tapping
  it opens a sheet with the list, the current choice marked with an accent
  checkmark.
- One tap on a row picks it and closes the sheet, exactly like the dropdown
  did. Swiping the sheet down or tapping outside changes nothing.

## 316 - a clear button in text fields

- A grey ✕ appears inside a field as soon as it holds text, and empties it in
  one tap. It reports the empty value to the field's own `onChanged`, so
  validation keeps working exactly as before.
- The amount field keeps its currency suffix and has no ✕, so the two do not
  crowd each other.
- The tags field shows "Separate with commas" as a small line under the field
  again (it had been lost when the label moved inside the field in 315).

## 315 - iOS text fields

The label inside a text field now stays inside it as a placeholder and disappears
when you type, instead of shrinking and jumping up onto the field's edge (that
floating label is the Android pattern). The cursor and the selection handle take
the accent colour.

One shared helper, `lib/ui/field_dec.dart`, now draws every boxed field, so the
ten decorations that used a floating label look the same. Fields that only had a
placeholder, and the borderless ones (search, inline amounts), are untouched.

Nothing about typing changed: same controllers, same validation, same focus.

## 314 - one back button everywhere

Every inner screen now has the same iOS back arrow: the accent-coloured chevron
on its own, with no white circle behind it. One change in the shared header
covers the 24 screens that use it, plus the sub-page header inside reports.

The arrow is still 22 points, but the tap area stays at least 44x44.

## 313 - no full stop at the end of a sentence

Every line of text in the app now ends without a full stop, in Arabic and in
English, both in the strings file and in the text written inside screens. A
full stop that separates two sentences stays where it is.

Left alone because the dot is part of the meaning: decimals (2.5%), the three
dots of a loading line, file paths and font names (assets/fonts,
PingAR-Medium.ttf), and abbreviations such as the French and German short month
names and the "co." that is stripped from merchant names.

A guard test fails if a value in the strings file, or a piece of text inside a
screen, ends with a full stop again.

## 312 - the last two P3 notes

The two P3 notes that needed a decision, plus the end of the P3 list:

- Receipts: when there are no receipts yet, the empty state now has an "Add a
  transaction" button that opens the same add screen the app opens from anywhere
  else, so the screen is not a dead end (P3-04).
- Appearance: the screen title now sits in the navigation bar like every other
  screen (About, Accounts and family), with the one-line description under it,
  instead of a large title below the bar (P3-12).

## 311 - the P3 review notes

Eleven of the fourteen P3 notes, all shape and wording (P3-14 was done in 310):

- Fixed expenses: every line shows the currency, not just the total, and the card
  gets the same group header as the rest of the plan screen (P3-01, P3-09).
- The daily tip can wrap to two lines instead of being cut with an ellipsis
  (P3-02).
- Categories: the "applies to N transactions" line is hidden when the count is
  zero, where it read "applies to 0 transactions" (P3-03).
- The crash log shows "Getting the log ready..." under the spinner instead of a
  bare circle, and the previous-backups card says "Loading your backups..."
  instead of "..." (P3-05, P3-11).
- Unread messages use the same long date as the log (P3-06).
- Message sources: a "Source type" label above the segmented control, and room
  around the delete icon (P3-07).
- Voice memory: a deleted wallet reads "Wallet removed" instead of "?" (P3-08).
- Reminders: the explanation sits above the "add a question" row, not below it
  (P3-10).
- Wallets: the kind only shows when it is not the default wallet (P3-13).

## 310 - the P2 review notes

Sixteen of the twenty P2 notes from the layout review, all shape and wording:

- Page padding is 14 horizontally everywhere (wallets, debts, reminders, add,
  legal, home were 16 or 12) with `dockBottomPad` at the bottom.
- Categories: "أخرى" shows once instead of twice, and "built-in categories" is a
  group header instead of a screen header that walked back when tapped.
- Notification apps: the row toggle is the same switch as the two above it, and
  the empty-state line is a whole sentence in Arabic like the English one.
- Voice memory: "clear all memory" is a red row, the same shape as the settings
  wipe, instead of a red outlined button.
- Log: the day total sits on a tinted strip in small type, so it no longer reads
  like a transaction amount.
- About: the app icon is a flat accent colour (no gradient).
- Consent: the checkbox sits right under the text and the button follows the
  content instead of a full-screen gap.
- Salary: a line explains what salary does when it is off, and save sits under
  the content instead of at the bottom of the screen.
- Accounts: the account card is four tighter rows with the same information, and
  the family report names each number (income, expense).
- Add: the note, payee and tags fields carry icons like the category and wallet
  rows, so the details card is one grid.
- Month report: "close" is a slim text button under the export button.
- Bank messages: the intro is two lines instead of five, with the detail moved to
  Help & support.
- Bank banner: `EdgeInsetsDirectional` instead of left/right (RTL).

## 309 - one icon family

- Every Material icon is gone: 46 usages across 7 files now use `CupertinoIcons`
  (`Icons.check_rounded` -> `CupertinoIcons.checkmark`, `Icons.mic_rounded` ->
  `mic_fill`, and so on). `test/icons_guard_test.dart` fails if a Material icon
  comes back.
- Biometrics had no Cupertino glyph, so the fingerprint is drawn in
  `app_icons.dart` (`FingerprintIcon`, a CustomPainter on a 24x24 grid at the
  app's 1.8 stroke) and used on the lock screen and in the lock options row.
- Six icons kept their meaning but changed shape, on purpose: the wallet is a
  card, blur is a dot grid, cloud upload is an upload arrow, translate is letters,
  backup is a looping arrow, auto-brightness is a sun.

## 308 - finish: design tokens, a changelog in About, and the 31st

- Design tokens are the single source for type sizes, corner radii and spacing.
  1344 hand-written values that matched an existing token were replaced across 63
  files (`fontSize: 14` -> `Fs.bodyS`, `BorderRadius.circular(14)` -> `Rd.l`,
  `EdgeInsets.all(16)` -> `Sp.x16`). Same pixels: eight screens rendered before and
  after are pixel-identical, and `test/tokens_guard_test.dart` fails if a
  tokenisable literal comes back. Colours are not in this phase.
- About lists the last ten phases under "What's new" (`lib/core/util/changelog.dart`).
- A bill due on the 31st in a 30-day month is due on the 30th, and on the 28th
  (29th in a leap year) in February, instead of rolling into the next month
  (`billDueIso`).
- R8, resource shrinking and the Play bundle were already configured in the build
  workflow; nothing about signing changed.

## 307 - feel: one empty state, lazy lists, one retry rule

- One empty state for the whole app: `EmptyState`. Three screens had made their
  own shape (a grey row in categories, a hand-built card in notification apps, a
  bare line of text inside a card for bills and goals); they all use the shared
  widget now. Reports also got a real empty state: a period with no transactions
  shows one message instead of four rows of zeros (review note P2-18).
- The pending SMS list builds lazily (`SliverList.builder` inside a
  `CustomScrollView`), so a long inbox no longer builds every card up front.
- `lib/core/util/retry.dart` is the single place that decides whether an error is
  worth retrying (`isRetryable`) and retries it (`withRetry`). Drive list, upload,
  download and delete use it instead of failing on the first hiccup or swallowing
  the error.
- The first frame was already covered (276/284); the remaining white flash before
  Flutter starts is the Android launch theme, which lives in the generated
  `android/` folder and is branded by the build workflow - not part of this phase.

## 306 - data safety

- A failed save now returns `false` from `Store.saveNow`, `flushPending`, `retryNow`
  and `writeProfile` instead of being swallowed, and sets the same "couldn't save"
  state the top banner shows. Saving a family profile and the profile list used to
  fail in total silence (`writeProfile`, `Profiles.saveMeta`).
- A damaged data file is moved aside to `.bad` (rename, then copy as a fallback).
  If both fail, saving is blocked entirely so the first autosave cannot write an
  empty file over the user's data: the app stays readable and the banner says so,
  with two choices - restore a backup, or start empty (with a confirmation).
- Reading a family profile no longer treats a damaged file as a missing profile.
- Pending writes are also flushed on `detached`, not just paused/inactive/hidden.
- One undo bar now covers category delete, goal delete, clearing the pending SMS
  list, dismissing a message and deleting a message source. The undo restores the
  whole previous state for these, including the budget and the transactions that
  moved with a deleted category.
- `Store.dirOverride` / `resetForTest` are test-only seams (`@visibleForTesting`),
  not reachable from any screen or setting.

## 305 - the month follows the real calendar

- "Starts on 31" now means the 31st. Before, `periodOf` clamped the start day to
  30, so picking 31 quietly started the month on the 30th even in a 31-day month.
  Now a 31-day month starts on the 31st, a 30-day month on the 30th, and February
  on the 28th (29th in a leap year). `lib/core/logic/finance.dart`
- The bill-reminder day and `billDueIso` dropped their own `< 30 ? x : 30` cap for
  the same rule (`reminders.dart`, `plan_logic.dart`), so the notification and the
  due date agree with the period.
- Periods stay contiguous: no gap and no day counted twice. `test/period_test.dart`
  covers February 28, February 29 in a leap year, a 30-day month, a 31-day month,
  36 consecutive periods, and every bill day 1-31 over two years.
- Only people who picked 31 see a difference: their period start moves one day
  later in 31-day months, and the 30th of those months (7 days a year) now falls
  in the previous period. No stored data changes; totals for a year are the same.

## 303 - settings in four groups, money moves into the account

- Settings is four labelled groups now: recording, notifications & bank,
  appearance & data, about. The name row sits on its own above them (iOS style)
  and opens the account screen.
- The money group (currency, start day, week start, tithe) and account & security
  (lock, family accounts, salary) moved into the account screen, so a setting
  lives in one place only. Currency, start day and tithe used to be in both
  screens with two different row styles; now they are one group of `SettingsRow`.
- Every destination is unchanged; the only visible behaviour change is the start
  day stepper now allows 1-31 everywhere (the account screen copy stopped at 28).
- The wallet kind "محفظة" is now "محفظة إلكترونية" (en: E-wallet). The kind is
  stored as the key `wallet` in `extra['kind']`, never as the Arabic label, so
  old wallets show the new name with no migration and no data touched.
- `_WeekStartSheet` became public `WeekStartSheet` so the account screen reuses
  the same sheet.

## 302 - one word for a transaction, one for a wallet

- P1-01: a transaction is called "عملية" everywhere now. "معاملة" and "حركة"
  are gone from the labels that name the user's own records (log empty state,
  delete dialog, backup summary and its three confirmations, import counts,
  backup nudge, category delete, the Excel sheet name, the notification toggle).
  "حركة فلوس" stays only where it describes what a notification looks like, not
  the record itself. English already said "transaction" and now the notification
  toggle does too.
- P1-02: the money container is "محفظة" everywhere: the wallets screen title,
  add/delete, the add-wallet sheet title and its button, the FX sheet, and the
  transfer chooser. "حساب" stays only for a profile account (الحسابات والعائلة)
  and for a wallet *kind* (حساب بنكي).
- P1-04: the bank-SMS screen showed "مفيش رسائل في الانتظار" under "محافظ البنك"
  when there were no wallets, and the same sentence again under "في الانتظار".
  The wallets section now says it has no wallets yet.
- P1-05: transfer needs two wallets. With none the button is gone; with one it
  is greyed out with a line under it saying what is missing.
- Two new strings: `sms_wallets_none`, `wal_transfer_need2`.

## 301 - the last hand-written version number is gone

- The help screen footer said "My Cash · 1.0" because the number was typed into
  `help_screen.dart`. It now reads the same two constants as "about":
  `الإصدار`-style footer `My Cash · 1.1.0 · 301`.
- New `test/version_guard_test.dart`: it reads every file in `lib/ui` and fails
  if any quoted text contains a version-shaped number (`1.0`, `1.1.0`, `v2`).
  It found exactly one place (the help footer) and nothing else; `${...}` code
  inside a string and percentages like `2.5%` are not counted.
- The guard runs with the rest of the suite, so a hand-written version in a
  screen cannot ship again.

## 300 - the version in "about" comes from pubspec

- The about screens said "Version 1.0 · phase 240" because both numbers were
  typed into the code and the last manual update was phase 240. The line now
  reads `الإصدار 1.1.0 · 300`, and both numbers live in one place:
  `lib/core/util/build_info.dart`.
- A "Stamp build info" step in the build workflow rewrites those two constants
  from `version:` in pubspec.yaml on every run, so the app cannot show a stale
  number again. The workflow file is uploaded separately (build-apk-300.yml).
- `test/build_info_test.dart` fails if the constants and pubspec.yaml disagree,
  so a manual build is caught too.
- Rule from now on: the version shown in "about" is part of every phase; the
  workflow sets it, and the test guards it.

## 299 - settings in six groups

- The settings screen is six labelled groups instead of nine unlabelled cards:
  account & security, money, recording, notifications & bank, appearance & data,
  about. Each group is 3-5 rows; nothing new was added to a row.
- The profile card is no longer a card of its own: the name is the first row of
  account & security and opens the same profile screen.
- Monthly report, help and the tour are reachable from the first screen;
  recent errors moved from the middle of the list to the bottom of "about".
- New `IosGroupHeader` (plain grey group title) in `lib/ui/ios_list.dart`;
  it is not `IosSubHeader`, which draws a back chevron.
- Every row keeps its old destination.

## 298 - one line for the reason, and it names the right thing

- The speech sheet said two things at once: "no voice on this device" and "the
  bridge is missing from this build". The grey line now appears only when the
  phone really has no Arabic voice (`no_language` / `missing_data`); for a
  missing bridge, a dead engine or an unknown error the sheet shows one red line
  naming that cause and nothing else.
- The switch keeps the position the user left it in until the check finishes,
  then closes itself if the reply cannot work.
- No new strings.

## 297 - a silent failure is no longer silent

- The spoken reply now reports why it did not speak. `Tts.check()` returns a
  reason instead of a bool: missing bridge (this build has no TTS bridge),
  engine did not start, no voice for the language, or unknown error. The Kotlin
  side returns the reason too (`init_failed`, `no_language`, `missing_data`).
- The setting shows it: when the reply cannot work, the sheet says "الرد الصوتي
  مش شغال: <السبب>" in red under the switch, and the switch sits off.
- After a save the closing message says what happened: "سجلت 3 · اتكلمت" or
  "سجلت 3 · الصوت مش متاح", so silence is never ambiguous.
- New strings in ar and en: tts_why, tts_r_bridge, tts_r_engine, tts_r_lang,
  tts_r_other, tts_spoke, tts_no.
- Four tests cover the four failures and the working path.

## 296 - the app answers out loud

- New Kotlin bridge `native/tts/TtsBridge.kt` on the phone's own speech engine
  (`android.speech.tts`): `available`, `speak`, `stop`. No package, no voice
  files, nothing added to the APK except the glue. `native/tts/install.py`
  installs it the same way the voice and SMS bridges are installed.
- The manifest now declares `android.intent.action.TTS_SERVICE` in `<queries>`,
  which Android 11+ requires before an app may talk to a speech engine.
- After a voice entry is saved, the app says what it saved: "تمام، سجلت ألف
  جنيه سلفة لمندي" / "تمام، سجلت خمسين جنيه أكل". The name comes from the
  payee already stored on the transaction, so nothing new is saved.
- Amounts are spoken as words, not digits, because many engines read "1000"
  digit by digit.
- The language is checked before anything is spoken. If the phone has no voice
  for it, the reply stays silent and the setting says so once; nothing throws
  and saving is never affected.
- The listener is stopped before speaking, because speaking while listening
  fights over the microphone.
- New setting "الرد بالصوت", off by default.
- New strings in ar and en: tts_title, tts_on, tts_on_sub, tts_off_sub,
  tts_again, tts_val_on, tts_val_off.

## 295 - a calmer bubble, a clearer dock, and the same teardown bug twice

- The bubble that follows the finger grew by 1.39 (78/56); it grows by 1.14
  (64/56) now, and the tab it sits on grows 1.08 instead of 1.2. Pressing still
  reads as pressing, it just no longer swells.
- The dock bar is glass now in the same way the + button reads: the tint over
  the blur drops from 50% white to 30%, so what is behind it shows through, and
  the hairline is the button's 1.4px white instead of a 1px black. The blur is
  still a BackdropFilter inside the bar's ClipRRect only, never the whole
  screen, and it still switches off with "إيقاف التمويه" or low performance.
- `row_drop.dart` had the same lazy-AnimationController-in-dispose bug as
  `row_flash.dart` did in 293. Fixed the same way, with a test that mounts a row
  and removes it before it ever drops.
- The three home widgets (bank-SMS banner, question of the day, subscriptions
  alert) were already wired: `HomeWidgets` defaults all three to off and the
  toggles live in Appearance > Home widgets. Nothing to change; the stills prove
  they render when switched on.

## 294 - the unread bank list keeps no text at all

- An unreadable message from a sender you track now stores the sender and the
  time only. The 120 characters are gone from storage, from the screen and from
  the tests, so nothing of the message body reaches the disk.
- `sms_local` on the bank-SMS screen says so again ("نص الرسالة نفسه مش
  بيتحفظ"), and the list's own description says what is kept and that the text
  is why it is not shown.
- The wipe behaviour is unchanged and still correct: receipts, voice notes and
  the Drive password go for good, the ledger and settings come back on undo.

## 293 - a row that never flashed, and the calculator that was already there

- `row_flash.dart` built its AnimationController lazily, so a row that never
  flashed was disposed before the controller existed and `dispose()` created it
  on a widget that was already out of the tree. It is created in `initState` now
  and disposed in `dispose`, and two tests mount the row, remove it before it
  ever flashes, and remove it after a flash.
- The amount field already had a calculator (269): `core/logic/expr.dart` parses
  + - * / with Arabic digits, the Arabic decimal mark, × ÷ and a comma, and the
  field has a "=" button. Found and fixed a real bug in it: `normalizeExpr`
  built the normalised string and then returned the original, so "1,200+50" and
  "12,5+0,5" returned null inside an expression (the field then fell back to 0
  and the save said "enter an amount"). Both work now.
- Added a preview line under the amount field: while the text is a valid
  expression it shows "= 155 ج.م" before pressing "=". A broken expression shows
  nothing and leaves the text exactly as typed.
- Tests: 5 for the calculator (operations and order, Arabic input, broken input
  returns null, when the "=" appears, result text) and 2 for the row flash.

## 292 - your own categories (audit item 19)

- You can add a category with a name, an icon, a colour and a type (expense,
  income, or both). Built-in categories stay as the seed and are listed read
  only at the bottom of the screen.
- Renaming a category rewrites everything that points at the old name in the
  same save: the transactions, the split parts inside them, and the budget key.
- Deleting asks what happens to the transactions first. They move to a category
  you pick or stay uncategorised, and the budget moves with them.
- The category picker shows "تصنيفاتك" above the built-ins and has a shortcut to
  the manage screen. Settings has a "التصنيفات" row with the count.
- Storage is `rest['cats']`, which the schema bump in phase-283 already seeded,
  so no migration. The list is read from the state rather than a global, so a
  restore or a second AppData cannot leak categories between them.
- New strings in ar and en: cat_manage, cat_manage_sub, cat_add, cat_edit,
  cat_name, cat_icon, cat_color, cat_kind, cat_kind_both, cat_del, cat_del_q,
  cat_del_move, cat_del_none, cat_del_go, cat_name_taken, cat_saved,
  cat_manage_short, cat_none_yet, cat_builtin, cat_mine, cat_usage.
- No new haptics.

## 291 - the design tokens reach the biggest screens (audit item 22)

- `commit_pages`, `home_extras`, `reports_screen`, `appearance_screens` and
  `add_screen` now use `Fs.*` and `Rd.*` wherever the token value is exactly the
  number that was there. That is 67 font sizes and 31 radii swapped for names,
  with the numeric value unchanged, so nothing moves by a pixel: a test compares
  the value multisets of the old and new files and another guards the raw
  numbers from creeping back.
- Deliberately left alone: the half-point sizes (12.5, 11.5, 13.5, 14.5, 15.5,
  9.5) and 18/19/22/26/38, plus radii 2, 3, 6, 7, 9, 11, 13, 19, 20, 30. Snapping
  those changes pixels and each one needs a look on the phone; they are the next
  pass, not this one.
- No new haptics.

## 290 - a screen reader can find its way around (audit item 20)

- The + button has a name and a role ("إضافة عملية"), and the four dock tabs read
  as buttons with their label and their selected state, without saying the label
  twice.
- Both custom switches (IosSwitch, Sw2) now expose on/off state, so TalkBack says
  "on" or "off" instead of just "button".
- Toasts are a live region, so a success or error message is announced when it
  appears instead of never being read.
- The 18px receipt and voice-note icons, the back chevron and the previous/next
  arrows on reports have labels. A transaction row says what a tap and a long
  press do.
- Six new strings in ar and en: a11y_back, a11y_prev, a11y_next, a11y_receipt,
  a11y_voice, tx_row_hint. No visible text changed, only what is spoken.
- No new haptics.

## 289 - polish (audit batch 6, part one: items 21, 24, 25)

- Secondary grey is readable now. `mut` in the two light palettes went from
  #8E8E93 (2.8:1 on the page, 3.3:1 on white) to #6B6B70 (about 4.6:1 and
  5.4:1), which is where captions, notes and dates actually live. The dark
  palette is unchanged, and a test measures the ratio.
- The receipts screen is a CustomScrollView with one sliver grid per month, so
  tiles below the fold are no longer built, and each photo decodes at tile size
  (`cacheWidth`) instead of its full resolution. A missing photo still shows the
  placeholder, and the full-screen viewer in `attach.dart` now has one too
  instead of a red box.
- Home and the log no longer re-filter, re-sort and re-group the whole ledger on
  every build: the result is memoised on the identity of the transaction list
  (which every write replaces) plus the active filter, and the log's search box
  waits 200ms after the last keystroke.
- No new haptics.

## 288 - a bank message we cannot read no longer disappears (audit item 18)

- A message from a sender you track that the parser cannot read used to vanish
  without a trace, so a parser bug looked like the app ignoring the bank. Now
  the last 20 of them are kept (sender, time, first 120 characters) under
  "رسائل مقدرناش نقراها، N" on the bank-SMS screen, and each one has "تجاهل"
  and "أضف يدويًا" (the second opens the add sheet with the amount field
  focused).
- Only senders you selected are kept. The list is capped at 20, drops the
  oldest, and is wiped by "امسح كل اللي اتخزن" and by "امسح كل البيانات".
- The privacy line on the same screen now says the first 120 characters of an
  unread message are stored, because they are. The full text is still never
  saved.
- No new haptics.

## 287 - small fixes, and the truth about undo after a wipe (audit batch 5)

- Budget alerts respect the reminders switch. Before this, turning reminders off
  still let "you are near your budget" through, because that path called the
  immediate show directly.
- A pasted "1,200" is 1200, not 1.2. The amount parser now decides whether a
  comma is a thousands separator or a decimal point (and handles a European
  paste like 1.200,50). The same rule applies inside the expression field.
- An automatic Drive backup that fails because there is no connection says so
  ("مفيش نت — النسخة هتشتغل أول ما الشبكة ترجع") instead of "backup failed".
- "امسح كل البيانات" now says exactly what does not come back. Receipt photos,
  voice notes and the saved Drive password are deleted for good; the undo bar
  restores the ledger, the wallets, the settings and the lock, but not those
  three. The button copy and the undo label say that, and a test creates a fake
  receipt and a fake voice note, wipes, undoes, and asserts the two files are
  still gone while the transactions are back.
- Item 18 (keeping bank messages the parser could not read) is not in this zip;
  it lands on its own next.

## 286 - settings, week start, plurals, and a real reset (audit batch 4)

- New "المال" group at the top of Settings: currency, first day of the month,
  week starts on, tithe. They were only reachable through the profile screen's
  "بياناتك", which nobody would guess. The profile rows stay as shortcuts.
- The first day of the month can now be 1..31 instead of 1..28, so a salary on
  the 30th can be set. Existing users keep the day they had.
- New setting: first day of the week (default Saturday in Arabic, Monday in
  English, which is what each language's calendar looks like). The log's month
  grid and its weekday header follow it. Stored as `weekStart` in settings.
- The language picker offers Arabic and English only. The other five were 16%
  translated and the rest silently fell back to English; the maps are still in
  the file for whenever they are finished. Anyone who was on one of the removed
  languages comes back to English, not to Arabic.
- Voice entry uses the right recognition locale per language instead of always
  asking for Egyptian Arabic.
- Arabic counts are grammatical: "٤ عمليات", "١١ عملية", "٢١ يوم", "يومين"
  instead of "٤ السجل" and "٥ يوم". English keeps its plural.
- "امسح كل البيانات" in Settings, at the bottom: offers "اعمل نسخة الأول",
  then asks the user to type امسح, then wipes the ledger, the settings, the lock
  (PIN and fingerprint), the Drive backup password and the receipt and voice
  files, and leaves the undo bar so it can be taken back in the same session.
- Tests for the plural forms, the week-start default per language, the language
  fallback and the new settings key not leaking into `rest` (36 tests now).

## 285 - tabs keep their place, and the back gesture moves to the right edge (audit batch 3)

- Switching tabs no longer destroys the screen. The four tabs are built once and
  kept in an `IndexedStack`, so the log keeps its day filter, its search text and
  its scroll position, and the home and reports screens stop rebuilding from
  scratch on every switch. The dock's "tap the open tab to jump to the top"
  still works: each tab has its own key, so it scrolls the tab you are looking
  at instead of the first list in the tree.
- The back gesture now lives on the trailing edge: the left in English, the right
  in Arabic, which is where an RTL system puts it. The drag threshold flips with
  the direction too, so it is a pull towards the middle, not a push.
- No new haptics. The audit suggested adding them to save, delete and the swipe
  threshold; the standing rule is no new haptics, so nothing was added.
- Fixed a latent bug the tab change exposed: the card carousel created its
  animation controller lazily, so a carousel that never moved tried to create it
  inside `dispose()`, which is an assertion in debug builds. It is created in
  `initState` now.
- The fourteen screens the audit listed already have a back button: every one of
  them renders `IosSubHeader`, which puts a round chevron on the leading edge
  that pops the page. Nothing was changed there.

## 284 - nothing typed is lost, nothing stuck on a spinner (audit batch 2)

- The add form and the edit sheet no longer close silently once you have typed
  something. The barrier tap, the drag down and the system back button all go
  through one check: if the form differs from how it opened, an iOS alert asks
  "تسيب العملية دي؟" with "سيبها" and "كمّل". A form that opened pre-filled and
  was not touched still closes with one tap.
- Boot no longer shows an endless spinner. A failed load now shows a short card
  with "جرّب تاني", and the error is written to "الأخطاء الأخيرة" as kind `boot`
  before the screen appears. The card touches no data.
- Importing a backup checks the size first (10 MB) and reads the file from its
  path instead of loading it into memory at pick time, so picking a video by
  mistake says "الملف ده كبير أوي" instead of killing the app.
- Microphone and camera refusals now say which permission is off and offer
  "افتح الإعدادات" next to the message, instead of a dead button or a generic
  "can't open that image".
- New widget tests for the discard guard: a typed entry survives a barrier tap,
  "كمّل" keeps the sheet, "سيبها" closes it, and an untouched sheet still closes
  in one tap (29 tests in total now).

## 283 - money tells the truth (audit batch 1)

- Deleting a wallet no longer loses money. The app counts the transactions on
  the wallet first: an empty wallet deletes as before, and a wallet with
  transactions asks where they go, or lets them stay in the log with no wallet.
  Both paths are undoable from the bar, and the undo restores the wallet and the
  wallet ids of every transaction it touched.
- A transaction belongs to the wallet written on it and to nothing else. Before
  this, a transaction with no wallet was counted on the first wallet, so
  reordering or deleting wallets moved money between them.
- Stored data changes meaning, once, on upgrade (file shape 3): a transaction
  whose wallet no longer exists becomes "no wallet" and stops counting in any
  wallet balance, and a transaction with no wallet at all is attached to the
  first wallet, which is exactly where it was already being counted. No balance
  moves on upgrade because of this. `rest['cats']` is seeded empty for the
  custom categories coming next, so that will not need a second migration.
- Foreign-currency amounts show their own currency and the converted value:
  "100 USD" with "4,800 ج.م" under it, instead of "100 ج.م". Every total (day
  net, log footer, grouped rows, receipts months, reports, the rule screen,
  budget alerts, the tithe and the loan estimate) now adds the base-currency
  value, and a foreign transaction with no saved rate is marked "بدون سعر" and
  left out of the sums instead of being added as if it were in the base currency.
- The split sheet refuses to close while the parts do not add up to the amount,
  or while a part has an amount and no category. Before this, "Done" dropped the
  missing part and the saved transaction quietly became the smaller sum.
- New tests for the migration, the wallet balances, the money labels and both
  wallet-delete paths (27 tests in total now).

## 282 - the first Kotlin build, and the legal text catches up

- Build fix. The Kotlin had never been compiled until now, and the SMS channel
  block referenced Manifest without an import: the SMS installer added its
  imports only when the Flutter imports were missing, and the notification
  installer had already added those, so the whole import list was skipped.
- Every installer now ensures its own imports one by one, never twice, and the
  SMS block names android.Manifest in full so it needs no import at all.
- New native/check_kotlin.py: a static check that fails on a missing import or
  an R.x.y that does not exist in res, and runs before Gradle, so a mistake like
  this one is caught in seconds instead of after seven minutes of compiling.
- Privacy policy, in-app text: the "no internet" section now names the three
  paths (Drive backup, the device's own speech recognition during voice entry,
  and links the user opens), and a new section says plainly that the backup file
  exported by hand is not encrypted and that the user picks where it goes.
- Policy version 3, so the consent screen appears once more on the next open.

## 281 - what the notification listener actually keeps

- The notification listener now decides before it reads: with capture switched
  off it returns without touching the notification at all, so nothing is
  written, not even an app name.
- An app you have not selected contributes its package name and label only.
  Its notification title and body are never read, never stored.
- Apps you do allow keep their title and body in a local queue, last 200,
  drained when you open the app. No network, no Firebase.
- Switching capture off erases the queue and the list of seen apps.
- Upgrading from an earlier build wipes anything stored under the old, wider
  rules once, before the first read.
- A new row, "امسح كل اللي اتخزن", erases both on demand and confirms with a
  short toast.
- Before the Android access screen there is now a one-sheet disclosure: what is
  read, that it happens in the background, what is kept and for how long, how to
  stop and erase, then a confirm button that opens settings.
- Tests for the Dart side of that gate: capture off drains nothing, a picked set
  travels to the service, switching off wipes, seen apps are recorded with no
  text.

## 280 - backup and restore, local error log, CI checks

- Import from a file now tells three failures apart instead of one generic
  message: an empty file, a damaged file, and a file that is not a MyCash backup.
  Nothing is written before the confirmation preview.
- The restore preview always shows what will arrive (transactions, categories,
  wallets) and says so when the file comes from an older version.
- A one-time, dismissible card on Home offers a backup once the ledger passes 50
  transactions and no backup has ever been made.
- New `lib/core/log/`: a local error log. Uncaught Flutter errors and unhandled
  async errors are appended to a bounded, rotating file with the device model,
  Android version, app version and versionCode. Long digit runs are masked out of
  the message before it is written; nothing from the ledger is logged.
- New "الأخطاء الأخيرة" screen in Settings: the last 20 errors, tap for the
  stack, a share button and a clear button. No network, no crash-reporting SDK.
- New `native/dev/`: a small channel that reports the device model and the real
  versionName/versionCode (which CI computes) to the error log.
- The workflow runs `flutter analyze` (errors only) and `flutter test` before
  building; the existing lint notes do not fail the build.
- `dev_dependencies: flutter_test` added for the new tests (dev only, nothing in
  the APK). Ten unit tests cover the import kinds and the log's scrubbing and
  round-trip.
- Version and build number bumped to `1.1.0+280`.

## 279 - capture from notifications (Play bundle reads notifications only)

- New `lib/core/notif/`: capture from notifications - the bridge to the Android
  listener, parsing of a notification into a suggestion, duplicate detection
  against the ledger and the pending list, a category guess from history, and the
  list of apps the listener has actually seen.
- Home banner shows the merchant next to the amount, marks a duplicate, and has
  تأكيد / تعديل. One tap confirms only when the category is already known from
  history; otherwise it opens the review sheet.
- New screen "التطبيقات اللي أسجل إشعاراتها": "كل التطبيقات" plus a row per app,
  an empty state that says the list fills itself, a notification-access card with
  a شغال / مقفول line that re-checks when the app comes back, and a capture
  on/off switch. Reachable from Settings; nothing pops up on launch. No
  QUERY_ALL_PACKAGES and no notification permission in the manifest.
- New `native/notif/`: NotificationListenerService + bridge + installer. The
  service stores raw notification text only; every filter decision is in Dart.
- The installers now attach their MethodChannel inside an existing
  `configureFlutterEngine` instead of replacing it, so the widget, voice, notif
  and sms channels all survive whatever order they run in. They also handle the
  braceless `class MainActivity : FlutterActivity()` that flutter create makes.
- New `native/sms/uninstall.py`: removes the SMS permissions, receiver and
  channel from the source before the Play bundle is built.
- The SMS installer's light-splash step is now opt-in (`MYCASH_LIGHT_SPLASH=1`)
  so it cannot repaint the brand splash step.
- R8 keeps any NotificationListenerService and BroadcastReceiver subclass.
- Two behaviours, one codebase: the APK reads bank SMS directly; the Play bundle
  reads notifications only and carries no SMS permission.
- Version and build number bumped to `1.1.0+279`.

## 278 - release build

- Release builds are signed with an upload keystore that lives in GitHub secrets,
  with the debug keystore as the fallback when the secrets are absent.
- Every run produces two artifacts: an `.aab` for Google Play and an `.apk` for
  installing directly on the phone. `mapping.txt` is uploaded too.
- R8/minify is on for release with conservative rules in
  `native/proguard-rules.pro`; resource shrinking stays off.
- `versionCode` is computed in CI (1000 + workflow run number) so it rises on
  every upload; the `+N` in `pubspec.yaml` is ignored at build time.

## 1.1.0+277 - design tokens and one icon family

- New `lib/core/theme/tokens.dart`: spacing (`Sp`), radius (`Rd`) and font size
  (`Fs`) constants. Values are identical to the numbers they replace, so nothing
  moves on screen.
- Screens read from the tokens instead of raw numbers: `ios_feedback.dart`,
  `status_bar.dart`, `voice_memory_screen.dart`, `sms_screen.dart`,
  `wallets_screen.dart`.
- Material icons replaced with Cupertino icons in eleven files: `voice_sheet.dart`,
  `sms_sheets.dart`, `split_sheet.dart`, `commit_pages.dart`,
  `reminders_screen.dart`, `voice_memory_screen.dart`, `wallets_screen.dart`,
  `kit.dart`, `profiles_screen.dart`, `export_sheet.dart`, `sms_screen.dart`.
- Version and build number bumped to `1.1.0+277`.
- Still Material (47 icons in 6 files, next pass): `add_screen.dart` (15),
  `appearance_screens.dart` (13), `onboarding_screen.dart` (13),
  `app_lock.dart` (3), `attach.dart` (2), `settings_screen.dart` (1).

## 276 - launch, long lists and retry

- No blank frame on launch: the first screen paints from the saved data.
- Long lists (log, wallets, plan) build lazily; the home screen does less work
  per frame.
- Retry buttons on the failures that can be retried (save, load, export).
- Empty states that were bare text now use the shared `EmptyState` widget.

## 275 - data safety and undo

- A failed save is visible and can be retried; a change is never dropped silently.
- A corrupt data file is kept as `.bad` and the app shows a banner with a restore
  path instead of an empty app.
- Pending writes are flushed when the app goes to the background.
- One undo stack with an inline undo bar, used by every destructive path
  including the wallet confirm.
- Restoring a backup shows a preview before it replaces the data.

## 274 - voice dialogue, learning and corrections

- The parser learns from corrections the user makes after saving.
- Follow-up turns ("وبعدين؟", "امسح") keep the sentence in context.
- Corrections taken from the review sheet feed the learned sentence table.

## 273 - voice lexicon

- New `lib/core/logic/voice_lexicon.dart`: Egyptian-Arabic words for merchants,
  categories and filler; the parser reads from it.

## 272 - home logic and profile screen

- Home calculations moved out of the widget into `lib/core/logic/home_logic.dart`.
- New profile screen.

## 271 - multi-currency

- A transaction keeps its original currency and amount next to the base-currency
  value; the FX sheet sets the rate used for the conversion.

Phases 268-270 were earlier fixes and internal work and are not itemised here.
