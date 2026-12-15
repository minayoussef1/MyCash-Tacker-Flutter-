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
      Tx(id: 'a1', type: 'expense', cat: 'أكل', amt: 180, note: 'سوبر ماركت', date: d(0), t: 720, w: 'w1'),
      Tx(id: 'a2', type: 'income', cat: 'مرتب', amt: 8500, note: 'مرتب', date: d(10), t: 600, w: 'w2'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000), Wallet(id: 'w2', name: 'بنك', open: 5000)],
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
    expect(
        find.byWidgetPredicate((w) => '${w.runtimeType}' == '_UndoButton'),
        findsNothing);
    // والجرس فاضل زي ما هو
    expect(find.byType(BellButton), findsOneWidget);
  });

  testWidgets('342 the tip sits in its own section, not inside the quick look',
      (tester) async {
    await tester.pumpWidget(_app(_data()));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('خطط شهرك'), findsOneWidget);
    expect(find.text(const Tr('ar').t('tip_title')), findsOneWidget);
    // مش جوه جروب «نظرة سريعة»
    expect(
        find.ancestor(
            of: find.text(const Tr('ar').t('tip_title')),
            matching: find.byType(IosGroup)),
        findsNothing);
  });

  testWidgets('342 the tip line is not truncated', (tester) async {
    await tester.pumpWidget(_app(_data()));
    await tester.pump(const Duration(milliseconds: 400));

    final card = find.ancestor(
        of: find.text(const Tr('ar').t('tip_title')),
        matching: find.byType(Column)).first;
    final texts = tester
        .widgetList<Text>(find.descendant(of: card, matching: find.byType(Text)))
        .where((w) => (w.data ?? '').length > 15)
        .toList();
    expect(texts, isNotEmpty, reason: 'لازم يكون فيه سطر نصيحة');
    for (final w in texts) {
      expect(w.maxLines, isNull, reason: 'النصيحة من غير حد أسطر');
      expect(w.overflow, anyOf(isNull, TextOverflow.clip),
          reason: 'مفيش «…» على النصيحة');
    }
  });

  testWidgets('342 «الجاي قريب» is one collapsed card that opens in place',
      (tester) async {
    await tester.pumpWidget(_app(_data()));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('الجاي قريب'), findsOneWidget);
    expect(find.byKey(const ValueKey('upcoming-fold')), findsOneWidget);
    // مطوي: التفاصيل مش مبنية أصلًا (مش مخفية، مش موجودة)
    expect(find.byKey(const ValueKey('upcoming-detail')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('upcoming-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('upcoming-detail')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('upcoming-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('upcoming-detail')), findsNothing);
  });

  testWidgets('342 with no reminders there is no card at all', (tester) async {
    await tester.pumpWidget(_app(_data(withBills: false)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('upcoming-fold')), findsNothing);
    expect(find.text('الجاي قريب'), findsNothing);
  });
}
