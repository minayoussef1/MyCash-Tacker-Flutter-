// (557) «حساباتك» جوّه الكارت الأزرق: مقفول افتراضيًا، بيتفتح بسهم، شريط
// النِسَب، الصفوف، والخمس محافظ. الأرقام هنا أرقام حقيقية من الكارت نفسه —
// التست بيدوّر على النص اللي بيتكتب على الشاشة، مش على قيمة في الذاكرة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart' show Perf;
import 'package:mycash/core/util/format.dart' show fmtNum;
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/blue_accounts.dart';
import 'package:mycash/ui/today_card.dart';

Widget _app(Widget child, {bool dark = false}) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AppScope(
          pal: dark ? Pal.dark : Pal.light,
          tr: const Tr('ar'),
          perf: Perf.high,
          acc: const [Color(0xFF007AFF), Color(0xFF5856D6)],
          child: Scaffold(
            body: Center(
              child: SizedBox(width: 361, child: child),
            ),
          ),
        ),
      ),
    );

TodayCard _card(List<BlueWallet> ws) => TodayCard(
      daily: 1214,
      state: DailyState.ok,
      spentToday: 295,
      available: 10565,
      cur: 'ج.م',
      // ٤٦٥ + ١٧,٠٠٠ = ١٧,٤٦٥ = «رصيد النهارده» بالحرف
      balance: 17465,
      wallets: ws,
      onWalletsTap: () {},
    );

const _two = [
  BlueWallet(name: 'كاش', amount: 465, weight: 465),
  BlueWallet(name: 'بنك', amount: 17000, weight: 17000),
];

const _five = [
  BlueWallet(name: 'كاش', amount: 465, weight: 465),
  BlueWallet(name: 'بنك', amount: 17000, weight: 17000),
  BlueWallet(name: 'فودافون كاش', amount: 1200, weight: 1200),
  BlueWallet(name: 'بنك مصر', amount: 2400, weight: 2400),
  BlueWallet(name: 'ادخار', amount: 800, weight: 800),
];

void main() {
  setUp(() => blueAccountsOpen.value = false);

  testWidgets('557: مقفول افتراضيًا — مفيش صفوف ولا شريط', (t) async {
    await t.pumpWidget(_app(_card(_two)));
    await t.pumpAndSettle();

    expect(blueAccountsOpen.value, isFalse, reason: 'الافتراضي مقفول');
    expect(find.byKey(const ValueKey('blueFold')), findsOneWidget);
    expect(find.byKey(const ValueKey('blueWalletRow-0')), findsNothing);
    expect(find.text('كاش'), findsNothing);
  });

  testWidgets('557: الدوس على السهم بيفتح ويقفل، والصفوف بتبان بأسمائها ومبالغها',
      (t) async {
    await t.pumpWidget(_app(_card(_two)));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('blueFold')));
    await t.pumpAndSettle();

    expect(blueAccountsOpen.value, isTrue);
    expect(find.byKey(const ValueKey('blueWalletRow-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('blueWalletRow-1')), findsOneWidget);
    expect(find.text('كاش'), findsOneWidget);
    expect(find.text('بنك'), findsOneWidget);
    expect(find.textContaining('17,000'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('blueFold')));
    await t.pumpAndSettle();
    expect(blueAccountsOpen.value, isFalse);
    expect(find.byKey(const ValueKey('blueWalletRow-0')), findsNothing);
  });

  test('557: نسب الشريط = نِسَب المحافظ بالظبط', () {
    // ٤٦٥ من ١٧٤٦٥ = ٢٦٫٦ من ١٠٠٠، و١٧٠٠٠ = ٩٧٣٫٤
    final f = shareFlex([465, 17000]);
    expect(f.length, 2);
    expect(f[0], (465 * 1000 / 17465).round());
    expect(f[1], (17000 * 1000 / 17465).round());
    // المحفظة الصفر/السالب بتاخد شعرة واحدة، مش صفر مطلق
    expect(shareFlex([100, 0])[1], 1);
    expect(shareFlex([100, -50])[1], 1);
    // كل المحافظ صفر = أجزاء متساوية
    expect(shareFlex([0, 0]), [1, 1]);
  });

  testWidgets('557: المجموع مش مطبوع مرتين — مرة واحدة في «رصيد النهارده»',
      (t) async {
    await t.pumpWidget(_app(_card(_two)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('blueFold')));
    await t.pumpAndSettle();

    // الصفوف بتطبع الأجزاء (نص كامل، مش «فيه 465» — 17,465 فيه 465 برضه)
    expect(find.text('${fmtNum(465)} ج.م'), findsOneWidget);
    expect(find.text('${fmtNum(17000)} ج.م'), findsOneWidget);
    // والمجموع مرة واحدة بس — خانة الرصيد في الشريط
    expect(find.text('${fmtNum(17465)} ج.م'), findsOneWidget,
        reason: 'المجموع لازم يظهر مرة واحدة، مش على السهم ولا على الشريط');
    // والسهم نفسه مفيهوش أي رقم
    expect(find.descendant(
            of: find.byKey(const ValueKey('blueFold')),
            matching: find.byType(Text)),
        findsOneWidget);
  });

  testWidgets('557: خمس محافظ — الكارت بيكبر والصفحة سليمة', (t) async {
    await t.pumpWidget(_app(_card(_five)));
    await t.pumpAndSettle();
    final closed = t.getSize(find.byType(TodayCard)).height;

    await t.tap(find.byKey(const ValueKey('blueFold')));
    await t.pumpAndSettle();

    for (var i = 0; i < 5; i++) {
      expect(find.byKey(ValueKey('blueWalletRow-$i')), findsOneWidget);
    }
    expect(find.text('ادخار'), findsOneWidget);
    expect(t.takeException(), isNull, reason: 'مفيش overflow مع ٥ محافظ');
    final open = t.getSize(find.byType(TodayCard)).height;
    expect(open, greaterThan(closed + 200),
        reason: 'الكارت بيكبر مع كل صف (٥ صفوف + الشريط)');
  });

  testWidgets('557: السهم بيعلن حالته، والصف بيتقري بالاسم وبعده المبلغ',
      (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(_card(_two)));
    await t.pumpAndSettle();

    var w = t.widget<Semantics>(find.byKey(const ValueKey('blueFoldSem')));
    expect(w.properties.button, isTrue);
    expect(w.properties.label, 'حساباتك');
    expect(w.properties.expanded, isFalse, reason: 'مقفول = الحالة بتتقرا');
    // العقدة فعلًا في الشجرة، مش Widget من غير عقدة
    expect(t.getSemantics(find.byKey(const ValueKey('blueFoldSem'))).label,
        'حساباتك');

    await t.tap(find.byKey(const ValueKey('blueFold')));
    await t.pumpAndSettle();

    w = t.widget<Semantics>(find.byKey(const ValueKey('blueFoldSem')));
    expect(w.properties.expanded, isTrue);

    final row = t.widget<Semantics>(find.byKey(const ValueKey('blueWalletRow-1')));
    expect(row.properties.label, 'بنك', reason: 'الاسم الأول');
    expect(row.properties.value, contains('17,000'), reason: 'وبعده المبلغ');
    expect(row.properties.button, isTrue);
    expect(row.properties.onTap, isNotNull);
    h.dispose();
  });

  testWidgets('557: الوضع الداكن — الشريط والفواصل بيفضلوا باينين', (t) async {
    // نفس الأسطح: الكارت أزرق في الوضعين، فالنصوص والفواصل أبيض زي ما هي،
    // وألوان المحافظ بتتحوّل للدرجة الغامقة من ألوان النظام.
    expect(shareTint(0, Pal.light), isNot(shareTint(0, Pal.dark)));
    for (var i = 0; i < 6; i++) {
      expect(shareTint(i, Pal.dark), isNot(shareTint(i + 1, Pal.dark)));
    }
    await t.pumpWidget(_app(_card(_five), dark: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('blueFold')));
    await t.pumpAndSettle();
    expect(find.text('بنك'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('557: مفيش محافظ = مفيش سهم خالص', (t) async {
    await t.pumpWidget(_app(_card(const [])));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('blueFold')), findsNothing);
  });
}
