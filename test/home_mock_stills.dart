// (378) ستيلز تصميم للرئيسية: نفس الهيكل بتلات تعبيرات مختلفة.
// ملف مش _test: مش بيتجمّع مع السويت. بيتشغّل بالاسم:
//   flutter test test/home_mock_stills.dart
// بيكتب PNG في /downloads/home_mock_v{1,2,3}.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/theme/app_icons.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'shot.dart';

const _bg = Color(0xFFF3F2F7);
const _card = Colors.white;
const _ink = Color(0xFF111114);
const _mut = Color(0xFF8A8A8E);
const _line = Color(0xFFE8E8ED);
const _blue = Color(0xFF2F6BFF);

const _tileBlue = Color(0xFF3B82F6);
const _tileGreen = Color(0xFF22C55E);
const _tileOrange = Color(0xFFF59E0B);
const _tilePurple = Color(0xFF8B5CF6);
const _tileRed = Color(0xFFEF4444);

class _RowData {
  final Color color;
  final String icon;
  final String label;
  final String? sub;
  final String value;
  const _RowData(this.color, this.icon, this.label, this.value, [this.sub]);
}

const _quick = [
  _RowData(_tileBlue, 'cal', 'الأيام المتبقية', '12 يوم'),
  _RowData(_tileGreen, 'plus', 'إجمالي الدخل', '1,200 ج.م'),
];
const _next = [
  _RowData(_tileOrange, 'bill', 'قسط التليفون', '350 ج.م',
      'السبت 19 ديسمبر · فاتورة'),
];
const _numbers = [
  _RowData(_tilePurple, 'down', 'الديون والسلف',
      '0 ج.م'),
  _RowData(_tileBlue, 'chart', 'ملخص الأسبوع', '340 ج.م'),
  _RowData(_tileRed, 'trend', 'توقع آخر الشهر', '−210 ج.م'),
];

const _captions = [
  ('أ — الموك زي ما هو مرسوم', 'هيرو أزرق متدرّج + تلات كروت مجمّعة منفصلة'),
  ('ب — هيرو أبيض مجمّع', 'نفس الترتيب، والهيرو كارت أبيض زي Settings'),
  ('ج — كارت واحد', 'نفس الهيرو الأزرق، وكل اللي تحته في كارت واحد بفواصل'),
  ('د — تينت', 'هيرو غسلة أزرق فاتح، وأيقونات رمادية بدل المربعات الملوّنة'),
  ('هـ — مقسوم', 'الهيرو ناحية للرصيد وناحية للمتاح والمصروف'),
  ('و — كثيف', 'هيرو أقصر بسطر واحد، وصفوف أضيق'),
];

class HomeMock extends StatelessWidget {
  final int variant;
  const HomeMock({super.key, required this.variant});

  @override
  Widget build(BuildContext context) {
    final v = variant;
    final heroStyle = switch (v) {
      2 => 'white',
      4 => 'tint',
      5 => 'split',
      6 => 'short',
      _ => 'gradient',
    };
    final mono = v == 4;
    final dense = v == 6;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: _bg,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              const SizedBox(height: 14),
              _hero(style: heroStyle),
              const SizedBox(height: 18),
              if (v == 3) _oneCard() else ...[
                _section('نظرة سريعة'),
                _cardOf(_quick, mono: mono, dense: dense),
                SizedBox(height: dense ? 12 : 16),
                _section('الجاي'),
                _cardOf(_next, mono: mono, dense: dense),
                SizedBox(height: dense ? 12 : 16),
                _section('أرقام'),
                _cardOf(_numbers, mono: mono, dense: dense),
              ],
              const Spacer(),
              _caption(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: const MockEyeIcon(size: 17, color: Color(0xFF4A4A4F)),
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text('أهلاً، صديقي',
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800, color: _ink)),
              SizedBox(height: 3),
              Text('الأربعاء 16 ديسمبر 2026',
                  style: TextStyle(fontSize: 12, color: _mut)),
            ],
          ),
        ],
      );

  Widget _hero({required String style}) {
    final grad = style == 'gradient' || style == 'short';
    final tint = style == 'tint';
    final fg = grad ? Colors.white : _ink;
    final sub = grad ? const Color(0xD9FFFFFF) : _mut;
    final line = grad ? const Color(0x33FFFFFF) : _line;
    final bg = tint ? const Color(0xFFEAF1FF) : _card;

    Widget amount(String v, {double size = 34}) => Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(v,
                style: TextStyle(
                    fontSize: size,
                    fontWeight: FontWeight.w800,
                    color: fg,
                    height: 1.1)),
            const SizedBox(width: 6),
            Text('ج.م',
                style: TextStyle(
                    fontSize: size / 2, fontWeight: FontWeight.w600, color: fg)),
          ],
        );

    Widget label(String v) => Text(v,
        style: TextStyle(fontSize: 13, color: sub, height: 1.3));

    Widget ring({bool light = false}) => SizedBox(
          width: 34,
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(34),
                painter: _Ring(
                    pct: .22,
                    track: light ? const Color(0xFFD6E2FA) : const Color(0x40FFFFFF),
                    arc: light ? _blue : Colors.white),
              ),
              Text('22%',
                  style: TextStyle(
                      fontSize: 9.5, fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        );

    Widget pill() => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: grad ? const Color(0x2EFFFFFF) : const Color(0xFFF1F1F5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('خالص', style: TextStyle(fontSize: 12.5, color: sub)),
            const SizedBox(width: 5),
            Text('820 ج.م',
                style: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: fg)),
          ]),
        );

    final body = <Widget>[
      label('إجمالي رصيدك'),
      const SizedBox(height: 2),
    ];

    if (style == 'split') {
      // ناحية للرصيد وناحية للمتاح والمصروف، بفاصل رأسي رفيع.
      body.addAll([
        IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: amount('820')),
            Container(width: .6, color: line),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('المتاح',
                    style: TextStyle(fontSize: 11.5, color: sub)),
                Text('180 ج.م',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 8),
                Text('صرفت من الشهر',
                    style: TextStyle(fontSize: 11.5, color: sub)),
                Text('820 ج.م',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
              ],
            ),
          ],
        ),
        ),
      ]);
    } else {
      body.addAll([
        amount('820'),
        const SizedBox(height: 6),
        Text('المتاح بعد الديون والفواتير 180 ج.م',
            style: TextStyle(fontSize: 12, color: sub)),
      ]);
      if (style != 'short') {
        body.addAll([
          const SizedBox(height: 12),
          Container(height: .6, color: line),
          const SizedBox(height: 10),
          Row(
            children: [
              ring(light: tint || !grad),
              const SizedBox(width: 8),
              pill(),
              const Spacer(),
              Text('صرفت من الشهر',
                  style: TextStyle(fontSize: 12, color: sub)),
            ],
          ),
        ]);
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: grad
            ? const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF3C79F8), Color(0xFF2359DF)],
              )
            : null,
        color: grad ? null : bg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: body,
      ),
    );
  }

  Widget _section(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(s,
            style: const TextStyle(
                fontSize: 12.5, color: _mut, fontWeight: FontWeight.w500)),
      );

  Widget _cardOf(List<_RowData> rows,
          {bool mono = false, bool dense = false}) =>
      Container(
        decoration: BoxDecoration(
            color: _card, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsets.only(right: mono ? 40 : 56),
                  child: Container(height: .6, color: _line),
                ),
              _row(rows[i], mono: mono, dense: dense),
            ],
          ],
        ),
      );

  Widget _oneCard() {
    Widget head(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Text(s,
              style: const TextStyle(
                  fontSize: 12.5, color: _mut, fontWeight: FontWeight.w500)),
        );
    return Container(
      decoration: BoxDecoration(
          color: _card, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head('نظرة سريعة'),
          _row(_quick[0]),
          _dividerInset(),
          _row(_quick[1]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(height: .6, color: _line),
          ),
          head('الجاي'),
          _row(_next[0]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(height: .6, color: _line),
          ),
          head('أرقام'),
          _row(_numbers[0]),
          _dividerInset(),
          _row(_numbers[1]),
          _dividerInset(),
          _row(_numbers[2]),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _dividerInset() => Padding(
        padding: const EdgeInsets.only(right: 56),
        child: Container(height: .6, color: _line),
      );

  Widget _row(_RowData r, {bool mono = false, bool dense = false}) => Padding(
        padding: EdgeInsets.fromLTRB(12, dense ? 8 : 11, 12, dense ? 8 : 11),
        child: Row(
          children: [
            if (mono)
              SizedBox(
                width: 22,
                child: Center(
                    child: AppIcon(r.icon, size: 17, color: _mut, stroke: 1.9)),
              )
            else
              Container(
                width: dense ? 26 : 30,
                height: dense ? 26 : 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: r.color,
                  borderRadius: BorderRadius.circular(dense ? 8 : 9),
                ),
                child: AppIcon(r.icon,
                    size: dense ? 16 : 18, color: Colors.white, stroke: 2.0),
              ),
            SizedBox(width: mono ? 10 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: _ink)),
                  if (r.sub != null) ...[
                    const SizedBox(height: 2),
                    Text(r.sub!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(fontSize: 11.5, color: _mut)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(r.value,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF3C3C43))),
            const SizedBox(width: 4),
            const MockChevron(size: 14, color: Color(0xFFC4C4C9)),
          ],
        ),
      );

  Widget _caption() {
    final c = _captions[variant - 1];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
          color: const Color(0xFFECEBF2),
          borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(c.$1,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 2),
          Text(c.$2,
              style: const TextStyle(fontSize: 11.5, color: _mut)),
        ],
      ),
    );
  }
}

class _Ring extends CustomPainter {
  final double pct;
  final Color track, arc;
  _Ring({required this.pct, required this.track, required this.arc});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2;
    final t = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = track;
    canvas.drawCircle(c, r, t);
    final a = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = arc;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.5708,
        6.2832 * pct, false, a);
  }

  @override
  bool shouldRepaint(_Ring o) => o.pct != pct;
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
    loadedFonts.add('PingAR');
    try {
      final ci = FontLoader('CupertinoIcons')
        ..addFont(rootBundle
            .load('packages/cupertino_icons/assets/CupertinoIcons.ttf'));
      await ci.load();
    } catch (e) {
      // ignore: avoid_print
      print('NOICONS|$e');
    }
  });
  tearDownAll(() => loadedFonts.remove('PingAR'));

  for (final v in [1, 2, 3, 4, 5, 6]) {
    testWidgets('still $v', (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 916) * dpr;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.light,
            useMaterial3: true,
            fontFamily: 'PingAR',
            fontFamilyFallback: kMockFontFallback,
            scaffoldBackgroundColor: _bg,
          ),
          home: const SizedBox.shrink(),
        ),
      ));
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.light,
            useMaterial3: true,
            fontFamily: 'PingAR',
            fontFamilyFallback: kMockFontFallback,
          ),
          home: Scaffold(backgroundColor: _bg, body: HomeMock(variant: v)),
        ),
      ));
      await t.pump(const Duration(milliseconds: 200));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/home_mock_v$v.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
      expect(b.size.width, greaterThan(0));
      // ignore: avoid_print
      print('STILL|$v|${b.size.width}x${b.size.height}');
    });
  }
}
