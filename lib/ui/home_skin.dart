import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'grad_paint.dart';
import 'ios_list.dart' show PressDim;

/// (529bc) جلد الرئيسية: الخلفية المتدرّجة، سطح الكارت، رسم المحفظة،
/// وعناوين الأقسام — كل حاجة الشكل الجديد محتاجها ومالهاش مكان في الودجت
/// القديمة.

/// ألوان المرجع اللي مينا بعته (مقاسة من الصورة).
class Skin {
  const Skin._();

  /// الخلفية: أزرق-لافندر فاتح بيتحوّل لبنفسجي باهت تحت.
  static const top = Color(0xFFDFE7FB);
  static const upper = Color(0xFFE9EEFC);
  static const lower = Color(0xFFF3F4FD);
  static const wash = Color(0xFFD8DEF6);

  /// سطح الكارتين: مش أبيض صريح.
  static const surface = Color(0xFFF9F9FB);

  /// كارت الرصيد.
  static const blueA = Color(0xFF2E8FFC);
  static const blueB = Color(0xFF0B4FD6);
  static const blueC = Color(0xFF002A9F);

  /// كبسولة «عرض الكل».
  static const pill = Color(0xFFE0E9FB);
}

/// (556) ديكور كارت الرئيسية: نفس السطح ونفس الحرف ونفس الظل لكل كارت
/// جوه الصفحة — كارت الحركات وكارت النصيحة بياخدوه من هنا، مش أرقام
/// متكرّرة في كل ملف. القيم دي هي اللي كان كارت الحركات بيرسمها بنفسه.
BoxDecoration homeCardDeco(Pal p) => BoxDecoration(
      color: Skin.surface,
      borderRadius: BorderRadius.circular(Rd.xxl),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .05),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );

/// خلفية الرئيسية: تدرّج رأسي + هالات كبيرة ناعمة.
class HomeBackdrop extends StatelessWidget {
  final Widget child;
  const HomeBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // (543) الخلفية ثابتة تمامًا (تدرّج + ٣ هالات بـMaskFilter.blur ٤٠).
    // من غير RepaintBoundary كانت بتترسم من أول وجديد مع كل فريم سكرول،
    // لأنها في نفس طبقة المحتوى المتحرك. الحدود بتخليها طبقة متخزّنة
    // بتتحرك بس — نفس البكسلات بالحرف.
    return Stack(
      children: [
        RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // (547) تدرّج الخلفية بشيدر متخزّن بدل ما RenderDecoratedBox
              // يبني الشيدر كل مرة. نفس الشيدر ونفس المستطيل = نفس البكسلات.
              CustomPaint(
                painter: ShaderRectPainter(
                  'home-bg',
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Skin.top, Skin.upper, Skin.lower, Skin.wash],
                    stops: [0, .34, .72, 1],
                  ),
                  solid: noGradients ? Skin.upper : null,
                ),
              ),
              CustomPaint(painter: _GlowPainter()),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  // (545) الشيدرات والـPaint بتتبني مرة واحدة لكل مقاس بدل ما تتبني في
  // كل استدعاء لـpaint. نفس الشيدر بالحرف، فالبكسلات ما بتتغيّرش.
  static final Map<String, List<Paint>> _cache = <String, List<Paint>>{};

  List<Paint> _paints(Size size) {
    final key = '${size.width.toStringAsFixed(1)}x${size.height.toStringAsFixed(1)}';
    final hit = _cache[key];
    if (hit != null) return hit;
    Paint p(Offset at, double r, Color c) => Paint()
      ..shader = RadialGradient(colors: [c, c.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: at, radius: r))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
    final made = <Paint>[
      p(Offset(size.width * .92, size.height * .04), size.width * .62,
          const Color(0xCCFFFFFF)),
      p(Offset(size.width * .04, size.height * .52), size.width * .58,
          const Color(0xB3DCE4FB)),
      p(Offset(size.width * .70, size.height * .78), size.width * .55,
          const Color(0x8CD3DCFA)),
    ];
    if (_cache.length > 8) _cache.clear();
    return _cache[key] = made;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // (544) للقياس: بدون تدرجات = من غير الهالات كمان.
    if (noGradients) return;
    final ps = _paints(size);
    canvas.drawCircle(
        Offset(size.width * .92, size.height * .04), size.width * .62, ps[0]);
    canvas.drawCircle(
        Offset(size.width * .04, size.height * .52), size.width * .58, ps[1]);
    canvas.drawCircle(
        Offset(size.width * .70, size.height * .78), size.width * .55, ps[2]);
  }

  @override
  bool shouldRepaint(_GlowPainter old) => false;
}

/// سطح الكارت: #F9F9FB بحواف ٢٤ وظل خفيف جدًا.
class HomeCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsets? padding;
  final Clip clip;
  const HomeCard({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.clip = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      clipBehavior: clip,
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1C1C1E) : Skin.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: noShadows ? null : [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .28 : .05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// عنوان قسم: رمز على حرف البداية وبعده الكلام، وكبسولة اختيارية على
/// الطرف التاني. في العربي الرمز بيقع على اليمين زي المرجع.
class SectionHead extends StatelessWidget {
  final String title;
  final IconData? icon;

  /// (529be) أيقونة مصوّرة بدل الجليف الخطي — بتاخد الأولوية لو موجودة.
  final Widget? art;
  final Widget? trailing;
  const SectionHead({
    super.key,
    required this.title,
    this.icon,
    this.art,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(Sp.x4, 0, Sp.x4, Sp.x6),
      child: Row(
        children: [
          if (art != null)
            art!
          else
            Icon(icon ?? CupertinoIcons.circle_fill,
                size: 22, color: a.acc[0]),
          const SizedBox(width: Sp.x8),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: Fs.title,
                    fontWeight: FontWeight.w800,
                    color: p.text)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// كبسولة «عرض الكل ›».
/// (529bd) سهم الإفصاح بيتقلب مع اتجاه الصفحة: شمال في العربي ويمين في
/// اللاتيني. بيتقرأ من Directionality وقت الرسم، فمستحيل يفضل على اتجاه واحد.
IconData disclosureIcon(BuildContext c) =>
    Directionality.of(c) == TextDirection.rtl
        ? CupertinoIcons.chevron_left
        : CupertinoIcons.chevron_right;

class SeeAllPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const SeeAllPill({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsetsDirectional.fromSTEB(Sp.x12, 0, Sp.x10, 0),
        decoration: BoxDecoration(
          color: Skin.pill,
          borderRadius: BorderRadius.circular(Rd.pill),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: TextStyle(
                  fontSize: Fs.sub,
                  fontWeight: FontWeight.w600,
                  color: a.acc[0])),
          const SizedBox(width: 2),
          Icon(disclosureIcon(context), size: 12, color: a.acc[0]),
        ]),
      ),
    );
  }
}

/// (529bc) رسم المحفظة الجلدية الجوهري في كارت الرصيد: محفظة زرقا مفتوحة
/// وفيها كارتين طالعين من فوق، بتدرّجات ولمعة.
///
/// مرسومة بالكامل بـCustomPaint — مفيش صورة ولا أصل خارجي، فبتفضل حادة على
/// أي كثافة بكسل وبتاخد ألوان التطبيق.
class WalletArt extends StatelessWidget {
  final double width;
  final double height;
  const WalletArt({super.key, this.width = 112, this.height = 94});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _WalletPainter()),
      );
}

class _WalletPainter extends CustomPainter {
  // (545) الرسمة كلها بتتسجل مرة واحدة في Picture وبعدها بتتعاد — نفس
  // الأوامر بالحرف على نفس السطح، فالبكسلات ما بتتغيّرش، والشيدرات الثمانية
  // وبناء المسارات مابيتكرّروش كل مرة.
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
    final key =
        '${size.width.toStringAsFixed(2)}x${size.height.toStringAsFixed(2)}';
    if (_pics.length > 8) _pics.clear();
    canvas.drawPicture(_pics[key] ??= _record(size));
  }

  void _draw(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.scale(w / 130, h / 120);

    // ميل الجسم زي المرجع: المحفظة مايلة شوية لليسار.
    const tilt = -0.12;
    canvas.translate(62, 70);
    canvas.rotate(tilt);
    canvas.translate(-62, -70);

    // ظل ناعم تحت المحفظة.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(62, 112), width: 88, height: 12),
      Paint()
        ..color = const Color(0x4D00247A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // (488) الهندسة زي المرجع بالحرف: الجسم ٧٢×٥٢ (١٫٣٩:١ مش ١٫٥:١)،
    // وثلاث طبقات: ضهر فاتح بيبان منه حرف فوق، الكروت طالعة من فتحة بينه
    // وبين الوش، وبعده الوش.
    // (488) العرض ٨٤ = ٢٣٪ من عرض الكارت زي ما اتحدد، والطول ٧٢ عشان
    // النسبة ١٫١٦:١ زي المرجع (كانت ٨٤×٥٦ = ١٫٥:١).
    const bodyL = 20.0, bodyR = 104.0, bodyW = bodyR - bodyL; // 84
    const faceTop = 34.0, faceBot = 106.0;
    const faceH = faceBot - faceTop; // 72

    // (488) اتشال ظل الفتحة الكحلي: كان بيبان ودنتين غامقتين على الركنين
    // فوق الشريط الفاتح، والمرجع مفيهوش كحلي فوق خالص.

    // ── ١) الضهر الكحلي: الجسم نفسه مزوّغ ٨ لفوق بلون كحلي، فبعد ما الوش
    // يترسم فوقه بيفضل منه قوس غامق على الحرف بالظبط — والكروت طالعة منه.
    // (488) زي النسخة اللي مينا شافها بالحرف: الغامق هو حرف الجسم، والفوق
    // خط فاتح رفيع على حرف الوش نفسه، مش شريط فاتح منفصل.
    final back = RRect.fromRectAndRadius(
        const Rect.fromLTWH(bodyL, faceTop - 8, bodyW, faceH + 8),
        const Radius.circular(19));
    canvas.drawRRect(
        back,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C2159), Color(0xFF2A4E96)],
          ).createShader(const Rect.fromLTWH(bodyL, faceTop - 8, bodyW, 24)));

    // ── ٢) الكروت: رفيعين (٤ من ٥٢ = ٧٫٧٪)، قُصُر، بميل خفيف، ونصهم
    // التحتاني بيتغطى بالوش.
    void card(Offset c, Color face, Color edge) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(-0.20);
      const r = Rect.fromLTWH(-22, -3, 44, 6);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r.translate(0, 1.4), const Radius.circular(3)),
          Paint()..color = edge);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(3)),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [face, Color.lerp(face, edge, .45)!],
            ).createShader(r));
      canvas.restore();
    }

    // (488) نص طول الكارت بيبان فوق حرف الوش والباقي جوه — زي النسخة
    // اللي مينا شافها، مش شريحتين صغيرين فوق الحد.
    card(const Offset(54, 30), const Color(0xFFB7F0CB), const Color(0xFF2F9A66));
    card(const Offset(62, 33), const Color(0xFFF8DE93), const Color(0xFFC88F2C));

    // ── ٤) سماكة الجسم: كحلي غامق بيبان منه ٤ تحت الوش.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(bodyL, faceTop + 4, bodyW, faceH),
            const Radius.circular(19)),
        Paint()..color = const Color(0xFF3E5AC6));

    // ── ٥) الوش: تدرّج من الفاتح عند الحرف العلوي-الشمال للغامق تحت-يمين.
    const faceRect = Rect.fromLTWH(bodyL, faceTop, bodyW, faceH);
    final face = RRect.fromRectAndRadius(faceRect, const Radius.circular(19));
    canvas.drawRRect(
        face,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFB2C8FA),
              Color(0xFF8DAAF6),
              Color(0xFF7A96F2),
              Color(0xFF6A85E8),
            ],
            stops: [0, .12, .55, 1],
          ).createShader(faceRect));

    canvas.save();
    canvas.clipRRect(face);
    canvas.drawRect(
        faceRect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.7, -1.0),
            radius: .55,
            colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF)],
          ).createShader(faceRect));
    canvas.drawRect(
        faceRect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0.8, 1.0),
            radius: 1.1,
            colors: [Color(0x00002E9E), Color(0x24002E9E)],
          ).createShader(faceRect));
    canvas.drawRect(
        const Rect.fromLTWH(bodyL, faceTop, bodyW, 9),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x660B2A66), Color(0x000B2A66)],
          ).createShader(const Rect.fromLTWH(bodyL, faceTop, bodyW, 9)));
    canvas.restore();

    // (488) حرف الجسم نفسه: خط فاتح رفيع على الحافة العلوية بس (مش شريط).
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(bodyL, faceTop, bodyW, 8));
    canvas.drawRRect(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0x6BFFFFFF));
    canvas.restore();
    canvas.drawRRect(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9
          ..color = const Color(0x552F4BAE));

    // ── ٦) اللسان: باند مصمت أفتح من الوش، بيعدّي حرف الجسم اليمين بـ٨
    // (١١٪ من عرض الجسم)، طرفه المدوّر برّه، وزرار كحلي عند طرفه الداخلي.
    const strapRect = Rect.fromLTWH(80, 65, 33, 14);
    final strap = RRect.fromRectAndRadius(strapRect, const Radius.circular(7));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(82, 69, 31, 13), const Radius.circular(6.5)),
        Paint()
          ..color = const Color(0x4D14307E)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawRRect(strap, Paint()..color = const Color(0xFF7E9AF0));
    canvas.drawRRect(
        strap,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = const Color(0x5935509F));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(85, 72), width: 6, height: 5.4),
      Paint()..color = const Color(0xFF1B3A85),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_WalletPainter old) => false;
}





/// (529bc) المحفظة كزرار: بتفتح شاشة الخطة. ضغطة بتصغّر وبتخفّف الشفافية
/// زي أي زرار في التطبيق، من غير أي وميض لون.
class WalletArtButton extends StatelessWidget {
  final VoidCallback? onTap;
  final String label;
  final double width;
  final double height;
  const WalletArtButton({
    super.key,
    required this.onTap,
    required this.label,
    this.width = 104,
    this.height = 88,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: const ValueKey('home-wallet-art'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: PressDim(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: WalletArt(width: width, height: height),
          ),
        ),
      ),
    );
  }
}

/// فاصل شعرة أفقي بيقف عند النص.
class HairLine extends StatelessWidget {
  final double start;
  final Color color;
  const HairLine({super.key, this.start = 60, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsetsDirectional.only(start: start),
        child: Container(height: .5, color: color),
      );
}

/// تقريب الزاوية المستخدم في المرجع للكارت الأزرق.
const double kHomeCardRadius = 28;

/// أقل عرض بيسيب الكارت مقروء في العربي والإنجليزي.
double homeCardMinHeight(BuildContext c) => math.max(150, 150.0);
