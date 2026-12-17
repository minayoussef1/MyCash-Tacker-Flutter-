import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// (396) حارس النصوص: أي نص عربي مكتوب بالإيد جوه lib/ui (بره ملفات i18n)
// بيفشل التست، إلا لو الملف مسجّل في السقف اللي تحت بسطر سبب.
//
// السقف رقم مش قايمة: بيقدر ينزل بس، ما يقدرش يطلع. كل ما ملف يتحوّل،
// السقف بتاعه ينزل لحد ما يبقى صفر ويتشال من الخريطة. فمفيش نص جديد بيدخل،
// ومفيش ملف قديم بيزيد من غير ما حد يلاحظ.
const Map<String, (int, String)> ceilings = {
  'category_symbols.dart': (35, 'مفاتيح بيانات: اسم الفئة المخزّن هو المفتاح (قرار i18n) — مش نص عرض'),
  'cat_picker.dart': (9, 'أسماء فئات مدمجة = مفاتيح بيانات، بتتحوّل بـcatLabel وقت العرض'),
  'voice_sheet.dart': (9, 'مفردات التعرف على الكلام وقواعد الجمع العربي — بيانات، مش نص عرض'),
  'wallet_accounts.dart': (9, 'أسماء أنواع حسابات = مفاتيح بيانات مخزّنة'),
  'home_screen.dart': (7, 'أسماء/نصوص مش معاينات'),
  'appearance_screens.dart': (6, 'باقي أسماء معاينات'),
  'add_screen.dart': (5, 'نص افتراضي في الحقول'),
  'drive_backup_screen.dart': (5, 'باقي نداءات _s فيها متغيّر'),
};

final _ar = RegExp(r'[\u0600-\u06FF]');
final _lit = RegExp(r'''('[^'\n]*')|("[^"\n]*")''');

List<String> _offenders(String path) {
  final out = <String>[];
  final lines = File(path).readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    final s = lines[i].trimLeft();
    if (s.startsWith('//')) continue;
    for (final m in _lit.allMatches(lines[i])) {
      if (_ar.hasMatch(m.group(0)!)) {
        out.add('$path:${i + 1}  ${m.group(0)}');
        break;
      }
    }
  }
  return out;
}

void main() {
  test('396 مفيش نص عربي جديد في lib/ui بره الجدول', () {
    final files = Directory('lib/ui')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files.length, greaterThan(40), reason: 'الفحص مش لاقي الملفات');

    final over = <String>[];
    final unknown = <String>[];
    for (final f in files) {
      final name = f.path.split('/').last;
      final found = _offenders(f.path);
      final cap = ceilings[name];
      if (cap == null) {
        if (found.isNotEmpty) unknown.addAll(found.take(3));
        continue;
      }
      if (found.length > cap.$1) {
        over.add('$name: ${found.length} > ${cap.$1}\n  ${found.take(3).join('\n  ')}');
      }
    }
    expect(unknown, isEmpty,
        reason: 'ملفات فيها نص عربي ومش في الخريطة:\n${unknown.join('\n')}');
    expect(over, isEmpty,
        reason: 'نص عربي زاد فوق السقف — حوّله للجدول أو قلّل السقف:\n${over.join('\n')}');
  });

  test('396 السقوف مش بتزيد من غير سبب مكتوب', () {
    for (final e in ceilings.entries) {
      expect(e.value.$2.trim(), isNotEmpty, reason: '${e.key}: مفيش سبب');
    }
  });
}
