import 'package:flutter/material.dart';

import '../models/models.dart';
import 'tokens.dart';

Color hexColor(String h) {
  var x = h.replaceFirst('#', '');
  if (x.length == 6) x = 'FF$x';
  return Color(int.parse(x, radix: 16));
}

/// ألوان التمييز (نفس ACC في نسخة HTML)
const Map<String, List<String>> kAccents = {
  // (402) systemBlue من CupertinoColors: #007AFF في الفاتح و#0A84FF في الغامق.
  // كان #4f7cff، أخف وبيلمّ للبنفسجي.
  'blue': ['#007AFF', '#0A84FF'], 'teal': ['#06b6d4', '#3b82f6'],
  'green': ['#22c55e', '#14b8a6'], 'purple': ['#8b5cf6', '#d946ef'],
  'pink': ['#ec4899', '#f43f5e'], 'red': ['#ef4444', '#f97316'],
  'orange': ['#f59e0b', '#ef4444'], 'sky': ['#0ea5e9', '#38bdf8'],
  'indigo': ['#4f46e5', '#6366f1'], 'violet': ['#7c3aed', '#8b5cf6'],
  'purple2': ['#9333ea', '#a855f7'], 'pink2': ['#ec4899', '#f472b6'],
  'rose': ['#f43f5e', '#fb7185'], 'red2': ['#dc2626', '#ef4444'],
  'orange2': ['#f97316', '#fb923c'], 'amber': ['#f59e0b', '#fbbf24'],
  'lime': ['#65a30d', '#84cc16'], 'green2': ['#16a34a', '#22c55e'],
  'emerald': ['#059669', '#10b981'], 'teal2': ['#0d9488', '#14b8a6'],
  'cyan': ['#0891b2', '#22d3ee'], 'slate': ['#475569', '#64748b'],
  'graphite': ['#1f2937', '#374151'], 'brown': ['#92400e', '#b45309'],
  'sunset': ['#f97316', '#ec4899'], 'ocean': ['#06b6d4', '#6366f1'],
  'aurora': ['#22c55e', '#3b82f6'], 'berry': ['#9333ea', '#ef4444'],
  'mint': ['#10b981', '#06b6d4'], 'flame': ['#ef4444', '#f59e0b'],
  'candy': ['#ec4899', '#8b5cf6'], 'gold': ['#f59e0b', '#84cc16'],
  'midnight': ['#1e3a8a', '#7c3aed'], 'peach': ['#fb7185', '#fdba74'],
  'lagoon': ['#14b8a6', '#8b5cf6'], 'cherry': ['#be123c', '#f43f5e'],
};

List<Color> accentPair(Settings s) {
  final c = s.accC;
  if (s.accent == 'custom' && c != null && c.length == 2) {
    return [hexColor(c[0]), hexColor(c[1])];
  }
  final p = kAccents[s.accent] ?? kAccents['blue']!;
  return [hexColor(p[0]), hexColor(p[1])];
}

/// (393) تعبئة التمييز اللي النص الأبيض فوقها يعدّي ٣:١ (حد النص الكبير
/// والأيقونات).
///
/// القاعدة بقرار مينا: اللي بيعدّي ٣ أصلًا (الأزرق والأحمر) بيترجع زي ما هو —
/// أبل نفسها بتحط أبيض على systemBlue بحوالي ٤:١، وتغميق كل زرار في التطبيق
/// عشان ٤٫٥ كان هيبقى أتقل من iOS اللي التطبيق بيقلده. الحالات الشاذة هي
/// الكهرماني والأخضر والتركواز (٢٫١٥ و٢٫٢٨ و٢٫٤٣) — دي اللي بتتغمّق.
Color accentFill(Color accent) {
  const target = 3.0;
  double vsWhite(Color c) => (1.0 + 0.05) / (c.computeLuminance() + 0.05);
  if (vsWhite(accent) >= target) return accent;
  var lo = 0.0, hi = 1.0;
  for (var i = 0; i < 14; i++) {
    final mid = (lo + hi) / 2;
    if (vsWhite(Color.lerp(accent, const Color(0xFF000000), mid)!) >= target) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
  return Color.lerp(accent, const Color(0xFF000000), hi)!;
}

/// (356) قرار المستخدم: النص الملوّن لازم يوصل ٤.٥:١ على سطحه. الدالة دي
/// بتغمّق التمييز (أو بتفتّحه في الداكن) بالحد الأدنى اللي يوصل للنسبة،
/// فالأيقونات والشيبان تفضل بلون التمييز الصريح زي ما هو.
Color accentText(Color accent, Color surface) {
  const target = 4.5;
  double ratio(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  if (ratio(accent, surface) >= target) return accent;
  final toward = surface.computeLuminance() > 0.5
      ? const Color(0xFF000000)
      : const Color(0xFFFFFFFF);
  var lo = 0.0, hi = 1.0;
  for (var i = 0; i < 14; i++) {
    final mid = (lo + hi) / 2;
    if (ratio(Color.lerp(accent, toward, mid)!, surface) >= target) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
  return Color.lerp(accent, toward, hi)!;
}

/// نفس الحاجة على سطح الكارت (أبيض في الفاتح، وكارت الثيم في الداكن).
Color accentTextOn(Pal p, Color accent) =>
    accentText(accent, p.brightness == Brightness.dark ? (p.card ?? p.inp) : const Color(0xFFFFFFFF));

/// ألوان معنوية ثابتة
class Sem {
  static const inc = Color(0xFF22C55E);
  static const exp = Color(0xFFEF4444);
  static const loan = Color(0xFF8B5CF6);
  static const rep = Color(0xFF06B6D4);

  /// (420) systemGray من آبل (#8E8E93، نفس القيمة في الفاتح والداكن) — للأكشن
  /// المحايد في سحب الصفوف. مش لون مخترع.
  static const gray = Color(0xFF8E8E93);
}

// (244) الخيار أ (اتقبل): حد الكارت وفاصل الصفوف في الفاتح.
// الحد ثابت مش p.line — في ثيم الزجاج p.line أبيض شفاف مش يصلح كحد.
const Color kCardLine = Color(0xFFE5E5EA); // حد الكارت 1px

/// (402) ظل الكارت: قيمة واحدة من [Sh]، بتتستخدم في أي حاجة بترتفع عن الصفحة.
List<BoxShadow> cardShadowOf(Pal p) => [
      BoxShadow(
        color: p.brightness == Brightness.dark ? Sh.dark : Sh.light,
        blurRadius: Sh.blur,
        offset: const Offset(0, Sh.dy),
      ),
    ];
const Color kSepLine = Color(0xFFD8D8DE); // فاصل الصفوف جوه الكارت (أغمق خطوة)

/// (244) لون الرقم المعنوي: نفس أحمر/أخضر المعنى بس أغمق في الفاتح.
/// Sem.exp على أبيض = 3.8:1 و Sem.inc = 2.3:1، والاتنين باهتين في الخط
/// الصغير (الأرقام في السجل والقوايم). دول بيعدّوا 4.5:1 في الفاتح،
/// ونسخة أفتح في الداكن عشان تبان على الأسود.
// الفاتح: #CC2A1E = 5.36:1 على الأبيض و4.59:1 على صفحة #EDEDF2،
// و#0F7A34 = 5.45:1 و4.67:1 — الاتنين بيعدّوا AA للخط الصغير.
Color expText(Pal p) =>
    p.brightness == Brightness.dark ? const Color(0xFFF87171) : const Color(0xFFCC2A1E);
Color incText(Pal p) =>
    p.brightness == Brightness.dark ? const Color(0xFF4ADE80) : const Color(0xFF0F7A34);

class Pal {
  final Brightness brightness;
  final bool glassy;
  final Color text, mut, glass, line, panel, nav, inp, page;
  final List<Color> pageGrad;
  final Color orb1, orb1t, orb2, orb2t;
  final Color shadowColor;
  final double shadowBlur, shadowDy;
  final LinearGradient? sheen;

  /// (319) «لون الكارت»: لون اختياري لسطح الكروت. null = الافتراضي (أبيض في
  /// الفاتح، #1C1C1E في الداكن). الحالات الثابتة (light/dark/glass) بتفضل زي
  /// ما هي، والنسخة بلون الكارت بتتعمل بـwithCard.
  final Color? card;

  /// (321) «الحواف»: نصف قطر حافة الكارت بالبكسل. null = الحافة القياسية
  /// (Rd.l = 14) — يعني الافتراضي هو شكل التطبيق الحالي بالحرف.
  final double? corner;

  const Pal({
    required this.brightness,
    required this.glassy,
    required this.text,
    required this.mut,
    required this.glass,
    required this.line,
    required this.panel,
    required this.nav,
    required this.inp,
    required this.page,
    this.pageGrad = const [],
    this.orb1 = const Color(0x00000000),
    this.orb1t = const Color(0x00000000),
    this.orb2 = const Color(0x00000000),
    this.orb2t = const Color(0x00000000),
    required this.shadowColor,
    required this.shadowBlur,
    required this.shadowDy,
    this.sheen,
    this.card,
    this.corner,
  });

  /// نسخة بنفس كل الألوان بلون كارت محدد (أو null للافتراضي).
  Pal withCard(Color? c) => Pal(
        brightness: brightness,
        glassy: glassy,
        text: text,
        mut: mut,
        glass: glass,
        line: line,
        panel: panel,
        nav: nav,
        inp: inp,
        page: page,
        pageGrad: pageGrad,
        orb1: orb1,
        orb1t: orb1t,
        orb2: orb2,
        orb2t: orb2t,
        shadowColor: shadowColor,
        shadowBlur: shadowBlur,
        shadowDy: shadowDy,
        sheen: sheen,
        card: c,
        corner: corner,
      );

  /// (321) نسخة بنفس كل حاجة بحواف مختلفة (أو null للحافة القياسية).
  Pal withCorner(double? r) => Pal(
        brightness: brightness,
        glassy: glassy,
        text: text,
        mut: mut,
        glass: glass,
        line: line,
        panel: panel,
        nav: nav,
        inp: inp,
        page: page,
        pageGrad: pageGrad,
        orb1: orb1,
        orb1t: orb1t,
        orb2: orb2,
        orb2t: orb2t,
        shadowColor: shadowColor,
        shadowBlur: shadowBlur,
        shadowDy: shadowDy,
        sheen: sheen,
        card: card,
        corner: r,
      );

  static const glass_ = Pal(
    brightness: Brightness.dark,
    glassy: true,
    text: Color(0xFFFFFFFF),
    mut: Color(0x99EBEBF5),
    glass: Color(0x12FFFFFF),
    line: Color(0x99545458),
    panel: Color(0xFF1C1C1E),
    nav: Color(0xFF000000),
    inp: Color(0x0FFFFFFF),
    page: Color(0xFF000000),
    // AMOLED: الصفحة سودة خالص ومفيش هالات ولا تدرّج بيفتّحها
    pageGrad: [Color(0xFF000000), Color(0xFF000000)],
    orb1: Color(0x00000000),
    orb1t: Color(0x00000000),
    orb2: Color(0x00000000),
    orb2t: Color(0x00000000),
    shadowColor: Color(0x47000000),
    shadowBlur: 32,
    shadowDy: 10,
    sheen: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [Color(0x24FFFFFF), Color(0x08FFFFFF), Color(0x12FFFFFF)],
      stops: [0, .5, 1],
    ),
  );

  static const glassLight = Pal(
    brightness: Brightness.light,
    glassy: true,
    text: Color(0xFF000000),
    // (391) الرمادي التاني بيتقرا في 11-13px، فلازم يوصل 4.5:1.
    // المقاس على #F2F2F7 (الصفحة) وعلى الأبيض (الكارت):
    //   0x99 (60%) = 3.30 و3.44 — تحت الحد، وكان مكتوب فوقه 4.6 و5.4 بالغلط.
    //   0xB9 (73%) = 4.54 و4.72 — دي القيمة اللي بتعدّي.
    // أي تغيير هنا لازم يتقاس، مش يتخمّن.
    mut: Color(0xB93C3C43),
    glass: Color(0x80FFFFFF),
    line: Color(0x4A3C3C43),
    panel: Color(0xFFFFFFFF),
    nav: Color(0x8CFFFFFF),
    inp: Color(0xA6FFFFFF),
    // (379) نفس خلفية آبل المحايدة في نسخة الزجاج كمان.
    page: Color(0xFFF2F2F7),
    pageGrad: [Color(0xFFF7F7FA), Color(0xFFF2F2F7)],
    shadowColor: Color(0x1F000000),
    shadowBlur: 28,
    shadowDy: 8,
    sheen: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [Color(0xB3FFFFFF), Color(0x1FFFFFFF), Color(0x66FFFFFF)],
      stops: [0, .5, 1],
    ),
  );

  static const dark = Pal(
    brightness: Brightness.dark,
    glassy: false,
    text: Color(0xFFFFFFFF),
    mut: Color(0x99EBEBF5),
    glass: Color(0xFF1C1C1E),
    line: Color(0x99545458),
    panel: Color(0xFF1C1C1E),
    nav: Color(0xFF000000),
    inp: Color(0xFF26262B),
    page: Color(0xFF000000),
    shadowColor: Color(0x8C000000),
    shadowBlur: 18,
    shadowDy: 6,
  );

  static const light = Pal(
    brightness: Brightness.light,
    glassy: false,
    text: Color(0xFF000000),
    // (391) الرمادي التاني بيتقرا في 11-13px، فلازم يوصل 4.5:1.
    // المقاس على #F2F2F7 (الصفحة) وعلى الأبيض (الكارت):
    //   0x99 (60%) = 3.30 و3.44 — تحت الحد، وكان مكتوب فوقه 4.6 و5.4 بالغلط.
    //   0xB9 (73%) = 4.54 و4.72 — دي القيمة اللي بتعدّي.
    // أي تغيير هنا لازم يتقاس، مش يتخمّن.
    mut: Color(0xB93C3C43),
    glass: Color(0xFFFFFFFF),
    line: Color(0x4A3C3C43),
    panel: Color(0xFFFFFFFF),
    nav: Color(0xF0FFFFFF),
    // (379) حقل البحث لازم يبان على الصفحة: رمادي أغمق خطوة من #F2F2F7.
    inp: Color(0xFFE9E9EE),
    // (379) خلفية المجموعات زي آبل: #F2F2F7 في الفاتح، والكروت #FFFFFF.
    // قبل كده كانت #EDEDF2 المصبوغة بنفسجي من Material 3 (‎#FEF7FF كان
    // بيبان في أي شاشة بتاخد سطح Material الافتراضي).
    page: Color(0xFFF2F2F7),
    shadowColor: Color(0x14000000),
    shadowBlur: 14,
    shadowDy: 4,
  );


  /// زجاج "ملوّن": الكروت والدوك أغمق/أوضح من الشفاف
  // (234) Pal.tint() اتشال: كانت بتغيّر glass وnav بس، والاتنين مش مقروئين
  // في أي مكان — يعني rest['lg'] (شفاف/ملوّن) مبقى بيغيّر أي حاجة على الشاشة.
  // الحقول glass وnav سايبينها في الكلاس عشان مفيش داعي نلمس كل الـ
  // constructors؛ لو رجع خيار لون الزجاج يومًا، tint() هي أول حاجة ترجع.

  static Pal resolve(String theme, Brightness platform) {
    switch (theme) {
      case 'auto':
        return platform == Brightness.dark ? dark : light;
      case 'glass':
        return glass_;
      case 'glasslight':
        return glassLight;
      case 'dark':
        return dark;
      default:
        return light;
    }
  }
}
