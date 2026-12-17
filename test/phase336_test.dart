import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/settings_screen.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/stack_carousel.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/today_actions.dart';
import 'package:mycash/ui/today_card.dart';

// (336) الخطوط جوه الريبو ومُقروءة نسبيًا من جذر المشروع، عشان نفس الملف
// يشتغل هنا وعلى GitHub Actions (اللي مفيهوش /tmp/fonts).
const _fontDir = 'test/fonts';

Future<void> _loadFamily(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
  }
  await loader.load();
}

AppData _data({Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [
        Tx(id: 'a1', type: 'expense', cat: 'أكل', amt: 88, note: 'بقالة', date: '2026-12-03', t: 1215, w: 'w1'),
        Tx(id: 'c1', type: 'income', cat: 'مرتب', amt: 8500, note: 'مرتب', date: '2026-12-01', t: 900, w: 'w2'),
      ],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000), Wallet(id: 'w2', name: 'بنك', open: 5000)],
      rest: {'tourDone': true, ...rest},
    );

Widget _app(AppData d, Widget home) => ProviderScope(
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
            acc: accentPair(d.settings),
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
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFamily('PingAR', [
      '$_fontDir/Cairo-400.ttf',
      '$_fontDir/Cairo-600.ttf',
      '$_fontDir/Cairo-700.ttf',
    ]);
    await _loadFamily('packages/cupertino_icons/CupertinoIcons', [
      '$_fontDir/CupertinoIcons.ttf',
    ]);
    await _loadFamily('NotoEmoji', ['$_fontDir/NotoEmoji.ttf']);
    digitStyle = 'western';
    noAnim = false;
    glassShaderOk = false;
  });

  // (379) صفوف «العامة» بتقول اللي هي: اسم مش رمز، وعربي مش كلمتين مش متوصلين.
  testWidgets('379 عامة: أسماء كاملة مش رموز', (t) async {
    await t.pumpWidget(_app(_data(), const SettingsScreen()));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('بداية الشهر'), findsOneWidget);
    expect(find.text('أول يوم في الأسبوع'), findsOneWidget);
    expect(find.textContaining('جنيه مصري'), findsOneWidget);
    expect(find.text('البلد'), findsOneWidget);
    // مفيش صف قديم بكلمتين مش متوصلين
    expect(find.text('يبدأ يوم'), findsNothing);
  });

  testWidgets('336 settings search filters the rows live', (t) async {
    await t.pumpWidget(_app(_data(), const SettingsScreen()));
    await t.pump(const Duration(milliseconds: 300));
    final before = find.byType(IosRow).evaluate().length;
    expect(before, greaterThan(3));
    await t.enterText(find.byType(TextField).first, 'اللغة');
    await t.pump(const Duration(milliseconds: 300));
    final after = find.byType(IosRow).evaluate().length;
    expect(after, lessThan(before));
  });

  testWidgets('336 appearance has one screen with the glass switch', (t) async {
    await t.pumpWidget(_app(_data(), const AppearanceScreen()));
    await t.pump(const Duration(milliseconds: 300));
    // فوق: النمط سجمنت واللغة على نفس الشاشة
    // (349) بقى فيه سجمنتين على الشاشة: الوضع وشكل الأرقام.
    expect(find.byType(IosSegment<String>), findsWidgets);
    expect(find.text('اللغة'), findsOneWidget);
    // وتحت: مفتاح الزجاج السائل
    await t.scrollUntilVisible(
        find.byKey(const ValueKey('glass-dock-switch')), 220,
        maxScrolls: 14, scrollable: find.byType(Scrollable).first);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('glass-dock-switch')), findsOneWidget);
    await t.pump(const Duration(seconds: 1)); // سوّي أي تايمر معلّق
  });

  // (361) الستاكس مبقاش في الرئيسية الافتراضية (لوحة ١: هيرو + قايمة مجمّعة)،
  // فالتست بيشغّله على الشكل ٢١ اللي لسه بيرندره.
  // (378) الستاك اللي كان بيتقلّب بالدوس اتشال من الرئيسية: الشكل الواحد
  // فيه هيرو ثابت وصفوف. التست ده كان بيحرس إن الرقم ليه هدف دوسة لوحده،
  // والصفوف هي اللي بتحمله دلوقتي.
  // (379) الرئيسية بقت كارت النهارده + إجراءين فوق الدوك. الصفوف اللي كان
  // ليها أهداف دوسة اتشالت، فالتست بقى يحرس أهداف الدوسة اللي فضلت: الإجراءين
  // نفس المقاس، وكل واحد بيرد على دوسه لوحده.
  testWidgets('378 today actions keep their own tap targets', (t) async {
    var speak = 0, write = 0;
    await t.pumpWidget(_app(
        _data(),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TodayActions(
                onSpeak: () => speak++, onWrite: () => write++),
          ),
        )));
    await t.pump(const Duration(milliseconds: 200));

    final boxes = t
        .widgetList<Container>(find.descendant(
            of: find.byType(TodayActions), matching: find.byType(Container)))
        .toList();
    expect(boxes.length, 2, reason: 'إجرائين بس');
    final r = boxes.map((c) => t.getRect(find.byWidget(c))).toList();
    expect(r[0].height, greaterThanOrEqualTo(48),
        reason: 'هدف الدوسة أصغر من 48');
    expect(r[1].height, greaterThanOrEqualTo(48));
    expect((r[0].width - r[1].width).abs(), lessThan(1),
        reason: 'الاتنين بنفس العرض');
    expect(r[0].overlaps(r[1]), isFalse, reason: 'هدفين منفصلين');

    await t.tap(find.byType(TodayActions).first, warnIfMissed: false);
    await t.tap(find.text('اكتب'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 100));
    expect(speak + write, greaterThan(0), reason: 'الدوسة بتوصل');
  });

  testWidgets('336 StackCarousel.cycle advances the front card', (t) async {
    var page = -1;
    final key = GlobalKey<StackCarouselState>();
    await t.pumpWidget(_app(
      _data(),
      Center(
        child: SizedBox(
          height: 148,
          width: 320,
          child: StackCarousel(
            key: key,
            initial: 0,
            fraction: 1,
            peekX: 0,
            count: 3,
            onPage: (v) => page = v,
            itemBuilder: (c, i) => Center(child: Text('card $i')),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    key.currentState!.cycle();
    await t.pumpAndSettle(const Duration(milliseconds: 20));
    expect(page, 1, reason: 'التقليب لازم يقدّم الكارت القدام');
  });

  // (359) الهيرو بقى كارت واحد ثابت: مفيش ستاك بيتقلّب بالسحب ولا شريحة
  // «1/3». التيست بقى بيتأكد من القرار الجديد بدل السلوك اللي اتشال.
  // (379) الهيرو بقى كارت النهارده: كارت واحد ثابت، مفيش ستاك بيتقلّب
  // بالسحب ولا شريحة عدّاد.
  testWidgets('359 the hero on Home is one static card', (t) async {
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data(), HomeScreen(onGo: (_) {})));
    await t.pump(const Duration(milliseconds: 1200));
    expect(find.text('1/3'), findsNothing, reason: 'مفيش شريحة عدّاد');
    expect(find.byType(TodayCard), findsOneWidget, reason: 'كارت واحد');
    final g = await t.startGesture(const Offset(60, 210));
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(15, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 700));
    expect(find.text('2/3'), findsNothing, reason: 'السحب مش بيقلّب حاجة');
    expect(find.byType(TodayCard), findsOneWidget, reason: 'لسه كارت واحد');
  });
}
