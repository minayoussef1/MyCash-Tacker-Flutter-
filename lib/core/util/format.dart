/// نمط الأرقام المعروضة: 'western' (123) أو 'arabic' (٠١٢٣). بيتضبط مرة واحدة
/// من main.dart (زي displayLang بالظبط) من rest['digits']، وبيتحدث فوريًا مع
/// أول build بعد التغيير. الافتراضي western = سلوك النهارده.
String digitStyle = 'western';

const String _arDigs = '٠١٢٣٤٥٦٧٨٩';

/// بيحوّل الأرقام الغربية في أي نص لعربية-مشرقية لو النمط مفعّل. للعرض فقط —
/// الإدخال والتحليل (parseAmount) بيقبلوا الشكلين أصلًا ومتغيروش.
String d2a(Object s) {
  final src = '$s';
  if (digitStyle != 'arabic') return src;
  final b = StringBuffer();
  for (final ch in src.split('')) {
    final i = ch.codeUnitAt(0) - 0x30;
    b.write(i >= 0 && i <= 9 ? _arDigs[i] : ch);
  }
  return b.toString();
}

/// نسبة مئوية بدون علامة %: 10 -> "10"، 2.5 -> "2.5" (وبالأرقام العربية "٢٫٥").
/// بتحافظ على الكسر عشان الزكاة 2.5٪ ما تتحولش 2.
String fmtPctNum(num v) {
  final x = (v * 10).round() / 10;
  final s = x == x.truncate() ? x.toInt().toString() : x.toStringAsFixed(1);
  final out = d2a(s);
  return digitStyle == 'arabic' ? out.replaceAll('.', '٫') : out;
}

String fmtPct(num v) => '${fmtPctNum(v)}%';

/// نوع النسبة: 'tithe' | 'zakat' | 'custom'. القيمة المخزنة في rest['titheKind']
/// لو موجودة، وغير كده بتتستنتج من النسبة (10 عشور، 2.5 زكاة، غيرهم مخصص)
/// فالبيانات القديمة بتفضل شغالة من غير ترحيل.
String titheKindOf(Map<String, dynamic> rest, num rate) {
  final k = '${rest['titheKind'] ?? ''}';
  if (k == 'tithe' || k == 'zakat' || k == 'custom') return k;
  if (rate == 10) return 'tithe';
  if (rate == 2.5) return 'zakat';
  return 'custom';
}

/// 12345.5 -> "12,345.50" ، 1200 -> "1,200"
String fmtNum(num v) {
  final neg = v < 0;
  final x = v.abs();
  final s = x == x.truncate() ? x.toInt().toString() : x.toStringAsFixed(2);
  final parts = s.split('.');
  final i = parts[0];
  final b = StringBuffer();
  for (var k = 0; k < i.length; k++) {
    if (k > 0 && (i.length - k) % 3 == 0) b.write(',');
    b.write(i[k]);
  }
  final out = parts.length > 1 ? '$b.${parts[1]}' : b.toString();
  return d2a(neg ? '-$out' : out);
}

/// بيحوّل الأرقام العربية (٠-٩) لإنجليزي ويقبل الفاصلة العربية
num? parseAmount(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.trim().split('')) {
    final i = ar.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (ch == '٫' || ch == ',') {
      b.write('.');
    } else {
      b.write(ch);
    }
  }
  return num.tryParse(b.toString());
}

String isoDay(DateTime d) => d.toIso8601String().substring(0, 10);
