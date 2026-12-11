# CHANGELOG

All notable changes to My Cash Tracker. One entry per phase; the build number in
`pubspec.yaml` follows the phase number.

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
