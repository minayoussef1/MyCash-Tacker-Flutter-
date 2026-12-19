// (484) قاعدة الشريط: أي سطح عائم بيتثبت تحت لازم يقعد فوق الدوك بفجوة،
// وفوق الكومبوزر كمان لو ظاهر — وشريط التراجع بيقفل لوحده بعد خمس ثواني.
//   flutter test test/floating_band_484_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/shell.dart';
import 'package:mycash/ui/status_bar.dart';

AppData _data() {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'a1', type: 'expense', cat: 'مواصلات', note: 'مواصلات الشغل', amt: 46, date: d0, t: 770, w: 'w1'),
      Tx(id: 'a2', type: 'expense', cat: 'أكل', note: 'أكل', amt: 50, date: d0, t: 771, w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d) => ProviderScope(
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
                style: TextStyle(
                    fontFamily: 'PingAR',
                    color: Pal.light.text,
                    decoration: TextDecoration.none),
                child: StatusOverlays(child: w!),
              ),
            ),
          ),
        ),
        home: const Shell(),
      ),
    );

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

  Future<ProviderContainer> boot(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    return ProviderScope.containerOf(t.element(find.byType(Shell)));
  }

  testWidgets('484 شريط التراجع فوق الدوك وفوق الكومبوزر', (t) async {
    final c = await boot(t);
    c.read(appProvider.notifier).deleteTx('a1');
    // ٨٠٠ms: حفظ المتجر مؤجّل ٧٠٠، ولازم يتنفّذ قبل ما التست يخلص
    await t.pump(const Duration(milliseconds: 800));
    await t.pump(const Duration(milliseconds: 200));

    final bar = find.text(const Tr('ar').t('undo_tx'));
    expect(bar, findsOneWidget, reason: 'شريط التراجع لازم يكون ظاهر');
    final barBox = find.ancestor(of: bar, matching: find.byType(Container)).last;
    final barRect = t.getRect(barBox);
    final dockRect = t.getRect(find.byType(AppDock));
    final composerRect =
        t.getRect(find.byKey(const ValueKey('home-composer')));

    expect(barRect.bottom, lessThanOrEqualTo(dockRect.top - 12),
        reason: 'الشريط لازم يبعد عن حرف الدوك ١٢ على الأقل');
    expect(barRect.bottom, lessThanOrEqualTo(composerRect.top - 8),
        reason: 'الشريط لازم يقعد فوق الكومبوزر، مش فوق المايك بتاعه');
    // ignore: avoid_print
    print('BAR|bottom=${barRect.bottom} dockTop=${dockRect.top} '
        'composerTop=${composerRect.top}');
    // تفريغ مؤقتات التطبيق (تذكير/حفظ) قبل نهاية التست
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('484 شريط التراجع بيقفل لوحده بعد ٥ ثواني', (t) async {
    final c = await boot(t);
    c.read(appProvider.notifier).deleteTx('a1');
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text(const Tr('ar').t('undo_tx')), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text(const Tr('ar').t('undo_tx')), findsNothing,
        reason: 'ماكانش ليه مؤقت خالص قبل كده: كان بيفضل على الشاشة للأبد');
    expect(undoEntry.value, isNull);
  });
}
