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
