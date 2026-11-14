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
  return neg ? '-$out' : out;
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
