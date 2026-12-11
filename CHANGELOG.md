# CHANGELOG

All notable changes to My Cash Tracker. One entry per phase; the build number in
`pubspec.yaml` follows the phase number.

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
