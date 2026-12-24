// (529be) مجموعة أيقونات مصوّرة: كل أيقونة بتونين على الأقل + تفصيلة داخلية
// بتدي عمق، مش شكل بلون واحد. مرسومة كلها بـCustomPaint على شبكة ٢٤.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

enum IllKind { coins, cash, vodafone, bank, clock, car, food, transfer }

class IllPalette {
  final Color main;
  final Color light;
  final Color deep;
  const IllPalette(this.main, this.light, this.deep);
}

const _blue = IllPalette(Color(0xFF3D7BFF), Color(0xFF8FB4FF), Color(0xFF1A45C4));
const _bankBlue =
    IllPalette(Color(0xFF4E6FBF), Color(0xFF8CA5DC), Color(0xFF28407E));
const _red = IllPalette(Color(0xFFE60000), Color(0xFFFF5C5C), Color(0xFFA80000));
const _green =
    IllPalette(Color(0xFF34A853), Color(0xFF6FCC86), Color(0xFF1B6B31));
const _violet =
    IllPalette(Color(0xFF4A5BE0), Color(0xFF8F9BF5), Color(0xFF26329E));

IllPalette illPalette(IllKind k) => switch (k) {
      IllKind.coins => _blue,
      IllKind.cash => _blue,
      IllKind.vodafone => _red,
      IllKind.bank => _bankBlue,
      IllKind.clock => _blue,
      IllKind.car => _violet,
      IllKind.food => _green,
      IllKind.transfer => _violet,
    };

Color illTile(IllKind k) => switch (k) {
      IllKind.coins => const Color(0xFFE3ECFF),
      IllKind.cash => const Color(0xFFDCE8FA),
      IllKind.vodafone => const Color(0xFFFBE0E2),
      IllKind.bank => const Color(0xFFE1E9F7),
      IllKind.clock => const Color(0xFFE3ECFF),
      IllKind.car => const Color(0xFFE4E4FB),
      IllKind.food => const Color(0xFFDCF0E2),
      IllKind.transfer => const Color(0xFFE4E4FB),
    };

class IllIcon extends StatelessWidget {
  final IllKind kind;
  final double size;
  final IllPalette? palette;
  const IllIcon(this.kind, {super.key, required this.size, this.palette});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
            painter: _IllPainter(kind, palette ?? illPalette(kind))),
      );
}

class _IllPainter extends CustomPainter {
  final IllKind kind;
  final IllPalette pal;
  _IllPainter(this.kind, this.pal);

  Paint get _main => Paint()..color = pal.main;
  Paint get _light => Paint()..color = pal.light;
  Paint get _deep => Paint()..color = pal.deep;
  Paint get _white => Paint()..color = const Color(0xFFFFFFFF);

  Paint _grad(Rect r, {bool dark = false}) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: dark ? [pal.main, pal.deep] : [pal.light, pal.main],
    ).createShader(r);

  // (545) الرسمة بتتسجل مرة واحدة في Picture وبتتعاد: نفس الأوامر بالحرف،
  // فمفيش فرق بكسل، والشيدرات وبناء المسارات مابيتكرّروش مع كل رسم.
  static final Map<String, ui.Picture> _pics = <String, ui.Picture>{};

  ui.Picture _record(Size size) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    _draw(c, size);
    return rec.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final key = '${kind.name}|${pal.hashCode}|'
        '${size.width.toStringAsFixed(2)}x${size.height.toStringAsFixed(2)}';
    if (_pics.length > 48) _pics.clear();
    canvas.drawPicture(_pics[key] ??= _record(size));
  }

  void _draw(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    switch (kind) {
      case IllKind.coins:
        _coins(canvas);
      case IllKind.cash:
        _cash(canvas);
      case IllKind.vodafone:
        _vodafone(canvas);
      case IllKind.bank:
        _bank(canvas);
      case IllKind.clock:
        _clock(canvas);
      case IllKind.car:
        _car(canvas);
      case IllKind.food:
        _food(canvas);
      case IllKind.transfer:
        _transfer(canvas);
    }
    canvas.restore();
  }

  // ── عملات: تلات ديسكات بسمك ظاهر وفاصل أبيض متساوي.
  void _coins(Canvas canvas) {
    for (var i = 2; i >= 0; i--) {
      final cy = 6.4 + i * 4.0;
      final face =
          Rect.fromCenter(center: Offset(12, cy), width: 16.4, height: 6.0);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(3.8, cy, 20.2, cy + 3.6),
              const Radius.circular(1.8)),
          _grad(Rect.fromLTRB(3.8, cy, 20.2, cy + 3.6), dark: true));
      canvas.drawOval(face, _grad(face));
      canvas.drawOval(
          face.deflate(0.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = const Color(0xFFFFFFFF));
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(12, cy - 0.4), width: 12.4, height: 3.8),
          3.5,
          1.4,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .8
            ..strokeCap = StrokeCap.round
            ..color = const Color(0x88FFFFFF));
    }
  }

  // ── ورقة فلوس: جسم مليان بوش فاتح وطية قطرية وشريط غامق تحت.
  void _cash(Canvas canvas) {
    final body =
        RRect.fromRectAndRadius(const Rect.fromLTRB(1.6, 5.2, 22.4, 18.8),
            const Radius.circular(2.6));
    canvas.drawRRect(body, _grad(body.outerRect, dark: true));
    canvas.save();
    canvas.clipRRect(body);
    // الوش الفاتح فوق (حرف الورقة).
    canvas.drawRect(const Rect.fromLTRB(1.6, 5.2, 22.4, 9.4),
        Paint()..color = pal.light.withValues(alpha: .85));
    // الطية: خط مايل فاتح + خط غامق تحته.
    canvas.drawPath(
      Path()
        ..moveTo(1.6, 14.2)
        ..lineTo(22.4, 8.6)
        ..lineTo(22.4, 10.4)
        ..lineTo(1.6, 16.0)
        ..close(),
      Paint()..color = pal.light.withValues(alpha: .55),
    );
    canvas.drawPath(
      Path()
        ..moveTo(1.6, 14.2)
        ..lineTo(22.4, 8.6),
      Paint()
        ..strokeWidth = .8
        ..color = pal.deep.withValues(alpha: .45),
    );
    // شريط السمك تحت.
    canvas.drawRect(const Rect.fromLTRB(1.6, 16.8, 22.4, 18.8),
        Paint()..color = pal.deep.withValues(alpha: .55));
    canvas.restore();
    // دايرة بيضا في النص (حلقة).
    canvas.drawCircle(const Offset(12, 12), 3.5, _white);
    canvas.drawCircle(const Offset(12, 12), 2.1, Paint()..color = pal.main);
    canvas.drawCircle(const Offset(12, 12), 1.1, _white);
    // علامات الأركان.
    for (final x in const [4.4, 19.6]) {
      canvas.drawLine(Offset(x, 7.0), Offset(x, 8.6),
          Paint()
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xCCFFFFFF));
      canvas.drawLine(Offset(x, 15.4), Offset(x, 17.0),
          Paint()
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xCCFFFFFF));
    }
  }

  // ── فودافون: زي ما هي.
  void _vodafone(Canvas canvas) {
    canvas.drawCircle(
        const Offset(12, 12),
        9.4,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [pal.main, pal.deep],
          ).createShader(const Rect.fromLTWH(2.6, 2.6, 18.8, 18.8)));
    final white = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(const Offset(13.9, 9.4), 3.0, white);
    final p = Path()
      ..moveTo(11.9, 10.6)
      ..quadraticBezierTo(12.4, 14.0, 8.6, 15.2)
      ..quadraticBezierTo(10.0, 12.4, 10.2, 9.8)
      ..close();
    canvas.drawPath(p, white);
  }

  // ── بنك: جملون بوش فاتح، فتحات غامقة بين الأعمدة، وقاعدة بخط ظل.
  void _bank(Canvas canvas) {
    // الجملون
    final ped = Path()
      ..moveTo(1.8, 10.0)
      ..lineTo(12, 3.8)
      ..lineTo(22.2, 10.0)
      ..close();
    canvas.drawPath(ped, _grad(const Rect.fromLTRB(1.8, 3.8, 22.2, 10)));
    // وش فاتح جوه الجملون.
    final pedIn = Path()
      ..moveTo(4.6, 9.3)
      ..lineTo(12, 5.4)
      ..lineTo(19.4, 9.3)
      ..close();
    canvas.drawPath(pedIn, _light);
    canvas.drawCircle(const Offset(12, 8.2), 1.0, _white);
    // الفتحة الغامقة ورا الأعمدة.
    canvas.drawRect(const Rect.fromLTRB(3.4, 10.6, 20.6, 17.0), _deep);
    // الأعمدة
    for (var i = 0; i < 4; i++) {
      final x = 4.4 + i * 4.0;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 10.6, 2.5, 6.4), const Radius.circular(.5)),
          _light);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 10.6, 1.1, 6.4), const Radius.circular(.5)),
          _main);
    }
    // القاعدة + خط ظل تحتها.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(2.8, 17.0, 21.2, 19.4), const Radius.circular(1)),
        _grad(const Rect.fromLTRB(2.8, 17.0, 21.2, 19.4)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(3.6, 19.4, 20.4, 20.4), const Radius.circular(1)),
        Paint()..color = pal.deep.withValues(alpha: .35));
  }

  // ── ساعة: قرص مليان، حلقة فاتحة جوه، أيدٍ بيضا، ومن غير أي سهم.
  void _clock(Canvas canvas) {
    canvas.drawCircle(
        const Offset(12, 12),
        9.0,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [pal.main, pal.deep],
          ).createShader(const Rect.fromLTWH(3, 3, 18, 18)));
    canvas.drawCircle(
        const Offset(12, 12),
        7.0,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = pal.light.withValues(alpha: .85));
    final w = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(12, 12), const Offset(12, 7.4), w);
    canvas.drawLine(const Offset(12, 12), const Offset(15.8, 13.6), w);
    canvas.drawCircle(const Offset(12, 12), 1.2, _white);
  }

  // ── عربية: جسم بتونين، زجاج غامق، وعجل بحلقات.
  void _car(Canvas canvas) {
    final body = Path()
      ..moveTo(2.6, 17.4)
      ..lineTo(2.6, 12.6)
      ..quadraticBezierTo(3.6, 11.2, 6.4, 10.9)
      ..lineTo(8.2, 7.0)
      ..quadraticBezierTo(8.9, 5.8, 10.8, 5.8)
      ..lineTo(15.4, 5.8)
      ..quadraticBezierTo(17.1, 5.8, 17.8, 7.2)
      ..lineTo(19.2, 10.9)
      ..quadraticBezierTo(21.4, 11.4, 21.4, 13.4)
      ..lineTo(21.4, 17.4)
      ..close();
    canvas.drawPath(body, _grad(const Rect.fromLTRB(2.6, 5.8, 21.4, 17.4)));
    // السقف الفاتح.
    final roof = Path()
      ..moveTo(8.6, 10.6)
      ..lineTo(9.9, 7.4)
      ..quadraticBezierTo(10.3, 6.7, 11.3, 6.7)
      ..lineTo(15.0, 6.7)
      ..quadraticBezierTo(16.0, 6.7, 16.4, 7.5)
      ..lineTo(17.6, 10.6)
      ..close();
    canvas.drawPath(roof, _light);
    // الزجاج الغامق.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(9.4, 7.4, 15.9, 10.3), const Radius.circular(1.1)),
        _deep);
    canvas.drawRect(const Rect.fromLTRB(12.6, 7.4, 13.1, 10.3),
        Paint()..color = pal.light.withValues(alpha: .8));
    // خط الباب.
    canvas.drawLine(const Offset(12.9, 11.0), const Offset(12.9, 15.6),
        Paint()
          ..strokeWidth = .8
          ..color = pal.deep.withValues(alpha: .45));
    // العجل.
    for (final x in const [7.0, 17.0]) {
      canvas.drawCircle(Offset(x, 17.0), 2.4, _deep);
      canvas.drawCircle(Offset(x, 17.0), 1.2, _light);
      canvas.drawCircle(Offset(x, 17.0), .6, _deep);
    }
    // فانوس صغير.
    canvas.drawCircle(const Offset(20.2, 13.0), .9, _light);
  }

  // ── شوكة وسكينة: لمعة على يد الشوكة ووش فاتح على النصل.
  void _food(Canvas canvas) {
    // الشوكة
    for (var i = 0; i < 3; i++) {
      final x = 4.4 + i * 1.9;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 2.6, 1.3, 7.4), const Radius.circular(.65)),
          _grad(Rect.fromLTWH(x, 2.6, 1.3, 7.4), dark: true));
    }
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(4.0, 8.4, 10.4, 11.8),
            const Radius.circular(1.7)),
        _main);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(6.3, 11.0, 8.2, 21.4),
            const Radius.circular(1)),
        _grad(const Rect.fromLTRB(6.3, 11.0, 8.2, 21.4), dark: true));
    // لمعة على اليد.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(6.5, 11.4, 7.1, 20.6),
            const Radius.circular(.4)),
        Paint()..color = pal.light.withValues(alpha: .85));
    // السكينة
    final blade = Path()
      ..moveTo(14.0, 2.6)
      ..lineTo(18.6, 2.6)
      ..quadraticBezierTo(18.8, 9.8, 16.6, 12.0)
      ..lineTo(14.0, 12.0)
      ..close();
    canvas.drawPath(blade, _grad(const Rect.fromLTRB(14.0, 2.6, 18.8, 12.0)));
    // وش النصل الفاتح.
    final face = Path()
      ..moveTo(15.1, 3.4)
      ..lineTo(17.9, 3.4)
      ..quadraticBezierTo(18.0, 9.2, 16.4, 11.2)
      ..lineTo(15.1, 11.2)
      ..close();
    canvas.drawPath(face, Paint()..color = pal.light.withValues(alpha: .9));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTRB(15.2, 11.4, 17.2, 21.4),
            const Radius.circular(1)),
        _grad(const Rect.fromLTRB(15.2, 11.4, 17.2, 21.4), dark: true));
  }

  // ── سهمين منحنيين بوش فاتح على طول الجسم.
  void _transfer(Canvas canvas) {
    void arrow(Path shaft, Path head) {
      canvas.drawPath(
          shaft,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [pal.light, pal.main],
            ).createShader(const Rect.fromLTWH(0, 0, 24, 24)));
      canvas.drawPath(
          shaft,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .8
            ..strokeCap = StrokeCap.round
            ..color = const Color(0x66FFFFFF));
      canvas.drawPath(head, _grad(const Rect.fromLTRB(0, 0, 24, 24), dark: true));
    }

    // فوق: من الشمال لليمين بإنحناء لفوق.
    arrow(
      Path()
        ..moveTo(3.8, 10.2)
        ..quadraticBezierTo(12, 7.0, 19.2, 9.0),
      Path()
        ..moveTo(16.6, 5.4)
        ..lineTo(21.2, 9.2)
        ..lineTo(16.2, 12.2)
        ..close(),
    );
    // تحت: من اليمين للشمال بإنحناء لتحت.
    arrow(
      Path()
        ..moveTo(20.2, 14.6)
        ..quadraticBezierTo(12, 17.8, 4.8, 15.6),
      Path()
        ..moveTo(7.4, 12.4)
        ..lineTo(2.8, 16.2)
        ..lineTo(7.8, 19.2)
        ..close(),
    );
  }

  @override
  bool shouldRepaint(_IllPainter old) => old.kind != kind;
}
