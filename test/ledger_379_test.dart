import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/reports_screen.dart';

/// (379) منتقي الشهر في السجل = نفس منتقي التقارير، والسالب بعلامة في الأول.
AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(
          id: 'a1',
          type: 'expense',
          cat: 'أكل',
          amt: 500,
          note: 'سوبر ماركت',
          date: d(1),
          t: 720,
          w: 'w1'),
      Tx(
          id: 'a2',
          type: 'income',
          cat: 'مرتب',
          amt: 8500,
          note: 'مرتب',
          date: d(10),
          t: 600,
          w: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: 1000),
      Wallet(id: 'w2', name: 'بنك', open: 5000)
    ],
    rest: {'tourDone': true},
  );
}

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF4F7CFF), Color(0xFF7C5CFF)],
            child: w!,
          ),
        ),
        home: const Scaffold(body: LogScreen()),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('379 السالب: العلامة في الأول دايماً', () {
    // (402) الميكانيزم اتغيّر من LRM لجزيرة LTR (U+2066…U+2069) لأن LRM
    // مش كفاية مع الأرقام العربية-الهندية. القاعدة زي ما هي: العلامة الأول.
    expect(fmtNum(-500), '\u2066-500\u2069');
    expect(fmtNum(500), '500');
    expect(fmtNum(-1234.5), '\u2066-1,234.50\u2069');
  });

  testWidgets('379 منتقي شهر السجل هو منتقي التقارير نفسه', (t) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 2400);
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 600));
    final pill = find.byKey(const ValueKey('ledger-month-picker'));
    // ignore: avoid_print
    print('PILL|found=${pill.evaluate().length} rect=${pill.evaluate().isEmpty ? '-' : t.getRect(pill.first)}');
    await t.tap(pill, warnIfMissed: true);
    await t.pump();
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    // ignore: avoid_print
    print('SHEETS|${find.byType(BottomSheet).evaluate().length}');
    expect(find.byType(ReportRangeSheet), findsOneWidget,
        reason: 'نفس الشيت المشترك، مش نسخة تانية');
  });
}
