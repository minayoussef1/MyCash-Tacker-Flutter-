import 'voice_logic.dart';

/// (449) أوامر الكلام في كارت العمليات.
///
/// ليه enum تاني غير [VoiceAnswer]: الرد القديم بيحط «لا» و«خلاص» و«اقفل»
/// في سلة واحدة اسمها no. في الكارت دول تلات حاجات مختلفة تمامًا:
/// «خلاص» بتخلص الكلام وبتوري المجموعة، «اقفل» بتقفل الكارت وبتسيب المسودة،
/// و«لا» رفض مش أمر. أي خلط بينهم بيمسح شغل المستخدم أو بيكتبله.
enum VoiceCmd {
  /// كلام عادي: عملية أو جزء منها.
  none,

  /// «خلاص»: خلص الكلام واعرض المجموعة. مش حفظ.
  endDictation,

  /// «احفظ»: المستخدم طلب الحفظ صريح.
  save,

  /// «اقفل»: اقفل الكارت. المسودة بتفضل.
  close,

  /// «إلغاء الحفظ»: طلب إلغاء — لسه محتاج تأكيد.
  discardAsk,

  /// «متأكد» / «أيوه» بعد سؤال الإلغاء.
  confirmYes,

  /// «لأ» / «رجوع» بعد سؤال الإلغاء.
  confirmNo,
}

/// أمر الكلام. الترتيب مهم: «إلغاء الحفظ» قبل «إلغاء» وقبل «احفظ»،
/// و«خلاص» مش «لا».
VoiceCmd voiceCmdOf(String raw) {
  final s = vNorm(raw).trim().replaceAll(RegExp(r'\s+'), ' ');
  if (s.isEmpty) return VoiceCmd.none;
  // الجملة الكاملة بس. «الغاء» لوحدها مش أمر.
  if (s == 'الغاء الحفظ' || s == 'الغاء الحفظ نهائي') return VoiceCmd.discardAsk;
  final w = s.split(' ');
  if (w.length > 2) return VoiceCmd.none;
  for (final x in w) {
    if (x == 'احفظ' || x == 'احفظهم' || x == 'احفظهم كلهم' || x == 'سيف') {
      return VoiceCmd.save;
    }
    if (x == 'خلاص' || x == 'خلصت' || x == 'كده كفايه') {
      return VoiceCmd.endDictation;
    }
    if (x == 'اقفل' || x == 'قفل' || x == 'اقفلها') return VoiceCmd.close;
    if (x == 'متاكد' || x == 'ايوه' || x == 'اه' || x == 'تمام') {
      return VoiceCmd.confirmYes;
    }
    if (x == 'لا' || x == 'لأ' || x == 'رجوع' || x == 'بلاش') {
      return VoiceCmd.confirmNo;
    }
  }
  return VoiceCmd.none;
}

/// (449) مسودة العمليات: بتعيش طول الجلسة.
///
/// بتفضل موجودة لما الكارت يتقفل ويتفتح تاني، ومابتضيعش من غير تأكيد صريح:
/// مفيش دالة بتمسح المجموعة كلها غير [discardNow]، واللي مش بتتنادى غير بعد
/// [askDiscard] + [confirmDiscard]. القفل مش إلغاء.
class VoiceDraft {
  final List<VoiceItem> _items = <VoiceItem>[];
  bool _armed = false;

  List<VoiceItem> get items => List<VoiceItem>.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.length;

  /// طلب الإلغاء اتداس (بعد الجملة الكاملة) وبيستنى تأكيد؟
  bool get discardArmed => _armed;

  void add(VoiceItem it) => _items.add(it);

  void addAll(Iterable<VoiceItem> its) => _items.addAll(its);

  /// ✕ على صف: صف واحد بس.
  void removeAt(int i) {
    if (i >= 0 && i < _items.length) _items.removeAt(i);
  }

  void replaceAt(int i, VoiceItem it) {
    if (i >= 0 && i < _items.length) _items[i] = it;
  }

  /// القفل: مفيش أي تغيير في المسودة.
  void close() {}

  /// جملة الإلغاء الكاملة بتسلّح السؤال بس، ومابتمسحش حاجة.
  void askDiscard() => _armed = true;

  /// «لأ» / «رجوع»: السؤال بيتقفل والمسودة زي ما هي.
  void cancelDiscard() => _armed = false;

  /// «أيوه» بعد السؤال. دي الطريقة الوحيدة اللي بتمسح كل حاجة.
  void confirmDiscard() {
    if (!_armed) return;
    _items.clear();
    _armed = false;
  }

  /// بعد الحفظ بس: المسودة بتتفضى لأن العمليات بقت في السجل.
  void clearAfterSave() {
    _items.clear();
    _armed = false;
  }
}

/// مسودة الجلسة. في الذاكرة بس — مش بتتحفظ على الجهاز، ومابتعديش restart.
final VoiceDraft voiceDraft = VoiceDraft();
