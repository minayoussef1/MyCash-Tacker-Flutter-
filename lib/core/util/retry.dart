import 'dart:async';
import 'dart:io';

/// (307) مكان واحد لقرار «إيه الخطأ اللي يستاهل إعادة محاولة».
/// قبل كده كل شاشة كانت بتقرر لوحدها: بعضها بيسكت، وبعضها بيرمي، وبعضها
/// بيعيد المحاولة من غير سبب.
bool isRetryable(Object? e) {
  if (e is SocketException || e is TimeoutException) return true;
  if (e is HandshakeException || e is HttpException) return true;
  final s = '$e';
  // درايف بيرمي StateError('Drive 500') — وكمان 429 لما نعدّي معدل الطلبات
  if (RegExp(r'\b(408|429|500|502|503|504)\b').hasMatch(s)) return true;
  if (s.contains('Connection closed') ||
      s.contains('Connection reset') ||
      s.contains('timed out') ||
      s.contains('SocketException') ||
      s.contains('Failed host lookup')) {
    return true;
  }
  return false;
}

/// بيعيد المحاولة [tries] مرات على الأخطاء القابلة لإعادة المحاولة بس،
/// وبينطر شوية أطول كل مرة. أي خطأ تاني بيطلع على طول من غير انتظار.
Future<T> withRetry<T>(
  Future<T> Function() op, {
  int tries = 3,
  Duration base = const Duration(milliseconds: 400),
}) async {
  var n = 0;
  while (true) {
    try {
      return await op();
    } catch (e) {
      n++;
      if (n >= tries || !isRetryable(e)) rethrow;
      await Future<void>.delayed(base * n);
    }
  }
}
