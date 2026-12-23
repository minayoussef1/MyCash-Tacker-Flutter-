import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// (518) الألوان بقت في `theme/tints.dart` — مصدر واحد للتطبيق كله.
export '../theme/tints.dart' show kCatTints, kCatTintFallback, catTintOf;

/// الفئات الافتراضية (نفس CATS في نسخة HTML). الاسم هو اللي بيتخزن في المعاملة.
// (402) أسماء الفئات المدمجة كنصوص ثابتة: أي كود بيقارن أو بيبدأ بفئة
// مدمجة بياخد الاسم من هنا، مش بيكتبه تاني في الشاشة.
/// (465) كلمات البنزين والوقود: الصف بيتقرا من الكلمة اللي هو قالها، والرمز
/// لازم يبقى مضخة مش أتوبيس — «بنزين» بتتحط تحت «مواصلات» فبتاخد رمزها.
const kFuelWords = ['بنزين', 'وقود', 'سولار', 'ديزل', 'gas'];
bool isFuelText(String s) => kFuelWords.any((w) => s.contains(w));

const String kCatFood = 'أكل';
const String kCatTransport = 'مواصلات';
const String kCatBills = 'فواتير';
const String kCatShopping = 'تسوق';
const String kCatHealth = 'صحة';
const String kCatFun = 'ترفيه';
const String kCatEdu = 'تعليم';
const String kCatOther = 'أخرى';
const String kCatSalary = 'مرتب';
const String kCatDebts = 'الديون';

const List<(String, String)> kExpenseCats = [
  ('🍴', 'أكل'), ('🚌', 'مواصلات'), ('🧾', 'فواتير'), ('🛒', 'تسوق'),
  ('❤️', 'صحة'), ('🎮', 'ترفيه'), ('🎓', 'تعليم'), ('⋯', 'أخرى'),
];
const List<(String, String)> kIncomeCats = [
  ('💼', 'مرتب'), ('💻', 'شغل إضافي'), ('🎁', 'هدية'), ('⋯', 'أخرى'),
];

const Map<String, String> _extraIcons = {
  'الديون': '🤝', 'سلفة': '🤝', 'استرداد': '↩️',
};


/// (19) فئة من عند المستخدم: اسم + أيقونة + لون + النوع.
/// التخزين في rest['cats'] كـ JSON، والبحث بيرجع للمدمجة لو القايمة فاضية.
class CatDef {
  final String name, icon, color;

  /// 'expense' أو 'income' أو '' = تظهر في النوعين.
  final String type;

  const CatDef({
    required this.name,
    this.icon = '•',
    this.color = '',
    this.type = '',
  });

  factory CatDef.fromJson(Map<String, dynamic> j) => CatDef(
        name: '${j['name'] ?? ''}'.trim(),
        icon: '${j['icon'] ?? '•'}',
        color: '${j['color'] ?? ''}',
        type: '${j['type'] ?? ''}',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'icon': icon,
        if (color.isNotEmpty) 'color': color,
        if (type.isNotEmpty) 'type': type,
      };
}

/// فئات المستخدم، مقروءة من rest['cats']. فاضية = الفئات المدمجة بس، وده
/// الافتراضي لأي ملف اتحفظ قبل (19)، فمفيش حاجة محتاجة ترحيل.
List<CatDef> userCats = const [];

dynamic _lastCats;

/// بيتنادى مع أي تغيير في البيانات (AppNotifier._set) ومع أول بناء.
void applyUserCats(dynamic v) {
  if (identical(v, _lastCats)) return;
  _lastCats = v;
  if (v is! List) {
    userCats = const [];
    return;
  }
  final out = <CatDef>[];
  for (final e in v) {
    if (e is! Map) continue;
    final c = CatDef.fromJson(Map<String, dynamic>.from(e));
    if (c.name.isNotEmpty) out.add(c);
  }
  userCats = out;
}

String catIcon(String name) {
  for (final c in userCats) {
    if (c.name == name) return c.icon;
  }
  for (final c in [...kExpenseCats, ...kIncomeCats]) {
    if (c.$2 == name) return c.$1;
  }
  return _extraIcons[name] ?? '•';
}

/// (485) إشارة العرض: التحويل بين المحافظ مش دخل ولا مصروف، فبيتعرض من غير
/// إشارة ومن غير لون. الحساب بيفضل على [signOf] لأن التحويل بيتعامل معاه
/// لوحده في [walletBalance].
int displaySignOf(String type) => type == 'transfer' ? 0 : signOf(type);

/// +1 بيزوّد الرصيد، -1 بينقصه (نفس SGN في نسخة HTML)
int signOf(String type) {
  switch (type) {
    case 'income':
    case 'repay':
    case 'borrow':
    case 'unsave':
      return 1;
    default:
      return -1;
  }
}

Color typeColor(String type) {
  switch (type) {
    case 'expense':
      return Sem.exp;
    case 'income':
      return Sem.inc;
    case 'loan':
    case 'borrow':
    case 'payback':
      return Sem.loan;
    default:
      return Sem.rep;
  }
}

/// لغة العرض الحالية — بتتظبط من main قبل بناء الشجرة، عشان الأسماء المخزّنة
/// بالعربي (زي أسماء الفئات والمحافظ) تتعرض بالإنجليزي في الوضع الإنجليزي.
String displayLang = 'ar';

const Map<String, String> _enCatLabels = {
  'أكل': 'Food',
  'مواصلات': 'Transport',
  'فواتير': 'Bills',
  'تسوق': 'Shopping',
  'صحة': 'Health',
  'ترفيه': 'Entertainment',
  'تعليم': 'Education',
  'أخرى': 'Other',
  'مرتب': 'Salary',
  'شغل إضافي': 'Side job',
  'هدية': 'Gift',
  'الديون': 'Debts',
  'سلفة': 'Loan',
  'استرداد': 'Refund',
  'عشور': 'Tithe',
  'زكاة': 'Zakat',
};

const Map<String, String> _enWalletLabels = {
  'كاش': 'Cash',
  'حساب بنكي': 'Bank account',
  'فودافون كاش': 'Vodafone Cash',
  'بطاقة': 'Card',
};

const Map<String, Map<String, String>> _catL10n = {
  'fr': {
    'أكل': 'Alimentation',
    'مواصلات': 'Transport',
    'فواتير': 'Factures',
    'تسوق': 'Achats',
    'صحة': 'Santé',
    'ترفيه': 'Loisirs',
    'تعليم': 'Éducation',
    'أخرى': 'Autre',
    'مرتب': 'Salaire',
    'شغل إضافي': 'Job à côté',
    'هدية': 'Cadeau',
    'الديون': 'Dettes',
    'سلفة': 'Prêt',
    'استرداد': 'Remboursement',
    'عشور': 'Dîme',
    'زكاة': 'Zakat',
  },  'es': {
    'أكل': 'Comida',
    'مواصلات': 'Transporte',
    'فواتير': 'Facturas',
    'تسوق': 'Compras',
    'صحة': 'Salud',
    'ترفيه': 'Ocio',
    'تعليم': 'Educación',
    'أخرى': 'Otro',
    'مرتب': 'Sueldo',
    'شغل إضافي': 'Trabajo extra',
    'هدية': 'Regalo',
    'الديون': 'Deudas',
    'سلفة': 'Préstamo',
    'استرداد': 'Reembolso',
    'عشور': 'Diezmo',
    'زكاة': 'Zakat',
  },

  'de': {
    'أكل': 'Lebensmittel',
    'مواصلات': 'Transport',
    'فواتير': 'Rechnungen',
    'تسوق': 'Einkauf',
    'صحة': 'Gesundheit',
    'ترفيه': 'Unterhaltung',
    'تعليم': 'Bildung',
    'أخرى': 'Sonstiges',
    'مرتب': 'Gehalt',
    'شغل إضافي': 'Nebenjob',
    'هدية': 'Geschenk',
    'الديون': 'Schulden',
    'سلفة': 'Darlehen',
    'استرداد': 'Erstattung',
    'عشور': 'Zehnt',
    'زكاة': 'Zakat',
  },
  'it': {
    'أكل': 'Alimentari',
    'مواصلات': 'Trasporti',
    'فواتير': 'Bollette',
    'تسوق': 'Acquisti',
    'صحة': 'Salute',
    'ترفيه': 'Svago',
    'تعليم': 'Istruzione',
    'أخرى': 'Altro',
    'مرتب': 'Stipendio',
    'شغل إضافي': 'Lavoro extra',
    'هدية': 'Regalo',
    'الديون': 'Debiti',
    'سلفة': 'Prestito',
    'استرداد': 'Rimborso',
    'عشور': 'Decima',
    'زكاة': 'Zakat',
  },
  'zh': {
    'أكل': '餐饮',
    'مواصلات': '交通',
    'فواتير': '账单',
    'تسوق': '购物',
    'صحة': '健康',
    'ترفيه': '娱乐',
    'تعليم': '教育',
    'أخرى': '其他',
    'مرتب': '工资',
    'شغل إضافي': '兼职',
    'هدية': '礼物',
    'الديون': '债务',
    'سلفة': '借款',
    'استرداد': '退款',
    'عشور': '什一奉献',
    'زكاة': '天课',
  },
  'ja': {
    'أكل': '食費',
    'مواصلات': '交通',
    'فواتير': '請求',
    'تسوق': '買い物',
    'صحة': '健康',
    'ترفيه': '娯楽',
    'تعليم': '教育',
    'أخرى': 'その他',
    'مرتب': '給料',
    'شغل إضافي': '副業',
    'هدية': 'プレゼント',
    'الديون': '借金',
    'سلفة': '貸付',
    'استرداد': '返金',
    'عشور': '十分の一税',
    'زكاة': 'ザカート',
  },
};

const Map<String, Map<String, String>> _walletL10n = {
  'fr': {
    'كاش': 'Espèces',
    'حساب بنكي': 'Compte bancaire',
    'فودافون كاش': 'Vodafone Cash',
    'بطاقة': 'Carte',
  },  'es': {
    'كاش': 'Efectivo',
    'حساب بنكي': 'Cuenta bancaria',
    'فودافون كاش': 'Vodafone Cash',
    'بطاقة': 'Tarjeta',
  },

  'de': {
    'كاش': 'Bargeld',
    'حساب بنكي': 'Bankkonto',
    'فودافون كاش': 'Vodafone Cash',
    'بطاقة': 'Karte',
  },
  'it': {
    'كاش': 'Contanti',
    'حساب بنكي': 'Conto bancario',
    'فودافون كاش': 'Vodafone Cash',
    'بطاقة': 'Carta',
  },
  'zh': {
    'كاش': '现金',
    'حساب بنكي': '银行账户',
    'فودافون كاش': 'Vodafone Cash',
    'بطاقة': '银行卡',
  },
  'ja': {
    'كاش': '現金',
    'حساب بنكي': '銀行口座',
    'فودافون كاش': 'Vodafone Cash',
    'بطاقة': 'カード',
  },
};

/// اسم الفئة للعرض. القيمة المخزّنة في الداتابيز بتفضل زي ما هي،
/// وأي اسم كتبه المستخدم بنفسه بيرجع زي ما هو.
String catLabel(String name, [String? lang]) {
  final l = lang ?? displayLang;
  if (l == 'ar') return name;
  return _catL10n[l]?[name] ?? _enCatLabels[name] ?? name;
}

/// نفس الفكرة لأسماء المحافظ.
String walletLabel(String name, [String? lang]) {
  final l = lang ?? displayLang;
  if (l == 'ar') return name;
  return _walletL10n[l]?[name] ?? _enWalletLabels[name] ?? name;
}

// (530) نوع الفاتورة: بيتخزن جوه العملية في extra['bill']، وبيظهر في
// شاشة الإضافة بس لما البند «فواتير».
const String kBillGas = 'غاز';
const String kBillElec = 'كهربا';
const String kBillWater = 'مياه';
const String kBillNet = 'نت';
const String kBillPhone = 'تليفون';

const List<String> kBillTypes = [kBillGas, kBillElec, kBillWater, kBillNet, kBillPhone];

String billKey(String b) => switch (b) {
      'غاز' => 'bill_gas',
      'كهربا' => 'bill_elec',
      'مياه' => 'bill_water',
      'نت' => 'bill_net',
      'تليفون' => 'bill_phone',
      _ => 'bill_type',
    };
