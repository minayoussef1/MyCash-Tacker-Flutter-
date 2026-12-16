import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_icons.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/reminders_screen.dart';

// (342) الرئيسية بعد قرارات مينا: هيدر من غير صورة ولا تراجع، «الجاي قريب»
// كارت مطوي بدل صف، و«نصيحة اليوم» قسم لوحده بنص كامل.
AppData _data({bool withBills = true}) {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(
          id: 'a1',
          type: 'expense',
          cat: 'أكل',
          amt: 180,
          note: 'سوبر ماركت',
          date: d(0),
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
    rest: {
      'tourDone': true,
      'rem': {'on': true, 'daily': true, 'due': true, 'time': '21:00'},
      if (withBills)
        'bills': [
          {'id': 'b1', 'name': 'إنترنت وكهرباء', 'amt': 650, 'day': 18},
        ],
    },
  );
}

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
        home: Scaffold(body: HomeScreen(onGo: (_) {})),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    digitStyle = 'western';
    noAnim = false;
    glassShaderOk = false;
  });

  testWidgets('342 the header has no profile button and no undo',
      (tester) async {
    await tester.pumpWidget(_app(_data()));
    await tester.pump(const Duration(milliseconds: 400));

    // صورة البروفايل كانت AppIcon('person') في دايرة
    final header = find.byKey(const ValueKey('home-header'));
    expect(header, findsOneWidget);
    expect(find.descendant(of: header, matching: find.byType(AppIcon)),
        findsNothing);
    expect(find.descendant(of: header, matching: find.byType(BellButton)),
        findsOneWidget);
    // وزرار التراجع كان _UndoButton
    expect(find.byWidgetPredicate((w) => '${w.runtimeType}' == '_UndoButton'),
        findsNothing);
    // والجرس فاضل زي ما هو
    expect(find.byType(BellButton), findsOneWidget);
  });

  Future<void> pumpTall(WidgetTester tester, {bool withBills = true}) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(786, 3000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_data(withBills: withBills)));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('361 «بلوكات الشهر» شبكة ٢×٢ بالترتيب', (tester) async {
    await pumpTall(tester);
    final tr = const Tr('ar');

    final income = find.byKey(const ValueKey('home-tile-income'));
    final days = find.byKey(const ValueKey('home-tile-days'));
    final up = find.byKey(const ValueKey('home-tile-upcoming'));
    final fc = find.byKey(const ValueKey('home-tile-forecast'));
    for (final f in [income, days, up, fc]) {
      expect(f, findsOneWidget);
    }
    // التسميات من نفس مفاتيح الترجمة
    expect(find.text(tr.t('total_income')), findsOneWidget);
    expect(find.text(tr.t('days_left')), findsOneWidget);
    expect(find.text(tr.t('up_title')), findsOneWidget);
    expect(find.text(tr.t('fc_title')), findsOneWidget);

    final ri = tester.getRect(income);
    final rd = tester.getRect(days);
    final ru = tester.getRect(up);
    final rf = tester.getRect(fc);
    // صفين: كل صف بنفس الارتفاع، والتاني تحت الأول
    expect(ri.top, closeTo(rd.top, .5));
    expect(ru.top, closeTo(rf.top, .5));
    expect(ru.top, greaterThan(ri.bottom));
    // RTL: العنصر الأول (الدخل) على اليمين
    expect(ri.left, greaterThan(rd.left));
    expect(ru.left, greaterThan(rf.left));
    // نفس العرض
    expect(ri.width, closeTo(rd.width, .5));
    expect(ri.height, closeTo(ru.height, .5));
  });

  testWidgets('361 «أرقام» صفّين مجمّعين، والسهم على اللي ليه شاشة',
      (tester) async {
    await pumpTall(tester);
    final tr = const Tr('ar');
    final debts = find.byKey(const ValueKey('home-row-debts'));
    final week = find.byKey(const ValueKey('home-row-week'));
    expect(debts, findsOneWidget);
    expect(week, findsOneWidget);
    expect(find.text(tr.t('home_debts_title')), findsOneWidget);
    expect(find.text(tr.t('wk_title')), findsOneWidget);
    // الاتنين جوه جروب واحد (صفوف مجمّعة inset)
    expect(
        find.ancestor(of: debts, matching: find.byType(IosGroup)), findsOneWidget);
    expect(
        find.ancestor(of: week, matching: find.byType(IosGroup)), findsOneWidget);
    // (362) الصفين بقى لهم شاشة: الديون بيفتح الديون، والأسبوع بيفتح
    // التقارير على نفس الأسبوع — فالاتنين عليهم سهم.
    expect(find.descendant(of: debts, matching: find.byType(MockChevron)),
        findsOneWidget);
    expect(find.descendant(of: week, matching: find.byType(MockChevron)),
        findsOneWidget);
  });

  testWidgets('362 حلقة الهيرو بتعرض شرطة لما مفيش دخل', (tester) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(786, 3000);
    addTearDown(tester.view.reset);
    // من غير أي دخل: مفيش مقام للنسبة
    final d = _data();
    await tester.pumpWidget(_app(AppData(
      settings: d.settings,
      tx: [for (final x in d.tx) if (x.type != 'income') x],
      wallets: d.wallets,
      rest: d.rest,
    )));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('0%'), findsNothing);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('361 الرئيسية الجديدة من غير نصيحة ولا كارت مطوي', (tester) async {
    await pumpTall(tester);
    final tr = const Tr('ar');
    expect(find.text(tr.t('tip_title')), findsNothing);
    expect(find.byKey(const ValueKey('upcoming-fold')), findsNothing);
    expect(find.byKey(const ValueKey('upcoming-toggle')), findsNothing);
    expect(find.text(tr.t('quick_look')), findsNothing);
  });

  testWidgets('361 بلوك «الجاي» بياخد أقرب فاتورة لسه ما اتدفعتش', (tester) async {
    await pumpTall(tester);
    final up = find.byKey(const ValueKey('home-tile-upcoming'));
    expect(find.descendant(of: up, matching: find.text('650')), findsOneWidget);
    expect(find.descendant(of: up, matching: find.textContaining('إنترنت')),
        findsOneWidget);
  });

  testWidgets('361 من غير فواتير بلوك «الجاي» بيفضل موجود بقيمة صفر',
      (tester) async {
    await pumpTall(tester, withBills: false);
    final tr = const Tr('ar');
    final up = find.byKey(const ValueKey('home-tile-upcoming'));
    expect(up, findsOneWidget);
    expect(find.descendant(of: up, matching: find.text('0')), findsOneWidget);
    expect(find.descendant(of: up, matching: find.text(tr.t('plan_cta'))),
        findsOneWidget);
  });
}
