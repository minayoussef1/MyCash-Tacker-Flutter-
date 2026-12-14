/// (277) مقياس التصميم الواحد: المسافات، الحواف، وأحجام الخط.
///
/// القيم اللي تحت هي القيم اللي التطبيق بيستعملها فعلًا أكتر من غيرها — مش
/// مقياس جديد من دماغي. الهدف إن أي كود جديد يختار من هنا، والملفات القديمة
/// بتتحوّل للتوكنز واحدة واحدة من غير ما نلمس البكسلات.
///
/// اللي كان قبل الملف ده: ٢٩ حافة مختلفة، ٣٦ حجم خط، ١٧ مسافة.
library;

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
}
