/// (277) مقياس التصميم الواحد: المسافات، الحواف، وأحجام الخط.
///
/// القيم اللي تحت هي القيم اللي التطبيق بيستعملها فعلًا أكتر من غيرها — مش
/// مقياس جديد من دماغي. الهدف إن أي كود جديد يختار من هنا، والملفات القديمة
/// بتتحوّل للتوكنز واحدة واحدة من غير ما نلمس البكسلات.
///
/// اللي كان قبل الملف ده: ٢٩ حافة مختلفة، ٣٦ حجم خط، ١٧ مسافة.
library;

import 'package:flutter/material.dart';

/// مسافات (٤ خطوة أساس، والقيم الفعلية اللي في الشاشات).
class Sp {
  static const double x2 = 2;
  static const double x3 = 3;
  static const double x4 = 4;
  static const double x6 = 6;
  static const double x8 = 8;
  static const double x10 = 10;
  static const double x12 = 12;
  static const double x14 = 14;
  static const double x16 = 16;
  static const double x18 = 18;
  static const double x20 = 20;
  static const double x24 = 24;
  static const double x28 = 28;
  static const double x30 = 30;
}

/// حواف الكروت والأزرار: سبع درجات بس.
/// (420) مقاسات أيقونة صف القايمة — رقم واحد لكل الشاشات.
/// آبل: مربّع ٢٩×٢٩ بحرف ١٧ جوه، والسهم ١٣.
class Ic {
  static const tile = 29.0;
  static const glyph = 17.0;
  static const chev = 13.0;
}

class Rd {
  /// عناصر صغيرة جوه صف
  static const double xs = 8;

  /// حقول وأزرار داخلية
  static const double s = 10;

  /// زرار داخلي / صف قائمة
  static const double m = 12;

  /// الكارت القياسي (أكتر حافة مستعملة في التطبيق)
  static const double l = 14;

  /// كارت كبير
  static const double xl = 16;

  /// شيت أو حوار
  static const double xxl = 24;

  /// كبسولة
  static const double pill = 999;
}

/// أحجام الخط: عشر درجات.
class Fs {
  /// تسميات صغيرة جدًا (تحت السطر)
  static const double cap = 11;

  /// تسميات صغيرة
  static const double small = 12;

  /// نص ثانوي
  static const double sub = 13;

  /// نص عادي صغير
  static const double bodyS = 14;

  /// نص عادي
  static const double body = 15;

  /// نص عادي أكبر شوية
  static const double bodyL = 16;

  /// عنوان صف أو زرار
  static const double title = 17;

  /// عنوان قسم
  static const double titleL = 20;

  /// رقم كبير
  static const double big = 24;

  /// عنوان الشاشة
  static const double huge = 30;

  /// (323) عنوان شريط التنقل — iOS بيستخدم ١٧ (semibold).
  /// توكن لوحده مش تعديل على titleL: titleL بيتستعمل كمان لأرقام وإيموجي
  /// في الصفوف، ولو اتغيّر دول كانوا هيتحركوا معاه.
  static const double navTitle = 17;

  /// (323) العنوان الكبير (large title) — iOS بيستخدم ٣٤.
  /// برضه لوحده: huge بيتستعمل في رقم الرصيد الكبير وفي إيموجي.
  static const double largeTitle = 34;

  /// 9 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p9 = 9;
  /// 9.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p9_5 = 9.5;
  /// 10 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p10 = 10;
  /// 10.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p10_5 = 10.5;
  /// 11.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p11_5 = 11.5;
  /// 12.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p12_5 = 12.5;
  /// 13.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p13_5 = 13.5;
  /// 14.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p14_5 = 14.5;
  /// 15.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p15_5 = 15.5;
  /// 16.5 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p16_5 = 16.5;
  /// 18 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p18 = 18;
  /// 19 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p19 = 19;
  /// 21 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p21 = 21;
  /// 22 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p22 = 22;
  /// 25 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p25 = 25;
  /// 26 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p26 = 26;
  /// 28 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p28 = 28;
  /// 32 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p32 = 32;
  /// 36 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p36 = 36;
  /// 40 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p40 = 40;
  /// 44 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p44 = 44;
  /// 62 نقطة (حجم مستخدم في الشجرة قبل التوكنز).
  static const double p62 = 62;
}

/// (402) ظل واحد للكروت: قيمة واحدة، مش ظل لكل widget.
class Sh {
  // (402) ظل واحد في التطبيق، في مدى آبل: ٤–٨٪ أسود، وضباب طويل (٢٤) عشان
  // التلاشي يطابق المرجع (حوالي ٣٤ سطر في الموك)، ودفعة صغيرة (٤).
  // اللي بيفصل كارت عن الصفحة هو السطح الأول، والظل بيكمّله.
  static const double blur = 24;
  static const double dy = 4;
  static const double spread = 0;

  /// ٦٪ أسود في الفاتح — جوه المدى. في الغامق ٢٥٪ عشان يبان على الأسود.
  static const Color light = Color(0x0F000000);
  static const Color dark = Color(0x40000000);
}

/// (523) سلّم الحركة: خمس خطوات وبس. كل مدة في التطبيق بتقع على واحدة منهم،
/// واللي مش من السلّم بيبقى مكتوب جنبه ليه (زي عدّاد الرقم وكاروسيل الأونبوردينج).
///
///   press  ١٢٠  لمسة: ضغط ورفع الإصبع، وبهتان عنصر تحت الإصبع.
///   state  ١٨٠  تغيّر حالة: مفتاح بيتقلب، لون، شفافية عنصر صغير.
///   appear ٢٢٠  ظهور/اختفاء: سطر بيدخل، عنصر بيفتح مكانه، تبديل محتوى.
///   move   ٣٠٠  حركة مكان أو مقاس: شيت بيفتح، صفحة بتتحرك.
///   big    ٥٠٠  الانتقال الكبير: شاشة بتدخل، كشف كبير، حركة بتمس الشاشة كلها.
///
/// التوزيع اتعمل بقاعدة واحدة: أقرب خطوة للقيمة القديمة، ولو القيمة في نص
/// المسافة بين خطوتين بالظبط بتاخد الأقصر (الحركة الأسرع).
class Mot {
  // (546) قرار مينا 24 ديسمبر: اللمسة تبان فورًا — ١٢٠ ← ٩٠.
  static const Duration press = Duration(milliseconds: 90);
  // (546) ١٨٠ ← ١٦٠: أقرب للفوري ولسه ناعم.
  static const Duration state = Duration(milliseconds: 160);
  // (546) ٢٢٠ ← ٢٠٠: أقل من ربع ثانية.
  static const Duration appear = Duration(milliseconds: 200);
  static const Duration move = Duration(milliseconds: 300);
  // (546) ٥٠٠ ← ٣٤٠: أطول من حد ٣٥٠ كان بيخلي الانتقال يحس بطيء.
  static const Duration big = Duration(milliseconds: 340);

  /// (523) كاروسيل الأونبوردينج: ٢٤٠٠ms فضلت لوحدها زي ما اتطلب — دي مش
  /// حركة انتقال، دي إيقاع عرض.
  static const Duration carousel = Duration(milliseconds: 2400);

  /// (402) حركة واحدة للتطبيق. بقت خطوة `move` من السلّم (كانت ٣٥٠).
  static const Duration dur = move;

  /// أقرب منحنى غير مرتد لزنبرك آبل: بيبطّأ في الآخر من غير ما يرتد.
  static const Curve curve = Curves.easeOutCubic;

  /// (402) رقم بيكتب نفسه: ٧٠٠ms — بره السلّم عن قصد: ده عدّاد رقم مش انتقال،
  /// ومداه مثبّت في تست 402 (٦٠٠–٨٠٠). شوف «محتاج قرار» في تقرير ٥٢٣.
  // (546) قرار مينا 24 ديسمبر: العدّاد ٧٠٠ ← ٤٠٠. تِست 402 اتحدّث معاه.
  static const Duration num = Duration(milliseconds: 400);

  /// (402) سطر جديد بيفتح مكانه. بقت خطوة `move` من السلّم (كانت ٣٢٠).
  static const Duration row = move;

  /// (402) أقل مدة بيقعدها سبينر السحب-لتحت عشان الإيماءة تتقري. دي مش حركة
  /// انتقال، دي مدة انتظار، فمش من السلّم.
  static const Duration refreshMin = Duration(milliseconds: 350);
}
