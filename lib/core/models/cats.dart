import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// الفئات الافتراضية (نفس CATS في نسخة HTML). الاسم هو اللي بيتخزن في المعاملة.
const List<(String, String)> kExpenseCats = [
  ('🍽️', 'أكل'), ('🚌', 'مواصلات'), ('🧾', 'فواتير'), ('🛒', 'تسوق'),
  ('❤️', 'صحة'), ('🎮', 'ترفيه'), ('🎓', 'تعليم'), ('⋯', 'أخرى'),
];
const List<(String, String)> kIncomeCats = [
  ('💼', 'مرتب'), ('💻', 'شغل إضافي'), ('🎁', 'هدية'), ('⋯', 'أخرى'),
];

const Map<String, String> _extraIcons = {
  'الديون': '🤝', 'سلفة': '🤝', 'استرداد': '↩️',
};

String catIcon(String name) {
  for (final c in [...kExpenseCats, ...kIncomeCats]) {
    if (c.$2 == name) return c.$1;
  }
  return _extraIcons[name] ?? '•';
}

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

/// اسم الفئة للعرض. القيمة المخزّنة في الداتابيز بتفضل زي ما هي،
/// وأي اسم كتبه المستخدم بنفسه بيرجع زي ما هو.
String catLabel(String name, [String? lang]) =>
    (lang ?? displayLang) == 'en' ? (_enCatLabels[name] ?? name) : name;

/// نفس الفكرة لأسماء المحافظ.
String walletLabel(String name, [String? lang]) =>
    (lang ?? displayLang) == 'en' ? (_enWalletLabels[name] ?? name) : name;
