/// (560) تعبئة النصوص المترجمة.
///
/// القاعدة اللي اتكسرت في ٥٥٩: القالب ممكن يحتوي نفس الـplaceholder أكتر من
/// مرة — «عرض {n} عمليات إضافية (+{n})». `replaceFirst` بيملأ الأول وبس،
/// فالتاني بيوصل للشاشة زي ما هو «(+n)». أي تعبئة بقت من هنا، و`fill` بيملأ
/// **كل** تكرار.
library;

/// أي حاجة شكلها placeholder: `{n}`، `{count}`، `{amt}`.
final RegExp kPlaceholder = RegExp(r'\{[A-Za-z0-9_]+\}');

/// كل أسماء الـplaceholders اللي في نص، بالترتيب ومن غير تكرار.
List<String> placeholdersOf(String s) {
  final out = <String>[];
  for (final m in kPlaceholder.allMatches(s)) {
    final name = m.group(0)!.substring(1, m.group(0)!.length - 1);
    if (!out.contains(name)) out.add(name);
  }
  return out;
}

/// هل لسه فيه placeholder في النص بعد التعبئة؟
bool hasPlaceholder(String s) => kPlaceholder.hasMatch(s);

/// بيملأ **كل** الـplaceholders. القيم الناقصة بتفضل زي ما هي عشان الحارس
/// يشوفها، مش بتتشال في السكوت.
String fill(String template, Map<String, Object?> vars) {
  var out = template;
  vars.forEach((k, v) {
    out = out.replaceAll('{$k}', '${v ?? ''}');
  });
  return out;
}

/// صيغة العربي للجمع: 1 · 2 · 3–10 · 11+.
///
/// (560) الدالة دي مكان واحد للحساب، والاختبارات بتشغلها على 0 و1 و2 و3 و4
/// و11 و100 — الحدود اللي بتتكسر.
String pluralKey(String base, int n) => n == 1
    ? '${base}_1'
    : n == 2
        ? '${base}_2'
        : (n >= 3 && n <= 10)
            ? '${base}_few'
            : '${base}_many';

/// «عرض N كمان» في السجل: صيغة الجمع + التعبئة في مكان واحد.
String moreRowsLabelFor(String Function(String) t, int count) =>
    fill(t(pluralKey('log_more', count)), {'n': count});

/// «بتستخدم التطبيق من N شهر» في البروفايل.
String sinceLabelFor(String Function(String) t, int months) =>
    fill(t(pluralKey('pf_since', months)), {'n': months});
