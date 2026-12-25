// (550/551) سكشن «الجاي قريب»: بيظهر، بيوسّع لتجديدين، السحب بيقفله في مكانه،
// والتجديد اللي اتشال بيبقى تذكير لسه ما اتشافش — بعدّاد حقيقي في الجرس.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/notify/reminders.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/renew_soon.dart';
import 'package:mycash/ui/reminders_screen.dart' show BellButton, bellPulse;

String _iso(int days) {
  final d = DateTime.now().add(Duration(days: days));
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

Map<String, dynamic> _sub(String id, String name, num amt, int days) => {
      'id': id,
      'name': name,
      'amt': amt,
      'cycle': 'm',
      'next': _iso(days),
      'day': 27,
      'cat': 'ترفيه',
    };

AppData _data(
        {List<Map<String, dynamic>> subs = const [],
        Map<String, dynamic> rest = const {}}) =>
    AppData(
      settings: const Settings(lang: 'ar', cur: 'ج.م'),
      tx: const [],
      wallets: const [],
      rest: {'subs': subs, ...rest},
    );

Widget _app(AppData d, Widget child) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: AppScope(
        pal: Pal.light,
        tr: const Tr('ar'),
        perf: Perf.high,
        acc: accentPair(d.settings),
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
          builder: (c, w) => Directionality(
            textDirection: TextDirection.rtl,
            child: w!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(Sp.x16),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('550 السكشن بيظهر: عنوان هادي، اسم، مبلغ بلون النص، سهم',
      (t) async {
    await t.pumpWidget(_app(_data(subs: [_sub('s1', 'الانترنت', 250, 2)]),
        const RenewSoon()));
    await t.pump();

    expect(find.text('الجاي قريب'), findsOneWidget);
    expect(find.text('الانترنت'), findsOneWidget);

    // العنوان: ١٣ بوزن ٦٠٠ رمادي — مش عنوان عريض ومش بار.
    final head = t.widget<Text>(find.text('الجاي قريب'));
    expect(head.style!.fontSize, Fs.sub);
    expect(head.style!.fontWeight, FontWeight.w600);
    expect(head.style!.color, Pal.light.mut);

    // الاسم: ١٦ بوزن ٦٠٠ بلون النص، مش وارث.
    final name = t.widget<Text>(find.text('الانترنت'));
    expect(name.style!.fontSize, Fs.bodyL);
    expect(name.style!.fontWeight, FontWeight.w600);
    expect(name.style!.color, Pal.light.text);

    // المبلغ: ١٦ بوزن ٦٠٠، بلون النص — الأحمر اتشال.
    final amt = t.widget<Text>(find.text(amtText(250, 'ج.م').trim()));
    expect(amt.style!.fontSize, Fs.bodyL);
    expect(amt.style!.fontWeight, FontWeight.w600);
    expect(amt.style!.color, Pal.light.text);

    // سطر التاريخ بيتكلم عن يوم التجديد نفسه.
    expect(find.textContaining('يتجدد'), findsOneWidget);
  });

  testWidgets('550 تجديدين = صف لكل واحد وفاصل بينهم، والأقرب فوق',
      (t) async {
    await t.pumpWidget(_app(
        _data(subs: [
          _sub('s1', 'الانترنت', 250, 2),
          _sub('s2', 'نتفليكس', 180, 0),
        ]),
        const RenewSoon()));
    await t.pump();

    expect(find.byKey(const ValueKey('renewRows1')), findsOneWidget);
    expect(find.byKey(const ValueKey('renewRows2')), findsOneWidget);
    // فاصل واحد بين الصفين — نفس خط شعرة كارت «حساباتك».
    expect(find.byKey(const ValueKey('renewSep')), findsOneWidget);
    // الأقرب (النهارده) فوق.
    expect(t.getTopLeft(find.text('نتفليكس')).dy,
        lessThan(t.getTopLeft(find.text('الانترنت')).dy));
  });

  testWidgets('551 السحب بيقفل السكشن في مكانه ويحوّله لتذكير', (t) async {
    await t.pumpWidget(_app(_data(subs: [_sub('s1', 'الانترنت', 250, 2)]),
        const RenewSoon()));
    await t.pump();
    final c = ProviderScope.containerOf(t.element(find.byType(RenewSoon)));
    final pulses = bellPulse.value;
    final rest = t.getRect(find.byKey(const ValueKey('renewCard')));

    await t.drag(find.text('الانترنت'), const Offset(-140, 0));
    await t.pump();
    // (551) مفيش سفر: الكارت بيصغر ناحية مركزه بالظبط في أول ١٠٠ms.
    await t.pump(const Duration(milliseconds: 100));
    final mid = t.getRect(find.byKey(const ValueKey('renewCard')));
    expect(mid.width, lessThan(rest.width), reason: 'الكارت لازم يصغر');
    expect((mid.center - rest.center).distance, lessThan(0.6),
        reason: 'الكارت ما يسيبش حدوده — مفيش طيران');
    expect(bellPulse.value, pulses, reason: 'لسه بدري على النبضة');
    await t.pump(const Duration(milliseconds: 120)); // ٢٢٠ms
    expect(bellPulse.value, pulses + 1, reason: 'الجرس لازم يدق');
    await t.pump(const Duration(milliseconds: 300)); // ٥٢٠ms: القرار اتكتب

    // السكشن اختفى، والقرار اتحفظ على التاريخ نفسه.
    expect(find.text('الانترنت'), findsNothing);
    final saved = c.read(appProvider).rest['renewSnooze'] as Map;
    expect(saved['s1'], _iso(2));

    // التجديد بقى تذكير في قايمة الجرس، بنفس مفتاح تنبيه الاشتراك.
    final items = remItems(c.read(appProvider), const Tr('ar'), DateTime.now());
    final it = items.where((x) => x.key == 'subs1${_iso(2)}').toList();
    expect(it, hasLength(1), reason: 'التجديد لازم يدخل الجرس');
    expect(it.first.to, 'sub');
    expect(it.first.ref, 's1');
    // مكانه دلوقتي مش بكرة: بيبان فوق القايمة وأول ما المستخدم يدوس الجرس.
    expect(it.first.at.isAfter(DateTime.now().subtract(const Duration(minutes: 1))),
        isTrue);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('550 عدّاد الجرس بيحسب التجديد اللي اتشال', (t) async {
    await t.pumpWidget(_app(
        _data(
            subs: [_sub('s1', 'الانترنت', 250, 2)],
            rest: {
              'renewSnooze': {'s1': _iso(2)}
            }),
        const BellButton(bare: true, always: true)));
    await t.pump();
    // تذكير واحد بس: التجديد اللي اتشال، مش واحد زيادة من الجدولة.
    expect(find.text(d2a(1)), findsOneWidget);
    expect(find.text(d2a(2)), findsNothing);
  });

  testWidgets('550 دوسة الجرس بتعرض التجديد اللي اتشال، و«تم» بتشيله',
      (t) async {
    await t.pumpWidget(_app(
        _data(
            subs: [_sub('s1', 'الانترنت', 250, 2)],
            rest: {
              'renewSnooze': {'s1': _iso(2)}
            }),
        const BellButton(bare: true, always: true)));
    await t.pump();

    await t.tap(find.byType(BellButton));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('الانترنت'), findsOneWidget);
    // السطر بيقول تاريخ التجديد بنفسه، مش «بكرة».
    expect(find.textContaining('يتجدد في'), findsOneWidget);

    await t.tap(find.byIcon(CupertinoIcons.xmark));
    await t.pump(const Duration(milliseconds: 400));
    final c = ProviderScope.containerOf(t.element(find.byType(BellButton)));
    final done = c.read(appProvider).rest['remDone'] as Map;
    expect(done['subs1${_iso(2)}'], 1);
    await t.pump(const Duration(seconds: 6));
  });
}
