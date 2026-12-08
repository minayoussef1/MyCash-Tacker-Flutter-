/// (242) أشكال جسم الرئيسية.
/// (243) بقى في تلاتة: ٢١ «هادي ومجمّع»، ٢٣ «لوحة»، ٢٦ «شريط المحفظة» (الافتراضي).
/// جسم الشاشة بيركّبهم من نفس البلوكات (الهيرو، الستاكس، الصفوف، العمليات)
/// من غير إعادة كتابة أي بلوك، والاختيار محفوظ في rest['homeStyle'].
enum HomeStyle {
  /// ٢١: كارت رصيد مجمّع صفوف بخطوط رفيعة، بعديه الستاكس والقوايم.
  quietGrouped('quiet'),

  /// ٢٣: شبكة أرقام ٢×٢ فوق (رصيد، متاح، ديون، صرفت)، وتحتها الستاكس والقوايم.
  dashboard('dash'),

  /// ٢٦: كارت رصيد بشريط محفظة، الستاكس، صفوف مجمّعة، وآخر العمليات.
  walletStrip('strip');

  final String key;
  const HomeStyle(this.key);

  /// ترتيب العرض في شاشة المظهر (من اليمين): ٢١، ٢٣، ٢٦
  static const List<HomeStyle> all = [quietGrouped, dashboard, walletStrip];

  /// بيقرا الشكل من الإعدادات؛ أي قيمة مش معروفة بترجع للافتراضي.
  static HomeStyle of(Object? v) {
    for (final s in HomeStyle.values) {
      if (s.key == v) return s;
    }
    return HomeStyle.walletStrip;
  }
}
