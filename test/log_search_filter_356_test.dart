import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/ios_list.dart';

/// (356) قرار المستخدم للسجل: الزرار الأزرق «بحث متقدم» اتشال، العدسة جوه
/// شريط البحث، المايك أقصى الشمال والفلتر جنبه، والشيت بقى 3 مجموعات بمقبض
/// واحد وبعجلة تاريخ تحت صف «من» نفسها.
final _now = DateTime(2026, 12, 3, 12);

final _data = AppData(
  settings: const Settings(lang: 'en', startDay: 1, done: true),
  tx: [
    Tx(
        id: 'a',
        type: 'expense',
        cat: 'Food',
        amt: 10,
        note: 'metro',
        date: '2026-12-02',
        t: 1,
        w: 'w1',
        payee: 'Metro Co',
        tags: const ['work']),
    Tx(
        id: 'b',
        type: 'income',
        cat: 'Salary',
        amt: 300,
        note: 'payroll',
        date: '2026-12-01',
        t: 2,
        w: 'w1'),
  ],
  wallets: const [
    Wallet(id: 'w1', name: 'cash', open: 0),
    Wallet(id: 'w2', name: 'bank', open: 0),
  ],
  rest: const {},
);

Widget _app() => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(_data))],
      child: MaterialApp(
        builder: (c, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
              pal: Pal.light,
              tr: const Tr('en'),
              perf: Perf.low,
              acc: accentPair(_data.settings),
              child: child!),
        ),
        home: Scaffold(body: LogScreen(clock: () => _now)),
      ),
    );

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

/// مقابض الشيت: أي Container بارتفاع 5 (36×5 من `_HalfSheet` و38×5 القديم).
int _grabbers(WidgetTester t) => t
    .widgetList<Container>(find.byType(Container))
    .where(
        (c) => c.constraints?.maxHeight == 5 && c.constraints?.maxWidth != null)
    .length;

void main() {
  testWidgets('356 the filter has one door inside the search bar', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();

    // الزرار الأزرق والعدسة الدايرة اللي فوق اتشالوا
    expect(find.byKey(const ValueKey('log-advanced-search')), findsNothing);
    expect(find.text(const Tr('en').t('log_advanced_search')), findsNothing);
    // العدسة بقت جوه الشريط: يمين حقل البحث، والفلتر على شماله
    final lens = find.byKey(const ValueKey('log-search-lens'));
    final filter = find.byKey(const ValueKey('log-filter'));
    expect(lens, findsOneWidget);
    expect(filter, findsOneWidget);
    final field = t.getCenter(find.byType(TextField).first);
    expect(t.getCenter(lens).dx, greaterThan(field.dx));
    expect(t.getCenter(filter).dx, lessThan(field.dx));
    final mic = find.byIcon(CupertinoIcons.mic);
    if (mic.evaluate().isNotEmpty) {
      expect(t.getCenter(mic).dx, lessThan(t.getCenter(filter).dx));
    }
  });

  testWidgets('356 one grabber and three groups in the filter sheet',
      (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('log-filter')));

    const tr = Tr('en');
    expect(_grabbers(t), 1);
    expect(find.text(tr.t('log_filter')), findsOneWidget);
    // تلات مجموعات
    expect(find.text(tr.t('tx_detail')), findsOneWidget);
    expect(find.text(tr.t('log_period')), findsOneWidget);
    expect(find.text(tr.t('amount')), findsOneWidget);
    // وكل القيم لسه موجودة
    for (final k in ['wallet', 'category', 'payee', 'tags']) {
      expect(find.text(tr.t(k)), findsOneWidget, reason: k);
    }
    // (529ba) «من»/«إلى» مش ظاهرين غير لما «بالوقت» يتفتح
    expect(find.text(tr.t('from')), findsNothing);
    expect(find.text(tr.t('to')), findsNothing);
    // (529n) تسميات الفترة اتقصّرت («الكل / الشهر / سابق / ٧ أيام») فبقى
    // فيه تشابه مع قيمة «الكل» في الصفوف — بنتحقق بالـkey مش بالنص.
    for (final k in ['all', 'month', 'last', 'week']) {
      expect(find.byKey(ValueKey('log-seg-$k')), findsOneWidget, reason: k);
    }
    expect(find.text(tr.t('log_min')), findsOneWidget);
    expect(find.text(tr.t('log_max')), findsOneWidget);
    expect(find.byKey(const ValueKey('log-range-timed')), findsOneWidget);
    // «تم» و«إعادة الضبط» فوق
    expect(find.text(tr.t('ok')), findsOneWidget);
    expect(find.text(tr.t('clear')), findsOneWidget);
  });

  testWidgets('356 the date wheel opens inline under the row, not a new sheet',
      (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('log-filter')));

    expect(find.byType(CupertinoDatePicker), findsNothing);
    // (529ba) صف «من» بيظهر بعد ما «بالوقت» يتفتح
    await _tap(t, find.byKey(const ValueKey('log-range-timed')));
    await _tap(t, find.byKey(const ValueKey('log-range-from')));
    // العجلة جوه نفس الشيت — وبالوقت شغال بقى فيه عجلة يوم وعجلة وقت
    expect(
        find.descendant(
            of: find.byType(GlassSheetSurface),
            matching: find.byType(CupertinoDatePicker)),
        findsNWidgets(2));
    // والقفل بتاني ضغطة على نفس الصف
    await _tap(t, find.byKey(const ValueKey('log-range-from')));
    expect(find.byType(CupertinoDatePicker), findsNothing);
  });

  testWidgets('356 a picked value survives apply, and reset clears it',
      (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    const tr = Tr('en');
    await _tap(t, find.byKey(const ValueKey('log-filter')));

    await _tap(t, find.text(tr.t('wallet')));
    await _tap(t, find.textContaining('bank').last);
    await _tap(t, find.text(tr.t('ok')).first);

    // القيمة رجعت للشاشة، وبعد إعادة الفتح لسه موجودة
    await _tap(t, find.byKey(const ValueKey('log-filter')));
    // الصف في الشيت + الشريحة اللي فوق الشريط
    expect(find.textContaining('bank'), findsNWidgets(2));

    // «مسح» بترجّع المسودة للكل؛ الشريحة اللي فوق بتفضل تعرض المطبّق لحد «تمام»
    await _tap(t, find.text(tr.t('clear')).first);
    expect(find.textContaining('👛'), findsNothing);
    await _tap(t, find.text(tr.t('ok')).first);
    expect(find.textContaining('bank'), findsNothing);
    await _tap(t, find.byKey(const ValueKey('log-filter')));
    expect(find.text(tr.t('all')), findsWidgets);
  });

  // (529n) شيت الفلتر كان فيه SingleChildScrollView جوه الـScrollView بتاع
  // الشيت، فاللف الداخلي كان بياخد اللمسة ومش بيتحرك (ارتفاعه غير محدود)،
  // و«بالوقت» وعجلات التاريخ تحت كانوا غير قابلين للوصول. دلوقتي الشيت هو
  // اللي بيسكرول، فالسطر الأخير لازم يوصل.
  testWidgets('529n the filter sheet scrolls to the time switch and amount',
      (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('log-filter')));
    const tr = Tr('en');

    final sheetScroll = find.byType(Scrollable).last;
    await t.scrollUntilVisible(find.text(tr.t('log_with_time')), 160,
        scrollable: sheetScroll);
    expect(find.text(tr.t('log_with_time')), findsOneWidget);

    await t.scrollUntilVisible(find.text(tr.t('amount')), 160,
        scrollable: sheetScroll);
    expect(find.text(tr.t('amount')), findsOneWidget);

    // المفتاح بنفس مكوّن الإعدادات (51×31)، مش CupertinoSwitch خام
    expect(find.byType(CupertinoSwitch), findsNothing);
    // (530) بقى فيه مفتاحين: «فيه مرفق» و«بالوقت» — الاتنين بنفس المكوّن.
    expect(find.byType(IosSwitch), findsNWidgets(2));
  });
}
