/// بيانات الحسابات حسب البلد: المحافظ والبنوك وأنواع البطاقات وألوانها.
/// مصر هي الأولى، وأي بلد جديد بيتضاف هنا بس — الشاشات بتقرأ من الجدول ده،
/// فمش محتاجة أي تعديل لما نضيف بلد أو بنك.
class AccItem {
  final String id, nameAr, nameEn, c1, c2;
  const AccItem(this.id, this.nameAr, this.nameEn, this.c1, this.c2);

  String name(bool ar) => ar ? nameAr : nameEn;
}

class AccCountry {
  final String code, nameAr, nameEn, cur, flag;
  final List<AccItem> wallets, banks, brands;
  const AccCountry(this.code, this.nameAr, this.nameEn, this.cur, this.flag,
      this.wallets, this.banks, this.brands);

  String name(bool ar) => ar ? nameAr : nameEn;
}

const List<AccCountry> kAccCountries = [
  // ---------- مصر ----------
  AccCountry(
    'eg', 'مصر', 'Egypt', 'EGP', '🇪🇬',
    [
      AccItem('voda', 'فودافون كاش', 'Vodafone Cash', '#e60000', '#8f0000'),
      AccItem('orng', 'أورنج كاش', 'Orange Cash', '#ff7a00', '#ffa04d'),
      AccItem('etis', 'اتصالات كاش', 'Etisalat Cash', '#e0001b', '#7a0010'),
      AccItem('we', 'وي كاش', 'WE Pay', '#4b2a86', '#7e4fc4'),
      AccItem('insta', 'انستاباي', 'InstaPay', '#5b21b6', '#8b5cf6'),
    ],
    [
      AccItem('nbe', 'البنك الأهلي المصري', 'National Bank of Egypt', '#0a6b3a', '#13a35a'),
      AccItem('misr', 'بنك مصر', 'Banque Misr', '#7a1230', '#c0392b'),
      AccItem('cib', 'البنك التجاري الدولي CIB', 'CIB', '#0b3b8f', '#2563eb'),
      AccItem('qnb', 'QNB الأهلي', 'QNB Egypt', '#6d1f4f', '#a3336f'),
      AccItem('cairo', 'بنك القاهرة', 'Banque du Caire', '#0f4c81', '#1d7bd8'),
      AccItem('alex', 'بنك الإسكندرية', 'Bank of Alexandria', '#b45309', '#f59e0b'),
      AccItem('aaib', 'البنك العربي الأفريقي', 'AAIB', '#1e3a5f', '#3b6ea5'),
      AccItem('hsbc', 'HSBC مصر', 'HSBC Egypt', '#b91c1c', '#ef4444'),
      AccItem('fab', 'بنك أبوظبي الأول FAB', 'FAB Misr', '#1f2937', '#4b5563'),
      AccItem('enbd', 'الإمارات دبي الوطني', 'Emirates NBD', '#0e7490', '#06b6d4'),
      AccItem('hdb', 'بنك التعمير والإسكان', 'HDB', '#065f46', '#10b981'),
      AccItem('faisal', 'بنك فيصل الإسلامي', 'Faisal Islamic Bank', '#166534', '#22c55e'),
      AccItem('adib', 'مصرف أبوظبي الإسلامي', 'ADIB Egypt', '#92400e', '#d97706'),
      AccItem('nbk', 'بنك الكويت الوطني', 'NBK Egypt', '#1e40af', '#3b82f6'),
      AccItem('other', 'بنك آخر', 'Other bank', '#475569', '#64748b'),
    ],
    [
      AccItem('visa', 'فيزا', 'Visa', '#1b4fd0', '#2f86f0'),
      AccItem('mc', 'ماستركارد', 'Mastercard', '#1f2937', '#5b6472'),
      AccItem('meeza', 'ميزة', 'Meeza', '#0f766e', '#14b8a6'),
    ],
  ),
  // ---------- السعودية ----------
  AccCountry(
    'sa', 'السعودية', 'Saudi Arabia', 'SAR', '🇸🇦',
    [
      AccItem('stcpay', 'إس تي سي باي', 'STC Pay', '#4f008c', '#7c3aed'),
      AccItem('urpay', 'يور باي', 'urpay', '#00a651', '#34d399'),
      AccItem('mobilypay', 'موبايلي باي', 'Mobily Pay', '#00a0df', '#38bdf8'),
      AccItem('halala', 'حلالة', 'Halalah', '#0f766e', '#14b8a6'),
    ],
    [
      AccItem('rajhi', 'مصرف الراجحي', 'Al Rajhi Bank', '#1b3a6b', '#2f5f9e'),
      AccItem('snb', 'البنك الأهلي السعودي', 'Saudi National Bank', '#0f5132', '#15803d'),
      AccItem('riyad', 'بنك الرياض', 'Riyad Bank', '#005b8f', '#0ea5e9'),
      AccItem('sab', 'البنك السعودي الأول', 'SAB', '#7c2d12', '#c2410c'),
      AccItem('alinma', 'بنك الإنماء', 'Alinma Bank', '#0e7490', '#22d3ee'),
      AccItem('other', 'بنك آخر', 'Other bank', '#475569', '#64748b'),
    ],
    [
      AccItem('mada', 'مدى', 'Mada', '#00a651', '#0b7a3b'),
      AccItem('visa', 'فيزا', 'Visa', '#1b4fd0', '#2f86f0'),
      AccItem('mc', 'ماستركارد', 'Mastercard', '#1f2937', '#5b6472'),
    ],
  ),
  // ---------- الإمارات ----------
  AccCountry(
    'ae', 'الإمارات', 'UAE', 'AED', '🇦🇪',
    [
      AccItem('emoney', 'إي آند مني', 'e& money', '#e60000', '#8f0000'),
      AccItem('careempay', 'كريم باي', 'Careem Pay', '#4caf50', '#16a34a'),
      AccItem('adpay', 'أدنوك باي', 'ADNOC Pay', '#0e7490', '#06b6d4'),
    ],
    [
      AccItem('enbd', 'الإمارات دبي الوطني', 'Emirates NBD', '#0e7490', '#06b6d4'),
      AccItem('fab', 'بنك أبوظبي الأول', 'First Abu Dhabi Bank', '#1f2937', '#4b5563'),
      AccItem('adcb', 'بنك أبوظبي التجاري', 'ADCB', '#b91c1c', '#ef4444'),
      AccItem('mashreq', 'بنك المشرق', 'Mashreq', '#b45309', '#f59e0b'),
      AccItem('dib', 'بنك دبي الإسلامي', 'Dubai Islamic Bank', '#166534', '#22c55e'),
      AccItem('other', 'بنك آخر', 'Other bank', '#475569', '#64748b'),
    ],
    [
      AccItem('visa', 'فيزا', 'Visa', '#1b4fd0', '#2f86f0'),
      AccItem('mc', 'ماستركارد', 'Mastercard', '#1f2937', '#5b6472'),
    ],
  ),
  // ---------- أمريكا ----------
  AccCountry(
    'us', 'أمريكا', 'United States', 'USD', '🇺🇸',
    [
      AccItem('cashapp', 'كاش آب', 'Cash App', '#00d54b', '#059669'),
      AccItem('venmo', 'فينمو', 'Venmo', '#3d95ce', '#0ea5e9'),
      AccItem('paypal', 'باي بال', 'PayPal', '#003087', '#2563eb'),
      AccItem('zelle', 'زيل', 'Zelle', '#6d1ed4', '#8b5cf6'),
      AccItem('wise', 'وايز', 'Wise', '#163300', '#9fe870'),
    ],
    [
      AccItem('chase', 'تشيس', 'Chase', '#117aca', '#1d4ed8'),
      AccItem('bofa', 'بنك أوف أمريكا', 'Bank of America', '#e31837', '#b91c1c'),
      AccItem('wells', 'ويلز فارجو', 'Wells Fargo', '#d71e28', '#991b1b'),
      AccItem('citi', 'سيتي بنك', 'Citi', '#056dae', '#0284c7'),
      AccItem('other', 'بنك آخر', 'Other bank', '#475569', '#64748b'),
    ],
    [
      AccItem('visa', 'فيزا', 'Visa', '#1b4fd0', '#2f86f0'),
      AccItem('mc', 'ماستركارد', 'Mastercard', '#1f2937', '#5b6472'),
      AccItem('amex', 'أمريكان إكسبريس', 'American Express', '#2e77bc', '#6ba4e0'),
      AccItem('discover', 'ديسكفر', 'Discover', '#f68121', '#ea580c'),
    ],
  ),
];

/// البلد من الكود، ولو مش موجود نرجع مصر
AccCountry accCountry(String? code) {
  for (final c in kAccCountries) {
    if (c.code == code) return c;
  }
  return kAccCountries.first;
}

/// البلد من العملة (مثلاً SAR ← السعودية)، ولو مش معروف نرجع مصر
AccCountry accCountryForCur(String cur) {
  for (final c in kAccCountries) {
    if (c.cur == cur) return c;
  }
  return kAccCountries.first;
}

AccItem? accItemOf(List<AccItem> list, String id) {
  for (final x in list) {
    if (x.id == id) return x;
  }
  return null;
}

/// جدول العملات لشيت الاختيار (181): الكود + الرمز المختصر + الاسم الكامل
/// بالعربي والإنجليزي + العلم. الرمز هو اللي بيتخزن في settings.cur (زي ما
/// المستخدم كان بيكتبه يدوي)، فالعرض في كل التطبيق مابيتغيرش.
class CurInfo {
  final String code, sym, nameAr, nameEn, flag;
  const CurInfo(this.code, this.sym, this.nameAr, this.nameEn, this.flag);
}

const List<CurInfo> kCurrencies = [
  CurInfo('EGP', 'ج.م', 'جنيه مصري', 'Egyptian Pound', '🇪🇬'),
  CurInfo('SAR', 'ر.س', 'ريال سعودي', 'Saudi Riyal', '🇸🇦'),
  CurInfo('AED', 'د.إ', 'درهم إماراتي', 'UAE Dirham', '🇦🇪'),
  CurInfo('USD', r'$', 'دولار أمريكي', 'US Dollar', '🇺🇸'),
  CurInfo('EUR', '€', 'يورو', 'Euro', '🇪🇺'),
  CurInfo('GBP', '£', 'جنيه إسترليني', 'British Pound', '🇬🇧'),
  CurInfo('KWD', 'د.ك', 'دينار كويتي', 'Kuwaiti Dinar', '🇰🇼'),
];
