import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/core/util/memo.dart';
import 'package:mycash/ui/motion.dart';
import 'package:mycash/ui/row_drop.dart';
import 'package:mycash/ui/row_flash.dart';
import 'package:mycash/ui/today_actions.dart';

// (402) الحركة الصغيرة: رقم بيكتب نفسه، وسطر جديد بيفتح مكانه، وسحب لتحت.
// التستات بتقول القاعدة مش البكسل:
//   • الرقم بيتحرك لما القيمة تتغيّر بس، وأول بناء بيوري النهائي.
//   • «تقليل الحركة» بيوقف الرقم والسطر — مش بس مفتاح التطبيق.
//   • الحركة مش بتأخر البيانات: القيمة اللي في الموديل هي الصح من أول فريم.

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: const {},
    );

Widget _app(Widget child, {bool reduceMotion = false}) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(_data()))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: reduceMotion),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: accentPair(_data().settings),
              child: DefaultTextStyle(
                style: const TextStyle(
                    fontFamily: 'PingAR',
                    fontSize: 14,
                    color: Color(0xFF000000),
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
        ),
        home: Material(color: const Color(0xFFF2F2F7), child: child),
      ),
    );

Widget _num(num v) => AnimNum(
      value: v,
      builder: (c, av) => Text('${av.round()}'),
    );

String _txt(WidgetTester t) =>
    (t.widget<Text>(find.byType(Text).last)).data ?? '';

void main() {
  tearDown(() => noAnim = false);

  test('المدد في المدى اللي اتطلب', () {
    // (546) المدى اتغيّر بقرار من مينا في 24 ديسمبر: العدّاد ٧٠٠ ← ٤٠٠
    // عشان الرقم يقرأ أسرع. كان المدى ٦٠٠–٨٠٠ في 402.
    // رقم: ٣٥٠–٤٥٠ms. سطر: ٢٥٠–٣٥٠ms.
    expect(Mot.num.inMilliseconds, inInclusiveRange(350, 450));
    expect(Mot.row.inMilliseconds, inInclusiveRange(250, 350));
    // السبينر مش بيقعد أكتر من حركة السطر، عشان ما يبقاش هو اللي بيأخر.
    expect(Mot.refreshMin.inMilliseconds,
        lessThanOrEqualTo(Mot.num.inMilliseconds));
  });

  testWidgets('أول بناء: الرقم النهائي على طول من غير عدّ', (t) async {
    await t.pumpWidget(_app(_num(1234)));
    expect(_txt(t), '1234');
  });

  testWidgets('القيمة تتغيّر: بيعّد في النص وبعدين يوصل', (t) async {
    await t.pumpWidget(_app(_num(0)));
    await t.pumpWidget(_app(_num(100)));
    await t.pump(const Duration(milliseconds: 200));
    final mid = int.parse(_txt(t));
    expect(mid, greaterThan(0));
    expect(mid, lessThan(100));
    await t.pumpAndSettle();
    expect(_txt(t), '100');
  });

  testWidgets('نفس القيمة على rebuild: مفيش حركة', (t) async {
    await t.pumpWidget(_app(_num(100)));
    await t.pumpAndSettle();
    await t.pumpWidget(_app(_num(100)));
    await t.pump(const Duration(milliseconds: 200));
    expect(_txt(t), '100');
  });

  testWidgets('تقليل الحركة: الرقم بيظهر نهائي في أول فريم', (t) async {
    await t.pumpWidget(_app(_num(0), reduceMotion: true));
    await t.pumpWidget(_app(_num(250), reduceMotion: true));
    await t.pump();
    expect(_txt(t), '250');
  });

  testWidgets('مفتاح التطبيق بيوقف الرقم كمان', (t) async {
    noAnim = true;
    await t.pumpWidget(_app(_num(0)));
    await t.pumpWidget(_app(_num(250)));
    await t.pump();
    expect(_txt(t), '250');
  });

  testWidgets('السطر الجديد: بيفتح مكانه وبينزل فيه', (t) async {
    lastSavedTx.value = null;
    await t.pumpWidget(_app(const Center(
        child: RowDrop(
            txId: 'x1', child: SizedBox(height: 40, child: Text('سطر'))))));
    lastSavedTx.value = 'x1';
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    // في النص: فيه شفافية وتزحلق، والارتفاع لسه أصغر من طوله.
    expect(find.byType(Opacity), findsOneWidget);
    // الارتفاع بيتفتح من صفر: في النص لسه أصغر من طوله النهائي.
    expect(t.getSize(find.byType(RowDrop)).height, lessThan(40));
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(RowDrop)).height, 40);
  });

  testWidgets('تقليل الحركة: السطر بيظهر من غير بهتان ولا تزحلق', (t) async {
    lastSavedTx.value = null;
    await t.pumpWidget(_app(
        const Center(
            child: RowDrop(
                txId: 'x2', child: SizedBox(height: 40, child: Text('سطر')))),
        reduceMotion: true));
    lastSavedTx.value = 'x2';
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(Opacity), findsNothing);
    expect(t.getSize(find.byType(RowDrop)).height, 40);
  });

  testWidgets('اللمعة بتوقف مع تقليل الحركة', (t) async {
    lastSavedTx.value = null;
    await t.pumpWidget(_app(
        RowFlash(
            txId: 'x3',
            color: const Color(0xFF000000),
            child: const SizedBox(height: 20, child: Text('سطر'))),
        reduceMotion: true));
    lastSavedTx.value = 'x3';
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('قايمة النهارده: كل سطر ملفوف في RowDrop', (t) async {
    await t.pumpWidget(_app(TodayEntries(
      cur: 'ج.م',
      entries: const [
        TodayEntry(id: 'a', title: 'قهوة', time: '9:00', amount: 30, type: 'expense'),
        TodayEntry(id: 'b', title: 'مرتب', time: '10:00', amount: 900, type: 'income'),
      ],
    )));
    expect(find.byType(RowDrop), findsNWidgets(2));
  });

  test('الإشارة جوه تنسيق الرقم، مش ملزوقة قبله', () {
    // السالب: LRM قبل العلامة، فالعلامة تقعد قبل الأرقام في العرض.
    final neg = signedNum(180, -1);
    expect(neg.startsWith('\u2066-'), isTrue);
    expect(neg.contains('180'), isTrue);
    // الموجب: نفس الحكاية بالزائد.
    expect(signedNum(180, 1).startsWith('\u2066+'), isTrue);
    // من غير إشارة: مفيش زائد ولا سالب.
    expect(signedNum(180, 0), fmtNum(180));
    // النسبة: «%» بعد الأرقام في جزيرة واحدة.
    expect(pctNum(12).contains('%'), isTrue);
    expect(pctNum(12).startsWith('\u2066'), isTrue);
  });

  test('السحب-لتحت بيمسح الكاشات وبيزيد العدّاد', () {
    var made = 0;
    final m = Memo<int>();
    expect(m.of('k', () {
      made++;
      return 1;
    }), 1);
    expect(m.of('k', () {
      made++;
      return 2;
    }), 1);
    expect(made, 1);
    final before = refreshSeq;
    clearAllMemo();
    expect(refreshSeq, before + 1);
    expect(m.of('k', () {
      made++;
      return 3;
    }), 3);
    expect(made, 2);
  });
}
