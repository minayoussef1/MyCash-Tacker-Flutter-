// (530) كارت الرد على سؤال بالصوت.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/ask_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ask_card.dart';

Widget _app(Widget child) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AppScope(
          pal: Pal.light,
          tr: const Tr('ar'),
          perf: Perf.high,
          acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1)),
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );

Tx _tx(String id, String date, num amt, String bill, {String img = ''}) => Tx(
      id: id,
      type: 'expense',
      cat: 'فواتير',
      amt: amt,
      note: '',
      date: date,
      t: 0,
      w: 'w1',
      extra: {
        if (img.isNotEmpty) 'img': img,
        if (bill.isNotEmpty) 'bill': bill,
      },
    );

void main() {
  late String tmp;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('receipts').path;
    // صورة صغيرة حقيقية عشان Image.file ما تفشلش في التست
    final f = File('$tmp/a.png');
    f.writeAsBytesSync(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
      0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1,
      8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 10, 73, 68, 65,
      84, 120, 156, 99, 0, 1, 0, 0, 5, 0, 1, 13, 10, 45, 180,
      0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
    ]);
  });

  testWidgets('إيصال واحد: كارت واحد وفيه النوع والمبلغ', (t) async {
    var opened = '';
    await t.pumpWidget(_app(AskAnswer(
      q: parseAsk('فين إيصال المية بتاع شهر ٦/٢٠٢٦'),
      hits: [_tx('1', '2026-06-14', 180, 'مياه', img: '$tmp/a.png')],
      onOpen: (x) => opened = x.id,
      onSave: (_) {},
    )));
    await t.pump();
    expect(find.textContaining('لقيتلك إيصال واحد'), findsOneWidget);
    expect(find.textContaining('فاتورة مياه'), findsOneWidget);
    expect(find.textContaining('يونيو'), findsWidgets);
    expect(find.text('افتح أو نزّل الصورة'), findsOneWidget);
    await t.tap(find.text('افتح أو نزّل الصورة'));
    expect(opened, '1');
  });

  testWidgets('أكتر من إيصال: كروت صغيرة كلها من غير ما نضيّق', (t) async {
    await t.pumpWidget(_app(AskAnswer(
      q: const AskQuery(bill: 'مياه', month: 6, year: 2026),
      hits: [
        _tx('1', '2026-06-14', 180, 'مياه', img: '$tmp/a.png'),
        _tx('2', '2026-06-20', 150, 'مياه', img: '$tmp/a.png'),
      ],
      onOpen: (_) {},
      onSave: (_) {},
    )));
    await t.pump();
    expect(find.textContaining('لقيتلك'), findsOneWidget);
    expect(find.textContaining('إيصالات'), findsWidgets);
    // الكروت الصغيرة من غير سطر التنزيل
    expect(find.text('افتح أو نزّل الصورة'), findsNothing);
  });

  testWidgets('مفيش نتيجة: رد نصي مش كارت', (t) async {
    await t.pumpWidget(_app(AskAnswer(
      q: const AskQuery(bill: 'غاز', month: 5, year: 2026),
      hits: const [],
      onOpen: (_) {},
      onSave: (_) {},
    )));
    await t.pump();
    expect(find.textContaining('ملقيتش إيصال'), findsOneWidget);
    expect(find.text('افتح أو نزّل الصورة'), findsNothing);
  });
}
