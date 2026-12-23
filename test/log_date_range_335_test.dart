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

/// (335) الفلتر المتقدم: فترة من/إلى. من غير الوقت = يوم كامل من أوله لآخره،
/// ولو «بالوقت» اتفعّل بيقارن بالوقت الفعلي للعملية.
final _now = DateTime(2026, 12, 3, 12);

Tx _tx(String id, String note, DateTime at) => Tx(
      id: id,
      type: 'expense',
      cat: 'أكل',
      amt: 10,
      note: note,
      date:
          '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}',
      t: at.millisecondsSinceEpoch,
      w: 'w1',
    );

final _data = AppData(
  settings: const Settings(lang: 'en', startDay: 1, done: true),
  tx: [
    _tx('a', 'morning metro', DateTime(2026, 12, 2, 9, 0)),
    _tx('b', 'afternoon lunch', DateTime(2026, 12, 2, 14, 30)),
    _tx('c', 'next day shop', DateTime(2026, 12, 4, 10, 0)),
  ],
  wallets: const [Wallet(id: 'w1', name: 'cash', open: 0)],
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

/// الشيت بيتسكرول، فبنجيب الحقل للشاشة الأول قبل الضغط.
Future<void> _tapInSheet(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

/// (356) العجلة بقت جوه الشيت تحت صف «من»/«إلى» نفسها، مش شيت تاني —
/// فبنفتحها بضغطة على الصف وبعدين بنغيّر التاريخ من العجلة اللي ظهرت.
Future<void> _pickDate(WidgetTester t, String fieldKey, DateTime day) async {
  await _tapInSheet(t, find.byKey(ValueKey(fieldKey)));
  t
      .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker).first)
      .onDateTimeChanged(day);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('335 a from/to date range keeps whole days', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-filter')));
    await tester.pumpAndSettle();

    // (529ba) الحدود بقت بتظهر بس لما «بالوقت» شغال
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-timed')));
    expect(find.text('Any day'), findsNWidgets(2));

    await _pickDate(tester, 'log-range-from', DateTime(2026, 12, 2));
    await _pickDate(tester, 'log-range-to', DateTime(2026, 12, 2));
    await _tapInSheet(tester, find.text('OK'));
    await tester.pumpAndSettle();
    // (485) القايمة بقت بتقف فوق شريط الدوك: الصفوف بقت تحت الفولد في مساحة التست
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await tester.pumpAndSettle();

    expect(find.textContaining('afternoon lunch', findRichText: true),
        findsOneWidget);
    expect(
        find.textContaining('next day shop', findRichText: true), findsNothing);
    // الصف التاني في نفس اليوم متطوي تحت «عرض ١»
    await tester.tap(find.textContaining('Show 1 more', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('morning metro', findRichText: true),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('log-chip-range')),
            matching: find.textContaining('December')),
        findsOneWidget);
  });

  testWidgets('335 with the time toggle on the range compares real times',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-filter')));
    await tester.pumpAndSettle();

    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-timed')));

    // «من» ٢ ديسمبر ٢:٠٠ م: عجلة يوم وبعدها عجلة وقت، الاتنين جوه الشيت.
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-from')));
    expect(find.byType(CupertinoDatePicker), findsNWidgets(2));
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker).first)
        .onDateTimeChanged(DateTime(2026, 12, 2));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker).last)
        .onDateTimeChanged(DateTime(2000, 1, 1, 14, 0));
    await tester.pumpAndSettle();

    // وإلى ٢ ديسمبر ٢٣:٥٩
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-to')));
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker).first)
        .onDateTimeChanged(DateTime(2026, 12, 2));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker).last)
        .onDateTimeChanged(DateTime(2000, 1, 1, 23, 59));
    await tester.pumpAndSettle();

    await _tapInSheet(tester, find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.textContaining('afternoon lunch', findRichText: true),
        findsOneWidget);
    expect(
        find.textContaining('morning metro', findRichText: true), findsNothing);
    expect(
        find.textContaining('next day shop', findRichText: true), findsNothing);
  });

  testWidgets('335 clearing the range from the filter brings everything back',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-filter')));
    await tester.pumpAndSettle();
    // (529ba) لازم «بالوقت» يتفتح الأول عشان صف «من» يبان
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-timed')));
    await _pickDate(tester, 'log-range-from', DateTime(2026, 12, 2));
    await _tapInSheet(tester, find.text('OK'));
    // (485) الصفوف بقت تحت الفولد في مساحة التست
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await tester.pumpAndSettle();
    expect(find.textContaining('next day shop', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('afternoon lunch', findRichText: true),
        findsOneWidget);

    // نرجع لفوق عشان شيب الفلتر يبان تاني
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-filter')));
    await tester.pumpAndSettle();
    // (529ba) «بالوقت» راجع مفتوح لوحده لأن الحد المحفوظ فيه وقت
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-from-x')));
    await _tapInSheet(tester, find.text('OK'));
    expect(find.textContaining('next day shop', findRichText: true),
        findsOneWidget);
  });
}
