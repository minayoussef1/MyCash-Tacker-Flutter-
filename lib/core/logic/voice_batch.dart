import '../models/models.dart';
import '../util/format.dart';
import 'voice_logic.dart';

/// (449) العمليات اللي فعلاً بتتحفظ من مجموعة صوتية.
///
/// ده المكان الوحيد اللي بيحدد العدد: الكارت بيرسم [saveableItems] وبيحفظ
/// [txsFromVoice]، والاتنين بيمرّوا على نفس الشرط — فاللي بيقوله للمستخدم
/// هو اللي بيتكتب، مش تقدير.
///
/// عملية من غير مبلغ، أو سلفة من غير اسم شخص، مش بتتحفظ: الأولى مش مبلغ
/// والثانية دين بلا اسم، والاتنين كانوا هيتحفظوا ناقصين في السكوت.
bool voiceItemSaves(VoiceItem it) => it.amt > 0 && !it.needsPerson;

List<VoiceItem> saveableItems(List<VoiceItem> items) =>
    [for (final it in items) if (voiceItemSaves(it)) it];

/// تحويل العمليات لحركات جاهزة. دالة صافية: مفيش كتابة هنا، والكتابة بعدها
/// بعدد [txsFromVoice] — فالعدد اللي بيتقال هو عدد اللي اتكتب.
List<Tx> txsFromVoice(
  List<VoiceItem> items, {
  required String walletId,
  required DateTime now,
}) {
  final day = isoDay(now);
  final base = now.millisecondsSinceEpoch;
  final out = <Tx>[];
  for (final it in saveableItems(items)) {
    final ms = base + out.length;
    out.add(Tx(
      id: '$ms',
      type: it.type,
      cat: it.cat,
      amt: it.amt,
      note: it.note,
      date: day,
      t: ms,
      w: walletId.isEmpty ? null : walletId,
      extra: const {'voice': true},
    ));
  }
  return out;
}
