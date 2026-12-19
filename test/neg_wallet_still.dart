// (433) ستيلز المحفظة السالبة: كارت المحافظ وفيه محفظة تحت الصفر + الإجراء،
// وشيت التحويل مرتّب. مش مبني في التطبيق — معاينة بس.
//   flutter test test/neg_wallet_still.dart
import 'dart:io';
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
import 'package:mycash/core/i18n/names.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/save_morph.dart';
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
            amt: 40 + i * 12,
            note: 'سوبر ماركت',
            date: d(i),
            t: 700 + i * 40,
            w: 'w1'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: -134),
      Wallet(id: 'w2', name: 'بنك', open: 3241.81),
    ],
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

/// صف محفظة: رمز واسم، المبلغ في الآخر. السالب بلون المصروف.
Widget _walletRow(AppScope a, String name, IconData ico, num bal, String cur,
    {Widget? action}) {
  final p = a.pal;
  final neg = bal < 0;
  return Column(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
        child: Row(
          children: [
            Icon(ico, size: 18, color: neg ? expText(p) : p.mut),
            const SizedBox(width: Sp.x10),
            Expanded(
              child: Text(name,
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w600,
                      color: p.text)),
            ),
            Text(amtText(bal, cur),
                style: TextStyle(
                    fontSize: Fs.body,
                    fontWeight: neg ? FontWeight.w800 : FontWeight.w700,
                    color: neg ? expText(p) : p.text)),
            const SizedBox(width: 4),
            Icon(CupertinoIcons.chevron_left, size: 13, color: p.mut),
          ],
        ),
      ),
      if (action != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x12),
          child: action,
        ),
    ],
  );
}

/// الإجراء الواحد: تحويل مُعبّى بالعجز من محفظة تغطيه.
Widget _coverAction(AppScope a, num deficit, String cur, String fromName) {
  final p = a.pal;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x10),
    decoration: BoxDecoration(
      color: expText(p).withValues(alpha: .08),
      borderRadius: BorderRadius.circular(Rd.m),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text('غطّي العجز: ${amtText(deficit, cur)} من $fromName',
              style: TextStyle(
                  fontSize: Fs.bodyS,
                  fontWeight: FontWeight.w700,
                  color: expText(p))),
        ),
        Icon(CupertinoIcons.chevron_left, size: 13, color: expText(p)),
      ],
    ),
  );
}

class _CardStill extends StatelessWidget {
  const _CardStill();
  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Container(
      color: p.page,
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x30, Sp.x16, Sp.x16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('المحافظ',
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: Sp.x12),
          IosCard(
            padding: const EdgeInsets.symmetric(vertical: Sp.x2),
            child: Column(
              children: [
                _walletRow(a, 'كاش', CupertinoIcons.creditcard, -134, 'ج.م',
                    action: _coverAction(a, 134, 'ج.م', 'بنك')),
                Divider(height: .6, thickness: .6, color: kSepLine),
                _walletRow(a, 'بنك', CupertinoIcons.briefcase, 3241.81, 'ج.م'),
              ],
            ),
          ),
          const SizedBox(height: Sp.x8),
          Text('الرقم نفسه أحمر، والقيمة تغطي العجز بالظبط من محفظة واحدة تكفيه.',
              style: TextStyle(fontSize: Fs.sub, color: p.mut, height: 1.4)),
        ],
      ),
    );
  }
}

class _SheetStill extends StatelessWidget {
  const _SheetStill();

  Widget _row(AppScope a, String label, Widget value, {bool last = false}) {
    final p = a.pal;
    return Column(
      children: [
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
          child: Row(
            children: [
              Text(label, style: TextStyle(fontSize: Fs.body, color: p.mut)),
              const Spacer(),
              value,
            ],
          ),
        ),
        // (434) الفاصل من حرف النص لآخر الكارت، مش من الحرف للطرف التاني.
        if (!last)
          Divider(height: .6, thickness: .6, indent: 56, color: kSepLine),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    // (434) سطح الشيت = الخلفية المجمّعة (F2F2F7)، والكارت أبيض فوقها،
    // زي باقي التطبيق — قبل كده كان أبيض على أبيض فمفيش حد.
    const grouped = Color(0xFFF2F2F7);
    return Container(
      color: p.page,
      child: Column(
        children: [
          const Spacer(),
          Container(
            decoration: const BoxDecoration(
              color: grouped,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(Rd.xl)),
            ),
            padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x10, Sp.x16, Sp.x24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: p.line,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: Sp.x14),
                Text('تحويل بين المحافظ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: p.text)),
                const SizedBox(height: Sp.x14),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(cardRadiusOf(p)),
                  ),
                  child: Column(
                    children: [
                      _row(
                        a,
                        'من',
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('بنك',
                              style: TextStyle(
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w600,
                                  color: p.text)),
                          const SizedBox(width: 4),
                          Icon(CupertinoIcons.chevron_down, size: 13, color: p.mut),
                        ]),
                      ),
                      _row(
                        a,
                        'إلى',
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('كاش',
                              style: TextStyle(
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w600,
                                  color: p.text)),
                          const SizedBox(width: 4),
                          Icon(CupertinoIcons.chevron_down, size: 13, color: p.mut),
                        ]),
                      ),
                      // المبلغ: أهم حاجة في الشيت — خانة حقيقية بخط كبير.
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Sp.x14, vertical: Sp.x10),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('المبلغ',
                                style: TextStyle(fontSize: Fs.small, color: p.mut)),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text('134',
                                    style: TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w800,
                                        color: p.text,
                                        height: 1.1)),
                                const SizedBox(width: 6),
                                Text('ج.م',
                                    style: TextStyle(
                                        fontSize: Fs.title,
                                        fontWeight: FontWeight.w700,
                                        color: p.mut)),
                                const Spacer(),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Divider(
                          height: .6, thickness: .6, indent: 56, color: kSepLine),
                      _row(
                        a,
                        'التاريخ',
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(
                              '${wdNames('ar')[DateTime(2026, 12, 18).weekday - 1]}، '
                              '${d2a(18)} ${monthNames('ar')[11]} ${d2a(2026)}',
                              style: TextStyle(
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w600,
                                  color: p.text)),
                          const SizedBox(width: 4),
                          Icon(CupertinoIcons.chevron_down,
                              size: 13, color: p.mut),
                        ]),
                        last: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.x18),
                SizedBox(
                  width: double.infinity,
                  child: SaveMorphButton(
                    label: 'تحويل',
                    color: a.acc[0],
                    onCommit: () async => true,
                    onDone: () {},
                  ),
                ),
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

  Future<void> shot(WidgetTester t, Widget body, String file) async {
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: Container(color: Pal.light.page, child: _app(_data(), body))));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('NEGSTILL|$file|${b.size.width}x${b.size.height}');
  }

  testWidgets('433 كارت المحافظ بمحفظة سالبة', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await shot(t, const _CardStill(), 'neg_card_433.png');
  });

  testWidgets('433 شيت التحويل مرتّب', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await shot(t, const _SheetStill(), 'neg_sheet_433.png');
  });
}
