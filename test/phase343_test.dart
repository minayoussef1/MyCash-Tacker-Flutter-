import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/settings_screen.dart';
import 'package:mycash/ui/shell.dart';

// (343) الشل: الرئيسية بس في أول فريم، وباقي التابات بتتبني أول زيارة (أو في
// الخلفية بعد أول فريم)، وبعد كده بتفضل عايشة.
AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [
        Tx(id: 'a1', type: 'expense', cat: 'أكل', amt: 180, note: 'سوبر ماركت', date: '2026-12-03', t: 720, w: 'w1'),
        Tx(id: 'a2', type: 'income', cat: 'مرتب', amt: 8500, note: 'مرتب', date: '2026-12-01', t: 600, w: 'w2'),
      ],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000), Wallet(id: 'w2', name: 'بنك', open: 5000)],
      rest: const {'tourDone': true},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF306B60), Color(0xFF25574E)],
            child: w!,
          ),
        ),
        home: const Shell(),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    digitStyle = 'western';
    noAnim = false;
    glassShaderOk = false;
    liquidGlass = true;
  });

  testWidgets('343 only Home is built on the first frame', (tester) async {
    await tester.pumpWidget(_app(_data()));
    await tester.pump();

    expect(find.byType(HomeScreen), findsOneWidget);
    // ولا واحد من التابات التانية اتبنى لسه
    expect(find.byType(LogScreen), findsNothing);
    expect(find.byType(SettingsScreen), findsNothing);

    // وبنسيب التسخين يخلص عشان مايفضلش مؤقت مفتوح
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  });

  testWidgets('343 a tab is built on first visit and stays alive',
      (tester) async {
    await tester.pumpWidget(_app(_data()));
    await tester.pump();
    expect(find.byType(LogScreen), findsNothing);

    await tester.tap(find.bySemanticsLabel('السجل'));
    await tester.pump();
    expect(find.byType(LogScreen), findsOneWidget);

    // نرجع للرئيسية: السجل بيفضل في الشجرة (الفلتر والسكرول ما بيضيعوش).
    // IndexedStack بيحط غير الظاهر في Offstage، فبنطلبه بـskipOffstage:false.
    await tester.tap(find.bySemanticsLabel('الرئيسية'));
    await tester.pump();
    expect(find.byType(LogScreen, skipOffstage: false), findsOneWidget);

    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  });
}
