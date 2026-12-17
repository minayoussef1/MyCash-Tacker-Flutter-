import 'package:flutter/foundation.dart';

/// (402) آخر خطأ قاتل، بيتعرض على الشاشة بدل ما التطبيق يختفي في صمت.
///
/// القيمة دي بتتكتب من [runZonedGuarded] في main، ومن ErrorWidget.builder،
/// ومن أي مكان تاني بيمسك خطأ مش متوقع. الواجهة بترسمها فوق الشجرة كلها،
/// وفيها زرار نسخ عشان مينا يبعت النص بدل ما يوصف إن «التطبيق بيقفل».
final ValueNotifier<String?> fatalError = ValueNotifier<String?>(null);

/// نص قصير آمن للعرض: أول سطرين بس، من غير مسارات طويلة.
String shortFatal(Object e) {
  final s = '$e'.replaceAll('\n', ' ').trim();
  return s.length > 300 ? '${s.substring(0, 300)}…' : s;
}
