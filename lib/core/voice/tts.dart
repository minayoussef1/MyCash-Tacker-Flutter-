import 'dart:async';

import 'package:flutter/services.dart';

/// (296) الرد بالصوت: بيتكلم مع محرك الكلام بتاع أندرويد عن طريق جسر Kotlin
/// (`mycash/tts`). مفيش أي صوت بيتحمّل جوه التطبيق: اللي بيتولد على الجهاز.
///
/// القواعد:
/// - بنسأل المحرك الأول إذا كان فيه صوت عربي. مش متاح = مفيش كلام خالص،
///   ومن غير أي exception.
/// - المبالغ بتتقال بالحروف، لأن محركات كتير بتقرا «1000» رقم رقم.
/// - أي فشل في القناة بيسكت بهدوء: الرد الصوتي رفاهية، مش حركة.
/// (297) نتيجة الفحص: كل فشل ليه سبب باسمه، عشان يبان للمستخدم مش يسكت.
enum TtsStatus { ok, missingBridge, noEngine, noLanguage, failed }

class Tts {
  static const MethodChannel _ch = MethodChannel('mycash/tts');

  static TtsStatus? _status;
  static bool _spokeLast = false;

  /// هل آخر نداء كلام طلع صوت فعلًا؟ (الشيت بيقول للمستخدم)
  static bool get spokeLast => _spokeLast;

  static TtsStatus get status => _status ?? TtsStatus.failed;

  /// فحص اللغة مرة واحدة في الجلسة. بيرجع سبب الفشل مش bool.
  static Future<TtsStatus> check({String lang = 'ar'}) async {
    if (_status != null) return _status!;
    try {
      final r = await _ch.invokeMapMethod<String, dynamic>('available', {'lang': lang});
      if (r == null) {
        _status = TtsStatus.failed;
      } else if (r['ok'] == true) {
        _status = TtsStatus.ok;
      } else {
        switch ('${r['reason'] ?? ''}') {
          case 'no_language':
          case 'missing_data':
            _status = TtsStatus.noLanguage;
          case 'init_failed':
            _status = TtsStatus.noEngine;
          default:
            _status = TtsStatus.failed;
        }
      }
    } on MissingPluginException {
      // الجسر مش موجود في الـAPK (نسخة اتبنت بالوركفلو القديم)
      _status = TtsStatus.missingBridge;
    } catch (_) {
      _status = TtsStatus.failed;
    }
    return _status!;
  }

  static Future<bool> available({String lang = 'ar'}) async =>
      await check(lang: lang) == TtsStatus.ok;

  static Future<bool> speak(String text, {String lang = 'ar'}) async {
    if (text.trim().isEmpty) return false;
    try {
      final ok = await _ch.invokeMethod<bool>('speak', {'text': text, 'lang': lang});
      _spokeLast = ok == true;
    } on MissingPluginException {
      _status = TtsStatus.missingBridge;
      _spokeLast = false;
    } catch (_) {
      _spokeLast = false;
    }
    return _spokeLast;
  }

  /// (355) بيتكلم ويرجع بعد ما الكلام يخلص فعلًا (onDone من الجسر).
  /// اللي بعده — فتح المايك — بيعتمد عليها بدل تقدير مدة الكلام.
  static Future<bool> speakAndWait(String text, {String lang = 'ar'}) async {
    if (text.trim().isEmpty) return false;
    try {
      final ok = await _ch
          .invokeMethod<bool>('speakWait', {'text': text, 'lang': lang})
          .timeout(const Duration(seconds: 25), onTimeout: () => false);
      _spokeLast = ok == true;
    } on MissingPluginException {
      _status = TtsStatus.missingBridge;
      _spokeLast = false;
    } catch (_) {
      _spokeLast = false;
    }
    return _spokeLast;
  }

  /// (552) الرد الصوتي بعد حفظ مدخل صوتي: بيتكلم بس لو المفتاح مفتوح
  /// والمحرك فيه صوت عربي. بيرجع سطر «الصوت مش متاح» لو المفتاح مفتوح
  /// والمحرك مش قادر — السكوت مش إجابة. المفتاح مقفول = سكوت تمامًا.
  static Future<String?> replyIfOn({
    required bool on,
    required String text,
    String lang = 'ar',
    required String noLine,
    required String whyLine,
    required Map<TtsStatus, String> reasons,
  }) async {
    if (!on || text.trim().isEmpty) return null;
    final st = await check(lang: lang);
    if (st != TtsStatus.ok) {
      final r = reasons[st] ?? reasons[TtsStatus.failed] ?? '';
      return '$noLine · ${whyLine.replaceFirst('{r}', r)}';
    }
    // مش بنستنى الكلام: الشاشة بتقفل والحفظ خلص، والصوت بيكمل لوحده.
    unawaited(speakAndWait(text, lang: lang));
    return null;
  }

  static Future<void> stop() async {
    try {
      await _ch.invokeMethod<void>('stop');
    } catch (_) {}
  }

  /// للاختبارات: بنصفّر الذاكرة المؤقتة.
  static void resetForTests() {
    _status = null;
    _spokeLast = false;
  }
}

// ---------------------------------------------------------------- الأرقام

const _ones = [
  '', 'واحد', 'اتنين', 'تلاتة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'تمانين',
  'تسعة', 'عشرة', 'حداشر', 'اتناشر', 'تلاتاشر', 'أربعتاشر', 'خمستاشر',
  'ستاشر', 'سبعتاشر', 'تمنتاشر', 'تسعتاشر'
];
const _tens = [
  '', '', 'عشرين', 'تلاتين', 'أربعين', 'خمسين', 'ستين', 'سبعين', 'تمانين',
  'تسعين'
];
const _hundreds = [
  '', 'مية', 'ميتين', 'تلتمية', 'أربعمية', 'خمسمية', 'ستمية', 'سبعمية',
  'تمنمية', 'تسعمية'
];

String _under100(int n) {
  if (n <= 19) return _ones[n];
  final t = n ~/ 10, u = n % 10;
  return u == 0 ? _tens[t] : '${_ones[u]} و${_tens[t]}';
}

String _under1000(int n) {
  final h = n ~/ 100, r = n % 100;
  final parts = <String>[];
  if (h > 0) parts.add(_hundreds[h]);
  if (r > 0) parts.add(_under100(r));
  return parts.join(' و');
}

String _thousands(int n) {
  if (n == 1) return 'ألف';
  if (n == 2) return 'ألفين';
  if (n <= 10) return '${_under1000(n)} آلاف';
  return '${_under1000(n)} ألف';
}

/// المبلغ بالحروف العربية. فوق المليون بيرجع الأرقام زي ما هي.
String arWords(num v) {
  final n = v.round();
  if (n == 0) return 'صفر';
  if (n < 0) return 'سالب ${arWords(-n)}';
  if (n > 999999) return '$n';
  final th = n ~/ 1000, rest = n % 1000;
  final parts = <String>[];
  if (th > 0) parts.add(_thousands(th));
  if (rest > 0) parts.add(_under1000(rest));
  return parts.join(' و');
}

// ---------------------------------------------------------------- الجمل

/// حركة واحدة كافية للجملة: النوع، التصنيف، المبلغ، والاسم لو موجود.
class TtsItem {
  final String type, cat, name;
  final num amt;
  const TtsItem(this.type, this.cat, this.amt, {this.name = ''});
}

/// الجملة اللي بتتقال بعد الحفظ. قصيرة وثابتة، والمتغيّر بس المبلغ والاسم.
String ttsReply(List<TtsItem> items, {required bool ar, String cur = ''}) {
  if (items.isEmpty) return '';
  if (items.length > 1) {
    return ar
        ? 'تمام، سجلت ${arWords(items.length)} حركات'
        : 'Done, ${items.length} entries saved';
  }
  final it = items.first;
  final name = it.name.trim();
  final words = ar ? arWords(it.amt) : '${it.amt.round()}';
  final money = cur.isEmpty ? words : '$words $cur';
  if (ar) {
    switch (it.type) {
      case 'loan':
      case 'borrow':
      case 'payback':
      case 'repay':
        return name.isEmpty
            ? 'تمام، سجلت $money سلفة'
            : 'تمام، سجلت $money سلفة لـ$name';
      case 'income':
        return 'تمام، سجلت $money دخل';
      default:
        if (it.cat.contains('فاتورة')) {
          return name.isEmpty
              ? 'تمام، سجلت فاتورة بـ$money'
              : 'تمام، سجلت فاتورة $name بـ$money';
        }
        return 'تمام، سجلت $money ${it.cat}';
    }
  }
  switch (it.type) {
    case 'loan':
    case 'borrow':
    case 'payback':
    case 'repay':
      return name.isEmpty
          ? 'Done, $money loan saved'
          : 'Done, $money loan for $name saved';
    case 'income':
      return 'Done, $money income saved';
    default:
      return 'Done, $money ${it.cat} saved';
  }
}
