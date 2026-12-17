import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/util/format.dart';
import 'package:flutter/foundation.dart';
import 'package:mycash/core/log/crash_log.dart';
import 'package:mycash/core/log/fatal.dart';
import 'package:mycash/main.dart';

// (402) الشجرة الكاملة بتتبني من غير أي خدمة، فالتست ده هو الحارس اللي
// بيقول «التطبيق بيفتح» قبل أي zip.

AppData _data({
  String theme = 'auto',
  String lang = 'ar',
  int startDay = 1,
  bool empty = false,
  bool noWallets = false,
  bool hide = false,
  int? digits,
  num? amt,
}) {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: Settings(cur: 'ج.م', lang: lang, done: true, startDay: startDay, theme: theme),
    tx: [
      if (!empty)
        Tx(id: 'a1', type: 'expense', cat: 'أكل', amt: amt ?? 180, note: 'سوبر ماركت', date: d(0), t: 720, w: 'w1'),
      if (!empty)
        Tx(id: 'a2', type: 'income', cat: 'مرتب', amt: 8500, note: 'مرتب', date: d(10), t: 600, w: 'w2'),
    ],
    wallets: noWallets
        ? const []
        : const [
            Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000),
            Wallet(id: 'w2', name: 'بنك', ico: '🏦', open: 5000),
          ],
    rest: {
      'tourDone': true,
      if (hide) 'hide': true,
      if (digits != null) 'digits': digits == 1 ? 'arabic' : 'western',
    },
  );
}

/// (402) إقلاع حقيقي: الشجرة الكاملة (MyCashApp) زي ما main بيبنيها، في كل
/// شكل ثيم وكل حالة بيانات طرفية. التست بيفشل لو أي فريم رمى استثناء.
Future<void> _boot(WidgetTester t, AppData d, String label) async {
  t.view.devicePixelRatio = 3.0;
  t.view.physicalSize = const Size(393, 852) * 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
    child: const MyCashApp(),
  ));
  await t.pump();
  expect(t.takeException(), isNull, reason: 'إقلاع $label: أول فريم');
  await t.pump(const Duration(milliseconds: 400));
  expect(t.takeException(), isNull, reason: 'إقلاع $label: بعد ٤٠٠ms');
  await t.pump(const Duration(milliseconds: 800));
  expect(t.takeException(), isNull, reason: 'إقلاع $label: بعد ١٢٠٠ms');
}

void main() {
  // (402) شبكة الأمان نفسها: خطأ قاتل لازم يبان على الشاشة بنص وزرار نسخ،
  // مش يختفي. وPlatformDispatcher.onError لازم يكون متظبط بعد install.
  testWidgets('fatal error surface appears', (t) async {
    t.view.devicePixelRatio = 3.0;
    t.view.physicalSize = const Size(393, 852) * 3.0;
    addTearDown(t.view.reset);
    fatalError.value = null;
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(_data()))],
      child: const MyCashApp(),
    ));
    await t.pump();
    expect(find.byType(FatalSurface), findsNothing);
    fatalError.value = 'test failure line';
    await t.pump();
    expect(find.byType(FatalSurface), findsOneWidget);
    expect(find.text('test failure line'), findsOneWidget);
    expect(find.text('انسخ الخطأ'), findsOneWidget);
    fatalError.value = null;
  });

  test('crash log installs the platform handler', () {
    CrashLog.install();
    expect(PlatformDispatcher.instance.onError, isNotNull);
    final handled = PlatformDispatcher.instance.onError!(
        StateError('probe'), StackTrace.empty);
    expect(handled, isTrue);
  });

  testWidgets('boot auto', (t) => _boot(t, _data(), 'auto'));
  testWidgets('boot glass', (t) => _boot(t, _data(theme: 'glass'), 'glass'));
  testWidgets('boot glasslight', (t) => _boot(t, _data(theme: 'glasslight'), 'glasslight'));
  testWidgets('boot dark', (t) => _boot(t, _data(theme: 'dark'), 'dark'));
  testWidgets('boot empty', (t) => _boot(t, _data(empty: true), 'empty'));
  testWidgets('boot noWallets', (t) => _boot(t, _data(noWallets: true), 'noWallets'));
  testWidgets('boot hidden', (t) => _boot(t, _data(hide: true), 'hidden'));
  testWidgets('boot arabic digits', (t) => _boot(t, _data(digits: 1), 'arDigits'));
  testWidgets('boot startDay31', (t) => _boot(t, _data(startDay: 31), 'startDay31'));
  testWidgets('boot english', (t) => _boot(t, _data(lang: 'en'), 'en'));
  testWidgets('boot huge', (t) => _boot(t, _data(amt: 999999999), 'huge'));
}
