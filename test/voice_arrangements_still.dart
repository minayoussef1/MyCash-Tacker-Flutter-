// (431) ستيلز ترتيب شاشة الإضافة بالصوت: (1) في الكومبوزر، (3) صفحة صوت كاملة.
//   flutter test test/voice_arrangements_still.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/add_screen.dart';
import 'shot.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 3; i++)
        Tx(
            id: 'e$i',
            type: 'expense',
            cat: 'أكل',
            amt: 90 + i * 35,
            note: 'سوبر ماركت',
            date: d(i),
            t: 700 + i * 40,
            w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: ColoredBox(
              color: Pal.light.page,
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                    fontFamily: 'PingAR',
                    color: Color(0xFF000000),
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
        ),
        home: home,
      ),
    );

List<double> _levels(int n) => [
      for (var i = 0; i < n; i++)
        i < 3 || i > n - 4
            ? 0.0
            : (0.3 + 0.7 * math.sin(i / 2.1).abs()) * (i % 4 == 0 ? .55 : 1.0),
    ];

Widget _wave(AppScope a, {required int n, required double bar, double gap = 3, double maxH = 22}) {
  final lv = _levels(n);
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final v in lv)
        Container(
          width: bar,
          height: 4 + v.clamp(0.0, 1.0) * maxH,
          margin: EdgeInsets.symmetric(horizontal: gap / 2),
          decoration: BoxDecoration(
            color: a.acc[0],
            borderRadius: BorderRadius.circular(bar / 2),
          ),
        ),
    ],
  );
}

Widget _circle(AppScope a, IconData icon, Color fill, Color color) => Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: Icon(icon, size: 17, color: color),
    );

Widget _badge(String n) => Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 14, top: 6, bottom: 6),
        child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: Color(0xFF1C1C1E), shape: BoxShape.circle),
        child: Text(n,
            style: const TextStyle(
                fontFamily: 'PingAR',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                decoration: TextDecoration.none)),
        ),
      ),
    );

/// (1) في الكومبوزر: نفس شريط الإدخال بقى سطح التسجيل، والفورم وراه ظاهر.
class _InComposer extends StatelessWidget {
  final Widget form;
  const _InComposer({required this.form});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Stack(
      children: [
        Positioned.fill(child: form),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x10, Sp.x12, Sp.x18),
            color: p.page,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // النص بيتكتب في نفس الخانة وهو بيتكلم.
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Sp.x14, vertical: Sp.x10),
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(Rd.l),
                    border: Border.all(color: p.line),
                  ),
                  child: Text('قهوة ٤٠ جنيه، سوبر ماركت',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontSize: Fs.p15_5,
                          color: p.text,
                          fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: Sp.x8),
                // نفس الكبسولة، بس في حالة تسجيل: ✕ / موجة / ✓
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(Rd.xxl),
                    border: Border.all(color: p.line),
                  ),
                  child: Row(
                    children: [
                      _circle(a, CupertinoIcons.xmark, const Color(0xFFFF3B30).withValues(alpha: .14), const Color(0xFFFF3B30)),
                      const SizedBox(width: Sp.x10),
                      Expanded(child: Center(child: _wave(a, n: 26, bar: 3))),
                      const SizedBox(width: Sp.x10),
                      _circle(a, CupertinoIcons.checkmark, a.acc[0], Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// (3) صفحة صوت كاملة: موجة كبيرة فوق، النص تحتها، والزرارين في الأطراف.
class _VoicePage extends StatelessWidget {
  const _VoicePage();

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Container(
      color: p.page,
      padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x14, Sp.x18, Sp.x24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _circle(a, CupertinoIcons.checkmark, a.acc[0], Colors.white),
              const Spacer(),
              _circle(a, CupertinoIcons.xmark, p.inp, p.mut),
            ],
          ),
          const SizedBox(height: Sp.x24),
          Text('إضافة بالصوت',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: Fs.p19, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: Sp.x6),
          Text('00:01.80',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: Sp.x18),
          SizedBox(height: 90, child: Center(child: _wave(a, n: 46, bar: 3.5, gap: 4, maxH: 74))),
          const SizedBox(height: Sp.x18),
          Container(
            padding: const EdgeInsets.all(Sp.x14),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('النص',
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
                const SizedBox(height: Sp.x6),
                Text('قهوة ٤٠ جنيه من سوبر ماركت النهاردة، ومواصلات ٦٥ جنيه تاكسي.',
                    style: TextStyle(
                        fontSize: Fs.p15_5, height: 1.5, color: p.text)),
              ],
            ),
          ),
          const Spacer(),
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.xxl),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _circle(a, CupertinoIcons.pause_fill, p.card ?? p.inp, p.text),
                const SizedBox(width: Sp.x10),
                Text('إيقاف مؤقت',
                    style: TextStyle(fontSize: Fs.p14_5, color: p.mut)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
    final ic = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/CupertinoIcons.ttf').readAsBytesSync())));
    await ic.load();
    final mi = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
    await mi.load();
  });

  Future<void> shot(WidgetTester t, String n, Widget body, String file) async {
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: Container(
            color: Pal.light.page,
            child: _app(
                _data(),
                Column(children: [
                  SizedBox(height: 44, child: _badge(n)),
                  Expanded(child: body),
                ])))));

    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('ARRSTILL|$file|${b.size.width}x${b.size.height}');
  }

  testWidgets('431 ترتيب 1: في الكومبوزر', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await shot(t, '1', const _InComposer(form: AddScreen()), 'voice_arr_1.png');
  });

  testWidgets('431 ترتيب 3: صفحة صوت كاملة', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await shot(t, '3', const _VoicePage(), 'voice_arr_3.png');
  });
}
