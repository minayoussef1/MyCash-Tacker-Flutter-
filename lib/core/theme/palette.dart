import 'package:flutter/material.dart';

import '../models/models.dart';
import 'tokens.dart';
import '../../core/theme/sys.dart';

Color hexColor(String h) {
  var x = h.replaceFirst('#', '');
  if (x.length == 6) x = 'FF$x';
  return Color(int.parse(x, radix: 16));
}

/// ألوان التمييز (نفس ACC في نسخة HTML)
const Map<String, List<String>> kAccents = {
  // (518) ١٨ لون من عيلة أبل: تسعة ألوان نظام، كل واحد بنسختين (الأساسية
  // ونسخة أغمق للوضع الفاتح). مفيش لونين متطابقين، ومفيش Tailwind هنا.
  'blue': ['#007AFF', '#0A84FF'],
  'blueDeep': ['#0064D1', '#086CD1'],
  'green': ['#34C759', '#30D158'],
  'greenDeep': ['#2BA349', '#27AB48'],
  'red': ['#FF3B30', '#FF453A'],
  'redDeep': ['#D13027', '#D13930'],
  'orange': ['#FF9500', '#FF9F0A'],
  'orangeDeep': ['#D17A00', '#D18208'],
  'yellow': ['#FFCC00', '#FFD60A'],
  'yellowDeep': ['#D1A700', '#D1AF08'],
  'purple': ['#AF52DE', '#BF5AF2'],
  'purpleDeep': ['#9043B6', '#9D4AC6'],
  'teal': ['#30B0C7', '#64D2FF'],
  'tealDeep': ['#2790A3', '#52ACD1'],
  'indigo': ['#5856D6', '#5E5CE6'],
  'indigoDeep': ['#4847AF', '#4D4BBD'],
  'pink': ['#FF2D55', '#FF375F'],
  'pinkDeep': ['#D12546', '#D12D4E'],

  // أسماء قديمة محفوظة في إعدادات المستخدمين — بترجع لأقرب لون أبل، مش
  // بتتشال، عشان اللي اختار لون قبل كده ما يتغيّرش عليه من غير ما يدوس.
  'sky': ['#30B0C7', '#64D2FF'],
  'violet': ['#5856D6', '#5E5CE6'],
  'purple2': ['#AF52DE', '#BF5AF2'],
  'pink2': ['#FF2D55', '#FF375F'],
  'rose': ['#FF2D55', '#FF375F'],
  'red2': ['#FF3B30', '#FF453A'],
  'orange2': ['#FF9500', '#FF9F0A'],
  'amber': ['#FF9500', '#FF9F0A'],
  'lime': ['#34C759', '#30D158'],
  'green2': ['#34C759', '#30D158'],
  'emerald': ['#34C759', '#30D158'],
  'teal2': ['#30B0C7', '#64D2FF'],
  'cyan': ['#30B0C7', '#64D2FF'],
  'slate': ['#8E8E93', '#8E8E93'],
  'graphite': ['#48484A', '#48484A'],
  'brown': ['#A2845E', '#A2845E'],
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
  static const inc = Sys.incomeLight;
  static const exp = Sys.expenseLight;
  static const loan = Sys.purpleLight;
  static const rep = Color(0xFF06B6D4);

  /// (420) systemGray من آبل (#8E8E93، نفس القيمة في الفاتح والداكن) — للأكشن
  /// المحايد في سحب الصفوف. مش لون مخترع.
  static const gray = Sys.grayLight;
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
