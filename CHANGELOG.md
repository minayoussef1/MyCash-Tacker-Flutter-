# CHANGELOG

All notable changes to My Cash Tracker. One entry per phase; the build number in
`pubspec.yaml` follows the phase number.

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
