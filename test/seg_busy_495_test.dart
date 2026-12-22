// (495) قياسات السجمنت والسبينر: هندسة، مش بكسل — البكسل بيتقاس على الستل.
//  ١) مسار السجمنت ٣٢ و radius ٨، والمختار ٢٨ جواه.
//  ٢) مفيش شريحة نصها اتقصّ أو لفّ على سطرين.
//  ٣) السبينر في نص الشاشة بالظبط.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/ios_feedback.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/ui/log_screen.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 6; i++)
        Tx(
            id: 't$i',
            type: 'expense',
            cat: 'أكل',
            amt: 100.0 + i,
            note: 'حركة $i',
            date: d(i),
            t: 600 + i,
            w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: w!,
          ),
        ),
        home: home,
      ),
    );

void main() {
  testWidgets('495 السجمنت ٣٢ / radius ٨ ومفيش نص متقص', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final d = _data();
    await t.pumpWidget(_app(d, const Scaffold(body: LogScreen())));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('log-filter')));
    await t.pumpAndSettle();

    final track = t.getRect(find.byKey(const ValueKey('log-seg-track')));
    expect(track.height, closeTo(32, .01));
    final box = t.widget<Container>(find.byKey(const ValueKey('log-seg-track')));
    final deco = box.decoration as BoxDecoration;
    expect((deco.borderRadius as BorderRadius).topLeft.x, closeTo(8, .01));

    // المختار جوه المسار: ٣٢ − ٢×٢
    final sel = t.getRect(find.byKey(const ValueKey('log-seg-all')));
    expect(sel.height, closeTo(28, .01));

    // (529n) الحجم ما بيصغّرش: UISegmentedControl بيقصّ النص مش بيصغّره،
    // فالمهم إن كل شريحة سطر واحد بحجم Fs.sub بالظبط. هل النص بيدخل فعلاً
    // بيتقاس بالخط الحقيقي (كايرو) في ستيل الشيت، مش بخط التِست الصناعي.
    for (final k in ['all', 'month', 'last', 'week']) {
      final p = find.descendant(
          of: find.byKey(ValueKey('log-seg-$k')),
          matching: find.byType(RichText));
      final rp = t.renderObject<RenderParagraph>(p.first);
      expect(rp.size.height, lessThan(28), reason: 'نص $k لفّ على سطرين');
      expect(rp.text.style?.fontSize, Fs.sub,
          reason: 'حجم نص الشريحة $k اتغيّر');
    }
  });

  testWidgets('495 السبينر في نص الشاشة', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final d = _data();
    await t.pumpWidget(_app(d, const Scaffold(body: LogScreen())));
    await t.pumpAndSettle();
    showBusy(t.element(find.byType(LogScreen)));
    await t.pump(const Duration(milliseconds: 100));
    final r = t.getRect(find.byType(CupertinoActivityIndicator));
    expect(r.center.dx, closeTo(393 / 2, .5));
    expect(r.center.dy, closeTo(852 / 2, .5));
  });
}
