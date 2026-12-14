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

Future<void> _pickDate(WidgetTester t, String fieldKey, DateTime day) async {
  await _tapInSheet(t, find.byKey(ValueKey(fieldKey)));
  t
      .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
      .onDateTimeChanged(day);
  await t.tap(find.text('OK'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('335 a from/to date range keeps whole days', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-advanced-search')));
    await tester.pumpAndSettle();

    expect(find.text('From: Any day'), findsOneWidget);
    expect(find.text('To: Any day'), findsOneWidget);

    await _pickDate(tester, 'log-range-from', DateTime(2026, 12, 2));
    await _pickDate(tester, 'log-range-to', DateTime(2026, 12, 2));
    await _tapInSheet(tester, find.text('Apply'));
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
    await tester.tap(find.byKey(const ValueKey('log-advanced-search')));
    await tester.pumpAndSettle();

    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-timed')));

    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-from')));
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2026, 12, 2, 14, 0));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2026, 12, 2, 14, 0));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // وإلى ٢ ديسمبر ٢٣:٥٩
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-to')));
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2026, 12, 2, 23, 59));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2026, 12, 2, 23, 59));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await _tapInSheet(tester, find.text('Apply'));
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
    await tester.tap(find.byKey(const ValueKey('log-advanced-search')));
    await tester.pumpAndSettle();
    await _pickDate(tester, 'log-range-from', DateTime(2026, 12, 2));
    await _tapInSheet(tester, find.text('Apply'));
    expect(find.textContaining('next day shop', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('afternoon lunch', findRichText: true),
        findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('log-advanced-search')));
    await tester.pumpAndSettle();
    await _tapInSheet(tester, find.byKey(const ValueKey('log-range-from-x')));
    await _tapInSheet(tester, find.text('Apply'));
    expect(find.textContaining('next day shop', findRichText: true),
        findsOneWidget);
  });
}
