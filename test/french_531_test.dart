// (531) الفرنساوي: الجدول، أسماء الفئات والمحافظ، التواريخ، البارسير الصوتي،
// كلمات الإغلاق، والاتجاه LTR.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
  test('531 جدول الفرنساوي فيه كل مفاتيح العربي', () {
    final t = _tables();
    final missing = t['ar']!.difference(t['fr']!);
    expect(missing, isEmpty, reason: 'ناقص في fr: ${missing.toList()..sort()}');
    expect(t['fr']!.length, t['ar']!.length, reason: 'عدد المفاتيح لازم يطابق');
  });

  test('531 مفيش قيمة فرنساوية فيها حروف عربي', () {
    final src = File('lib/core/i18n/strings.dart').readAsStringSync();
    final frStart = src.indexOf("    'fr': {");
    final frEnd = src.indexOf("    'de': {");
    expect(frStart, greaterThan(0));
    expect(frEnd, greaterThan(frStart));
    final block = src.substring(frStart, frEnd);
    final ar = RegExp(r'[\u0600-\u06FF]');
    final bad = <String>[];
    for (final line in block.split('\n')) {
      if (line.trimLeft().startsWith('//')) continue;
      if (ar.hasMatch(line) && line.contains("'")) {
        final key = RegExp(r"'([A-Za-z0-9_]+)':").firstMatch(line);
        if (key != null) bad.add(key.group(1)!);
      }
    }
    expect(bad, isEmpty, reason: 'قيم لسه عربي في fr: $bad');
  });

  test('531 أسماء الفئات المدمجة والمحافظ بالفرنساوي', () {
    final bad = <String>[];
    for (final c in [...kExpenseCats, ...kIncomeCats]) {
      final name = c.$2;
      final fr = catLabel(name, 'fr');
      if (fr.trim().isEmpty || fr == name) bad.add(name);
    }
    for (final w in ['كاش', 'حساب بنكي', 'فودافون كاش', 'بطاقة']) {
      final fr = walletLabel(w, 'fr');
      if (fr.trim().isEmpty || fr == w) bad.add(w);
    }
    expect(bad, isEmpty, reason: 'من غير ترجمة فرنساوي: $bad');
  });

  test('531 التاريخ الفرنساوي بترتيب فرنساوي', () {
    final d = DateTime(2026, 12, 22);
    final long = longDateIn(d, 'fr');
    expect(long.contains(','), isFalse, reason: 'الفرنساوي من غير فاصلة: $long');
    expect(long.startsWith('mardi'), isTrue, reason: long);
    expect(long.contains('décembre'), isTrue, reason: long);
    final dm = dayMonthIn(d, 'fr');
    expect(dm.contains(','), isFalse, reason: dm);
  });

  group('531 البارسير الفرنساوي', () {
    const wallets = [Wallet(id: 'w1', name: 'Espèces', open: 0)];

    test('مصروف بسيط', () {
      final r = parseVoice('déjeuner 50 espèces', wallets, 'fr');
      expect(r, isNotNull);
      expect(r!.items.length, 1);
      expect(r.items.first.type, 'expense');
      expect(r.items.first.cat, 'أكل');
      expect(r.items.first.amt, 50);
      expect(r.w, 'w1', reason: 'اسم المحفظة بالفرنساوي اتقري');
    });

    test('دخل', () {
      final r = parseVoice('salaire 15000', wallets, 'fr');
      expect(r!.items.first.type, 'income');
      expect(r.items.first.cat, 'مرتب');
    });

    test('عمليتين في جملة', () {
      final r = parseVoice('taxi 30 et café 40', wallets, 'fr');
      expect(r!.items.length, 2);
      expect(r.items[0].cat, 'مواصلات');
      expect(r.items[1].cat, 'أكل');
    });

    test('مبلغ بالحروف الفرنساوية', () {
      expect(parseVoice('café quatre-vingt-dix', wallets, 'fr')!.items.first.amt, 90);
      expect(parseVoice('café soixante et onze', wallets, 'fr')!.items.first.amt, 71);
      expect(parseVoice('café quatre-vingt-un', wallets, 'fr')!.items.first.amt, 81);
      expect(parseVoice('café cent vingt', wallets, 'fr')!.items.first.amt, 120);
    });

    test('سلفة لشخص', () {
      final r = parseVoice('prêté à Ahmed 200', wallets, 'fr');
      expect(r!.items.first.type, 'loan');
      expect(r.items.first.note, 'Ahmed');
      expect(r.items.first.needsPerson, isFalse);
    });

    test('امبارح', () {
      final r = parseVoice('hier café 20', wallets, 'fr');
      expect(r!.dOff, -1);
    });
  });

  test('531 كلمات الإغلاق الفرنساوية', () {
    expect(voiceAnswer('oui'), VoiceAnswer.yes);
    expect(voiceAnswer('valide'), VoiceAnswer.yes);
    expect(voiceAnswer('annule'), VoiceAnswer.no);
    expect(voiceAnswer('laisse tomber'), VoiceAnswer.no);
  });

  testWidgets('531 الفرنساوي LTR', (t) async {
    await t.pumpWidget(const MaterialApp(
      locale: Locale('fr'),
      supportedLocales: [Locale('ar'), Locale('en'), Locale('fr')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: Text('bonjour')),
    ));
    await t.pumpAndSettle();
    final dir = Directionality.of(t.element(find.text('bonjour')));
    expect(dir, TextDirection.ltr);
  });
}
