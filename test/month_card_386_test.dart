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
import 'package:mycash/ui/reports_screen.dart';

// (386/387) كارت الشهر: العنوان بيقول التوقع، والسطر تحته بيقول نفس الرقم
// زائد نسبة من الدخل — فالسطرين فكرة واحدة. اللي بيتأكد هنا هو القاعدة
// (السطر = العنوان + نسبة الدخل)، مش الأرقام نفسها: أي تغيير في الحساب أو
// في الصياغة اللي بيقول أساس مختلف بيكسر التست.

AppData _data({required int expenses}) {
  final now = DateTime.now();
  final d2 = isoDay(DateTime(now.year, now.month, now.day - 2));
  final d1 = isoDay(DateTime(now.year, now.month, now.day - 1));
  final d0 = isoDay(now);
  const amts = [180, 120, 300];
  final dates = [d2, d1, d0];
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(
          id: 'i1',
          type: 'income',
          cat: 'مرتب',
          amt: 8500,
          note: 'مرتب',
          date: d2,
          t: 600,
          w: 'w1'),
      for (var k = 0; k < expenses; k++)
        Tx(
            id: 'e$k',
            type: 'expense',
            cat: 'أكل',
            amt: amts[k],
            note: 'مصروف',
            date: dates[k],
            t: 700,
            w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
    rest: const {'tourDone': true},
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
            acc: const [Color(0xFF2F6BFF), Color(0xFF2557D6)],
            child: w!,
          ),
        ),
        // (522) كارت «توقع نهاية الشهر» انتقل من الرئيسية للتقرير، فالتست
        // بقى يفتح التقارير بدل الشل.
        home: const ReportsScreen(onGo: _noop),
      ),
    );

/// آخر رقم في النص، بعد شيل الفواصل. آخر رقم مش أول واحد: سطر التوفير
/// بيبدأ بالنسبة (٢٠٪) والرقم المهم بعده.
num _lastNumber(String s) {
  final all = RegExp(r'[0-9][0-9,]*(\.[0-9]+)?').allMatches(s).toList();
  return num.parse(all.last.group(0)!.replaceAll(',', ''));
}

String _textOf(WidgetTester t, String contains) {
  for (final w in t.widgetList<Text>(find.byType(Text))) {
    final s = w.data ?? '';
    if (s.contains(contains)) return s;
  }
  fail('مفيش نص فيه «$contains»');
}

void _noop(int _) {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    digitStyle = 'western';
    noAnim = false;
    glassShaderOk = false;
    liquidGlass = true;
  });

  testWidgets('386 كارت الشهر: السطر = التوقع + ٢٠٪ من الدخل', (t) async {
    final now = DateTime.now();
    // الحساب محتاج يومين عدّوا على الأقل عشان التوقع يطلع، وإلا الكارت غايب
    // (وده مقصود، شوف التست اللي تحت).
    if (now.day < 3) return;
    await t.pumpWidget(_app(_data(expenses: 3)));
    await t.pump();

    final tr = const Tr('ar');
    final title = _textOf(t, tr.t('fc_title'));
    final sub = _textOf(t, 'وفّرت');

    // القاعدة: السطر بيوصف توفير نسبة من الدخل، فالنص لازم يقول «دخل».
    expect(sub.contains('دخل'), isTrue,
        reason: 'النص لازم يسمّي الأساس اللي الحساب بيستخدمه: $sub');

    // والقاعدة التانية: الرقم في السطر = رقم العنوان + ٢٠٪ من الدخل.
    const income = 8500;
    expect(_lastNumber(sub) - _lastNumber(title), income * 20 / 100,
        reason: 'العنوان «$title» والسطر «$sub» مش من نفس الحساب');

    // نسيب أنيميشن الدخول يخلص عشان مايفضلش مؤقت مفتوح.
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  });

  testWidgets('386 بيانات قليلة: الكارت غايب مش بيقول رقم مش صحيح',
      (t) async {
    await t.pumpWidget(_app(_data(expenses: 2)));
    await t.pump();
    expect(find.textContaining(const Tr('ar').t('fc_title')), findsNothing);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  });
}
