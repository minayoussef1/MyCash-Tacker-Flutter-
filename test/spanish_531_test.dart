// (531az) الإسباني: الجدول، أسماء الفئات والمحافظ، التواريخ، لغة التعرف،
// والبارسير الصوتي (مبالغ، أفعال، فئات، كلمات إغلاق، أشخاص، أمس).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/names.dart';
import 'package:mycash/core/logic/voice_logic.dart';
import 'package:mycash/core/models/cats.dart';
import 'package:mycash/core/models/models.dart';

Map<String, Set<String>> _tables() {
  final lines = File('lib/core/i18n/strings.dart').readAsLinesSync();
  final out = <String, Set<String>>{};
  String? cur;
  for (final l in lines) {
    final start = RegExp(r"^    '([a-z]{2})': \{").firstMatch(l);
    if (start != null) {
      cur = start.group(1);
      out[cur!] = <String>{};
      continue;
    }
    final key = RegExp(r"^      '([A-Za-z0-9_]+)':").firstMatch(l);
    if (key != null && cur != null) out[cur]!.add(key.group(1)!);
  }
  return out;
}

void main() {
  test('531az جدول الإسباني فيه كل مفاتيح العربي', () {
    final t = _tables();
    final missing = t['ar']!.difference(t['es']!);
    expect(missing, isEmpty, reason: 'ناقص في es: ${missing.toList()..sort()}');
    expect(t['es']!.length, t['ar']!.length, reason: 'عدد المفاتيح لازم يطابق');
  });

  test('531az مفيش قيمة إسبانية فيها حروف عربي', () {
    final src = File('lib/core/i18n/strings.dart').readAsStringSync();
    final a = src.indexOf("    'es': {");
    final b = src.indexOf("\n  };\n}", a);
    expect(a, greaterThan(0));
    expect(b, greaterThan(a));
    final ar = RegExp(r'[\u0600-\u06FF]');
    final bad = <String>[];
    for (final line in src.substring(a, b).split('\n')) {
      if (ar.hasMatch(line) && line.contains("'")) {
        final key = RegExp(r"'([A-Za-z0-9_]+)':").firstMatch(line);
        if (key != null) bad.add(key.group(1)!);
      }
    }
    expect(bad, isEmpty, reason: 'قيم لسه عربي في es: $bad');
  });

  test('531az أسماء الفئات المدمجة والمحافظ بالإسباني', () {
    final bad = <String>[];
    for (final c in [...kExpenseCats, ...kIncomeCats]) {
      final name = c.$2;
      final es = catLabel(name, 'es');
      if (es.trim().isEmpty || es == name) bad.add(name);
    }
    for (final w in ['كاش', 'حساب بنكي', 'فودافون كاش', 'بطاقة']) {
      final es = walletLabel(w, 'es');
      if (es.trim().isEmpty || es == w) bad.add(w);
    }
    expect(bad, isEmpty, reason: 'من غير ترجمة إسباني: $bad');
  });

  test('531az التاريخ الإسباني بترتيب يوم-شهر', () {
    final d = DateTime(2026, 12, 22);
    final long = longDateIn(d, 'es');
    expect(long.contains('diciembre'), isTrue, reason: long);
    expect(long.contains('martes'), isTrue, reason: long);
    expect(dayMonthIn(d, 'es').contains('diciembre'), isTrue);
  });

  test('531az لغة التعرف على الصوت للإسباني', () {
    expect(speechLocale('es'), 'es-ES');
  });

  group('531az البارسير الإسباني', () {
    const wallets = [Wallet(id: 'w1', name: 'Efectivo', open: 0)];

    test('مصروف بسيط', () {
      final r = parseVoice('comida 50 efectivo', wallets, 'es');
      expect(r, isNotNull);
      expect(r!.items.length, 1);
      expect(r.items.first.type, 'expense');
      expect(r.items.first.cat, 'أكل');
      expect(r.items.first.amt, 50);
      expect(r.w, 'w1', reason: 'اسم المحفظة بالإسباني اتقري');
    });

    test('دخل', () {
      final r = parseVoice('sueldo 15000', wallets, 'es');
      expect(r!.items.first.type, 'income');
      expect(r.items.first.cat, 'مرتب');
    });

    test('عمليتين في جملة', () {
      final r = parseVoice('taxi 30 y cafe 40', wallets, 'es');
      expect(r!.items.length, 2);
      expect(r.items[0].cat, 'مواصلات');
      expect(r.items[1].cat, 'أكل');
    });

    test('مبلغ بالحروف الإسبانية', () {
      expect(parseVoice('cafe noventa', wallets, 'es')!.items.first.amt, 90);
      expect(parseVoice('cafe treinta y cinco', wallets, 'es')!.items.first.amt, 35);
      expect(parseVoice('cafe doscientos cincuenta', wallets, 'es')!.items.first.amt, 250);
      expect(parseVoice('cafe ciento veinte', wallets, 'es')!.items.first.amt, 120);
      expect(parseVoice('cafe mil doscientos', wallets, 'es')!.items.first.amt, 1200);
    });

    test('سلفة لشخص', () {
      final r = parseVoice('preste a Ahmed 200', wallets, 'es');
      expect(r!.items.first.type, 'loan');
      expect(r.items.first.note, 'Ahmed');
      expect(r.items.first.needsPerson, isFalse);
    });

    test('استلاف من شخص', () {
      final r = parseVoice('me presto Ahmed 300', wallets, 'es');
      expect(r!.items.first.type, 'borrow');
      expect(r.items.first.note, 'Ahmed');
    });

    test('استرداد قرض', () {
      final r = parseVoice('me devolvio Ahmed 100', wallets, 'es');
      expect(r!.items.first.type, 'repay');
      expect(r.items.first.note, 'Ahmed');
    });

    test('أمس وأول أمس', () {
      expect(parseVoice('ayer taxi 30', wallets, 'es')!.dOff, -1);
      expect(parseVoice('anteayer taxi 30', wallets, 'es')!.dOff, -2);
    });

    test('كلمات الإغلاق', () {
      expect(parseVoice('gaste 50 en comida', wallets, 'es')!.items.first.type,
          'expense');
      expect(parseVoice('cobre 3000', wallets, 'es')!.items.first.type, 'income');
    });
  });
}
