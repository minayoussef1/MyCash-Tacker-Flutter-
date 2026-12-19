// (378) ستيلز اتجاه «الرئيسية عن النهارده»: نفس الفكرة بتلات تعبيرات.
// ملف مش _test (مش بيتجمّع مع السويت):
//   flutter test test/home_today_stills.dart
// بيكتب /downloads/home_today_v{1,2,3}.png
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
const _ink = Color(0xFF111114);
const _mut = Color(0xFF8A8A8E);
const _line = Color(0xFFE4E4EA);
const _blue = Color(0xFF2F6BFF);
const _card = Colors.white;

class _Entry {
  final String name, time, amount;
  const _Entry(this.name, this.time, this.amount);
}

const _entriesOver = [
  _Entry('قهوة الصبح', '8:40 ص', '45 ج.م'),
  _Entry('سوبرماركت', '1:15 م', '180 ج.م'),
  _Entry('تاكسي', '6:30 م', '115 ج.م'),
  _Entry('صيدلية', '9:10 م', '80 ج.م'),
];

const _entries = [
  _Entry('قهوة الصبح', '8:40 ص', '45 ج.م'),
  _Entry('سوبرماركت', '1:15 م', '180 ج.م'),
  _Entry('تاكسي', '6:30 م', '115 ج.م'),
];

const _red = Color(0xFFE5484D);

const _captions6 = [
  ('١ — كارت أبيض', 'الرقم اليومي، وتحته المتاح والمصروف'),
  ('٢ — كارت أزرق (ب)', 'نفس الكارت بتدرّج التطبيق، والنص أبيض'),
  ('٢ب — كارت أزرق (تعدّي)', 'الزيادة في بِل أحمر جنب الرقم، مش نص أحمر على أزرق'),
  ('٣ — من غير كارت (ج)', 'الرقم هو العنوان الكبير، وسطر واحد تحته'),
  ('٤ — كارت بشريط (د)', 'شريط رفيع بيوري المصروف من المسموح بالشكل'),
  ('يوم فاضي', 'مفيش حركات النهارده: الكارت زي ما هو، والكلام بدل القايمة'),
  ('المتاح سالب', 'مفيش حاجة النهارده بالكلام، مش صفر'),
];

const _captions = [
  ('١ — الرقم في النص', 'رقم كبير في وسط الشاشة، والحركات تحته صفوف بسيطة'),
  ('٢ — الرقم هو العنوان', 'الرقم نفسه هو العنوان الكبير، والحركات خط زمني بنقط'),
  ('٣ — الرقم في كارت', 'الرقم في كارت واخد نص الشاشة، والحركات تحته صفوف'),
  ('٢ — الرقم هو العنوان (بعد التعديل)', 'خط زمني أضيق، وسطر الشهر فوق الكبسولة'),
  ('٢ — يوم فاضي', 'أول يوم للمستخدم: مفيش حركات، ومفيش فراغ ميت'),
];

class TodayMock extends StatelessWidget {
  final int variant;
  const TodayMock({super.key, required this.variant});

  @override
  Widget build(BuildContext context) {
    final v = variant;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: _bg,
        child: Column(
          children: [
            const SizedBox(height: 8),
            // مقبض الشيت: أرقام الشهر بقت تحت السحب
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                  color: const Color(0xFFD4D4DA),
                  borderRadius: BorderRadius.circular(3)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 18),
                    if (v == 1) _centeredNumber(),
                    if (v == 2 || v == 4 || v == 5) _titleNumber(),
                    if (v == 3) _cardNumber(),
                    if (v >= 6 && v != 11) _dailyNumber(),
                    if (v == 11) _noCardNumber(),
                    if (v >= 6) _afterCard(),
                    if (v >= 6) ...[
                      const Spacer(),
                      _monthLine(),
                      const SizedBox(height: 12),
                      _twoActions(),
                    ] else if (variant == 5) ...[
                      // (378) اليوم الفاضي: الكبسولة تطلع تحت الكلام على
                      // طول — الصوت هو اللي بيملا الفراغ، مش رقم صفر.
                      const SizedBox(height: 20),
                      _capsule(),
                      const Spacer(),
                      _monthLine(),
                    ] else ...[
                      if (v != 3) const Spacer(),
                      if (variant == 4) ...[
                        _monthLine(),
                        const SizedBox(height: 14),
                      ],
                      _capsule(),
                    ],
                    const SizedBox(height: 10),
                    if (v != 13) _caption(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration:
                const BoxDecoration(color: _card, shape: BoxShape.circle),
            child: const MockEyeIcon(size: 16, color: Color(0xFF4A4A4F)),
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
              SizedBox(height: 2),
              Text('الرصيد 4,440 ج.م',
                  style: TextStyle(fontSize: 12.5, color: _mut)),
            ],
          ),
        ],
      );

  Widget _big({bool empty = false}) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(empty ? '0' : '340',
              style: const TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                  height: 1.0)),
          const SizedBox(width: 8),
          const Text('ج.م',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w600, color: _mut)),
        ],
      );

  Widget _centeredNumber() => Column(
        children: [
          const Text('صرفت النهارده',
              style: TextStyle(fontSize: 13, color: _mut)),
          const SizedBox(height: 6),
          Center(child: _big(empty: variant == 5)),
          const SizedBox(height: 22),
          _plainList(),
        ],
      );

  Widget _titleNumber() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('صرفت النهارده',
              style: TextStyle(fontSize: 13, color: _mut)),
          const SizedBox(height: 2),
          _big(empty: variant == 5),
          SizedBox(height: variant == 4 || variant == 5 ? 12 : 20),
          if (variant == 5)
            const Padding(
              padding: EdgeInsets.only(top: 6, bottom: 2),
              child: Text('لسه مسجّلتش حاجة النهارده',
                  style: TextStyle(fontSize: 14, color: _mut)),
            )
          else
            _timeline(tight: variant == 4),
        ],
      );

  Widget _cardNumber() => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    color: _card, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('صرفت النهارده',
                        style: TextStyle(fontSize: 13, color: _mut)),
                    const SizedBox(height: 6),
                    Center(child: _big(empty: variant == 5)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _plainList(),
            const SizedBox(height: 8),
          ],
        ),
      );

  // style: white | blue | bar ; state: normal | empty | negative | over
  (String, String) _variantSpec(int v) => switch (v) {
        9 => ('blue', 'normal'),
        10 => ('blue', 'over'),
        11 => ('none', 'normal'),
        12 => ('bar', 'normal'),
      13 => ('blue', 'normal'),
        7 => ('white', 'empty'),
        8 => ('white', 'negative'),
        _ => ('white', 'normal'),
      };

  Widget _dailyNumber() {
    final (style, state) = _variantSpec(variant);
    const daily = 355;
    final spent = switch (state) { 'empty' => 0, 'over' => 420, _ => 340 };
    final over = spent > daily;
    final negative = state == 'negative';
    final blue = style == 'blue';
    final fg = blue ? Colors.white : _ink;
    final sub = blue ? const Color(0xD9FFFFFF) : _mut;

    Widget amount() => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('$daily',
                style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    color: fg,
                    height: 1.0)),
            const SizedBox(width: 6),
            Text('ج.م',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: fg)),
            if (over && blue) ...[
              const SizedBox(width: 10),
              // على الأزرق الأحمر نص مش مقروء: بِل أحمر جنب الرقم.
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: _red, borderRadius: BorderRadius.circular(8)),
                child: const Text('+65',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ),
            ],
          ],
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: blue ? null : _card,
        gradient: blue
            ? const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF3C79F8), Color(0xFF2359DF)],
              )
            : null,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('تقدر تصرف النهارده',
              style: TextStyle(fontSize: 12.5, color: sub)),
          const SizedBox(height: 2),
          if (negative)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('مفيش حاجة النهارده',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _red)),
            )
          else
            amount(),
          if (style == 'bar') ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: LinearProgressIndicator(
                  value: (spent / daily).clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: const Color(0xFFE1E1E8),
                  valueColor: AlwaysStoppedAnimation<Color>(
                      over ? _red : _blue),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text('$spent من $daily',
                style: TextStyle(fontSize: 11.5, color: sub)),
          ],
          const SizedBox(height: 6),
          Text(negative ? 'المتاح −40 ج.م' : 'المتاح 4,260 ج.م',
              style: TextStyle(fontSize: 12, color: sub)),
          const SizedBox(height: 1),
          Text('صرفت النهارده $spent ج.م',
              style: TextStyle(
                  fontSize: 12,
                  color: blue
                      ? const Color(0xD9FFFFFF)
                      : (over ? _red : _mut),
                  fontWeight: over ? FontWeight.w600 : FontWeight.w400)),
        ],
      ),
    );
  }

  /// ج: من غير كارت — الرقم هو العنوان الكبير.
  Widget _noCardNumber() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: const [
              Text('355',
                  style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1.0)),
              SizedBox(width: 6),
              Text('ج.م',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: _mut)),
            ],
          ),
          const SizedBox(height: 6),
          const Text('صرفت النهارده 340 ج.م',
              style: TextStyle(fontSize: 13, color: _mut)),
        ],
      );

  Widget _afterCard() => variant == 7
      ? const Padding(
          padding: EdgeInsets.only(top: 18),
          child: Text('لسه مسجّلتش حاجة النهارده',
              style: TextStyle(fontSize: 14, color: _mut)),
        )
      : Padding(
          padding: const EdgeInsets.only(top: 18),
          child: _timeline(tight: true),
        );

  Widget _twoActions() => Row(
        children: [
          Expanded(
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                  color: _blue, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  AppIcon('mic', size: 19, color: Colors.white, stroke: 2.0),
                  SizedBox(width: 8),
                  Text('اتكلم',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  AppIcon('edit', size: 19, color: _ink, stroke: 2.0),
                  SizedBox(width: 8),
                  Text('اكتب',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _ink)),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _plainList() => Column(
        children: [
          for (var i = 0; i < _entries.length; i++) ...[
            if (i > 0) Container(height: .6, color: _line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_list[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            color: _ink)),
                  ),
                  Text(_list[i].time,
                      style: const TextStyle(fontSize: 12, color: _mut)),
                  const SizedBox(width: 12),
                  Text(_list[i].amount,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _ink)),
                ],
              ),
            ),
          ],
        ],
      );

  List<_Entry> get _list =>
      _variantSpec(variant).$2 == 'over' ? _entriesOver : _entries;

  Widget _timeline({bool tight = false}) => Column(
        children: [
          for (var i = 0; i < _list.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          margin: EdgeInsets.only(top: tight ? 5 : 6),
                          decoration: const BoxDecoration(
                              color: _blue, shape: BoxShape.circle),
                        ),
                        if (i != _list.length - 1)
                          Expanded(
                              child: Container(width: 1.5, color: _line)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: tight ? 10 : 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_list[i].name,
                                    style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w500,
                                        color: _ink)),
                                Text(_list[i].time,
                                    style: const TextStyle(
                                        fontSize: 12, color: _mut)),
                              ],
                            ),
                          ),
                          Text(_list[i].amount,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: _ink)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );

  Widget _monthLine() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: const [
              Text('الشهر',
                  style: TextStyle(fontSize: 12.5, color: _mut)),
              Spacer(),
              Text('4,200 من 6,000',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _ink)),
            ],
          ),
          const SizedBox(height: 6),
          // شريط رفيع بيمتلّي من اليمين (RTL) زي أي مؤشّر في iOS.
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: LinearProgressIndicator(
                value: .70,
                minHeight: 3,
                backgroundColor: const Color(0xFFE1E1E8),
                valueColor: const AlwaysStoppedAnimation<Color>(_blue),
              ),
            ),
          ),
        ],
      );

  Widget _capsule() => Container(
        height: 56,
        decoration: BoxDecoration(
            color: _blue, borderRadius: BorderRadius.circular(28)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppIcon('mic', size: 21, color: Colors.white, stroke: 2.0),
            const SizedBox(width: 10),
            const Text('اتكلم وسجّل',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ],
        ),
      );

  Widget _caption() {
    final idx = switch (variant) {
      6 => 0, 9 => 1, 10 => 2, 11 => 3, 12 => 4, 7 => 5, 8 => 6, 13 => 1,
      _ => variant - 1,
    };
    final c = variant >= 6 ? _captions6[idx] : _captions[idx];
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
          Text(c.$2, style: const TextStyle(fontSize: 11.5, color: _mut)),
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
    loadedFonts.add('PingAR');
  });
  tearDownAll(() => loadedFonts.remove('PingAR'));

  for (final v in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]) {
    testWidgets('today still $v', (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = Size(393, v == 13 ? 852 : 916) * dpr;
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
          ),
          home: Scaffold(backgroundColor: _bg, body: TodayMock(variant: v)),
        ),
      ));
      await t.pump(const Duration(milliseconds: 200));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/home_today_v$v.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('TODAY|$v|${b.size.width}x${b.size.height}');
    });
  }
}
