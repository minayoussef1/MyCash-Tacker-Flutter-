import 'package:flutter/cupertino.dart' show CupertinoIcons;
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
import 'package:mycash/ui/today_actions.dart';
import 'package:mycash/ui/today_card.dart';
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
    // (404) الشرط هو مفيش صورة بروفايل: جرس التنبيهات بقى AppIcon متجه،
    // فالبحث عن نوع AppIcon بقى بيلاقيه. الشرط بقى على أيقونة الشخص نفسها.
    expect(
        find.descendant(
            of: header,
            matching: find.byWidgetPredicate(
                (w) => w is AppIcon && w.name == 'person')),
        findsNothing);
    expect(find.descendant(of: header, matching: find.byType(BellButton)),
        findsOneWidget);
    // وزرار التراجع كان _UndoButton
    expect(find.byWidgetPredicate((w) => '${w.runtimeType}' == '_UndoButton'),
        findsNothing);
    // والجرس فاضل زي ما هو
    expect(find.byType(BellButton), findsOneWidget);
  });

  Future<void> pumpTall(WidgetTester tester,
      {bool withBills = true, Tx? extra, bool empty = false}) async {
    // لازم نفك الشجرة قبل ما نركّب تاني، وإلا ProviderScope بيعيد استخدام
    // نفس الحاوية والبيانات القديمة تفضل زي ما هي.
    await tester.pumpWidget(const SizedBox());
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(786, 3000);
    addTearDown(tester.view.reset);
    final d = _data(withBills: withBills);
    await tester.pumpWidget(_app(empty
        ? AppData(
            settings: d.settings,
            tx: const [],
            wallets: d.wallets,
            rest: d.rest)
        : AppData(
            settings: d.settings,
            tx: [...d.tx, if (extra != null) extra],
            wallets: d.wallets,
            rest: d.rest)));
    await tester.pump(const Duration(milliseconds: 400));
  }

  // (379) الرئيسية بقت عن النهارده: كارت الرقم اليومي، حركات النهارده،
  // والشريط السفلي. التستات دي هي نفس حماية اللي كانت قبل كده على الشاشة
  // القديمة، مكتوبة على الشاشة الجديدة.
  testWidgets('379 الرئيسية فيها كارت واحد وحركات النهارده', (tester) async {
    await pumpTall(tester);
    expect(find.byType(TodayCard), findsOneWidget);
    expect(find.byType(TodayEntries), findsOneWidget);
    // الهيرو القديم والأقسام المجمّعة مش موجودين
    expect(find.byKey(const ValueKey('hero-body-0')), findsNothing);
    expect(find.byKey(const ValueKey('home-row-days')), findsNothing);
    expect(find.byKey(const ValueKey('home-tile-income')), findsNothing);
  });

  testWidgets('379 الرقم اليومي بيتغيّر لما تتحرك عملية النهارده',
      (tester) async {
    await pumpTall(tester);
    final before = tester.widget<TodayCard>(find.byType(TodayCard)).daily;
    expect(before, greaterThan(0));

    // نفس البيانات + مصروف كبير النهارده: المتاح بيقل فالرقم اليومي بيقل
    final extra = Tx(
        id: 'zz',
        type: 'expense',
        cat: 'أكل',
        amt: 5000,
        note: 'مصروف كبير',
        date: isoDay(DateTime.now()),
        t: 800,
        w: 'w1');
    await pumpTall(tester, extra: extra);
    final after = tester.widget<TodayCard>(find.byType(TodayCard)).daily;
    expect(after, lessThan(before));
  });

  testWidgets('385 يوم تعدّي: الرقم سالب، ومفيش بِل ومفيش نص أحمر',
      (tester) async {
    // (496) المبلغ كان ٤٠٠ ثابت، والمسموح اليومي بيتحسب من أيام الشهر
    // الفاضلة — فالتِست كان بيقع في أيام معينة (٢٠ ديسمبر مثلًا). بقى
    // بيتحسب من المسموح نفسه، فالتِست مش معتمد على تاريخ اليوم.
    await pumpTall(tester);
    final base = tester.widget<TodayCard>(find.byType(TodayCard)).daily;
    final extra = Tx(
        id: 'zz',
        type: 'expense',
        cat: 'أكل',
        amt: base + 200,
        note: 'يوم تعدّي',
        date: isoDay(DateTime.now()),
        t: 800,
        w: 'w1');
    await pumpTall(tester, extra: extra);
    final card = tester.widget<TodayCard>(find.byType(TodayCard));
    expect(card.spentToday, greaterThan(card.daily), reason: 'اليوم لازم يعدّي');
    // (385) البِل الأحمر اتشال: مفيش أي علامة + جوه الكارت، والتسمية
    // بتقول إنه عدّى والرقم هو الفاضل بالسالب.
    expect(
        find.descendant(
            of: find.byType(TodayCard), matching: find.textContaining('+')),
        findsNothing);
    expect(find.text(const Tr('ar').t('today_over')), findsOneWidget);
    // ومفيش ولا Text جوه الكارت بلون الأحمر
    for (final w in tester.widgetList<Text>(
        find.descendant(of: find.byType(TodayCard), matching: find.byType(Text)))) {
      expect(w.style?.color, isNot(Sem.exp),
          reason: 'نص أحمر على الأزرق ممنوع: ${w.data}');
    }
  });

  testWidgets('379 من غير دخل: سطر الشهر بيتشال', (tester) async {
    final d = _data();
    await tester.pumpWidget(_app(AppData(
      settings: d.settings,
      tx: [for (final x in d.tx) if (x.type != 'income') x],
      wallets: d.wallets,
      rest: d.rest,
    )));
    await tester.pump(const Duration(milliseconds: 400));
    // (548) الخلية التالتة بقت «الديون» بدل «ميزانية الشهر» — الشريط لسه
    // ثلاث خانات ثابتة، والخانة بتفضل موجودة وبتبقى صفر لو مفيش ديون.
    expect(find.text(const Tr('ar').t('nav_debts')), findsOneWidget);
    expect(find.byType(TodayCard), findsOneWidget);
  });

  // (392) الزرارين بقوا كومبوزر واحد: حقل ودايرة صوت، والاتنين هدفين
  // لمس منفصلين بأسماء مقروءة — القاعدة اتغيّرت بقرار، والتست بيقيس القاعدة.
  testWidgets('392 الكومبوزر فيه ناحيتين باسمين', (tester) async {
    await pumpTall(tester);
    final tr = const Tr('ar');
    final sem = tester.ensureSemantics();
    expect(find.text(tr.t('bar_hint')), findsOneWidget);
    final micIcon = find.byIcon(CupertinoIcons.waveform);
    expect(tester.getSemantics(micIcon).label, tr.t('today_speak'));
    expect(tester.getSemantics(find.text(tr.t('bar_hint'))).label,
        contains(tr.t('today_write')));
    // (393) هدف اللمس ٤٨ والدايرة المرسومة ٤٤: أندرويد بيطلب ٤٨dp.
    final target = tester.getRect(
        find.ancestor(of: micIcon, matching: find.byType(SizedBox)).first);
    expect(target.width, greaterThanOrEqualTo(48));
    expect(target.height, greaterThanOrEqualTo(48));
    sem.dispose();
  });

  testWidgets('379 يوم فاضي: سطر «لسه مسجّلتش» بدل القايمة', (tester) async {
    await pumpTall(tester, empty: true);
    expect(find.text(const Tr('ar').t('today_empty')), findsOneWidget);
    expect(find.byType(TodayCard), findsOneWidget);
  });

  testWidgets('379 الرصيد في الهيدر بيحترم العين', (t) async {
    final d = _data();
    await t.pumpWidget(const SizedBox());
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 3000);
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(AppData(
        settings: const Settings(
            cur: 'ج.م', lang: 'ar', done: true, startDay: 1, hide: true),
        tx: d.tx,
        wallets: d.wallets,
        rest: d.rest)));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('••••'), findsWidgets);
    expect(find.textContaining('14,205'), findsNothing);
  });
}
