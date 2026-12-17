# -*- coding: utf-8 -*-
"""355 (3/3): the yes/no words live in voice_logic so they can be tested."""
p = 'lib/core/logic/voice_logic.dart'
s = open(p, encoding='utf-8').read()
anchor = u"String vNorm(String s) {"
assert s.count(anchor) == 1
add = u"""/// (355) رد المستخدم على سؤال «تحب تحفظ دي؟» — آه، لا، أو حاجة تانية.
enum VoiceAnswer { yes, no, none }

/// الكلمات بعد التطبيع اللي بيعمله [vNorm] (من غير تشكيل، الألف والهمزة
/// واحدة، الياء موحّدة، التاء المربوطة هاء).
const Set<String> kVoiceYes = <String>{
  'اه', 'ايوه', 'تمام', 'ماشي', 'اكيد', 'yes', 'ok', 'yeah',
};
const Set<String> kVoiceNo = <String>{
  'لا', 'خلاص', 'لغي', 'الغي', 'اقفل', 'قفل', 'no', 'cancel',
};

/// جملة من كلمة أو اتنين بس، عشان «لا قهوة ٢٥» تفضل عملية مش رد.
VoiceAnswer voiceAnswer(String txt) {
  final s = vNorm(txt).trim();
  if (s.isEmpty) return VoiceAnswer.none;
  final w = s.split(RegExp(r'\\s+'));
  if (w.length > 2) return VoiceAnswer.none;
  if (w.any(kVoiceYes.contains)) return VoiceAnswer.yes;
  if (w.any(kVoiceNo.contains)) return VoiceAnswer.no;
  return VoiceAnswer.none;
}

"""
s = s.replace(anchor, add + anchor)
open(p, 'w', encoding='utf-8').write(s)

# --- voice_sheet: use the shared helper
p = 'lib/ui/voice_sheet.dart'
s = open(p, encoding='utf-8').read()
start = s.index(u"  // (355) آه / لا على النص المطبّع بـvNorm، زي باقي الكلمات.")
end = s.index(u"  final _tc = TextEditingController();", start)
s = s[:start] + u"""  bool _isYes(String txt) => voiceAnswer(txt) == VoiceAnswer.yes;

  bool _isNoNow(String txt) => voiceAnswer(txt) == VoiceAnswer.no;

""" + s[end:]
open(p, 'w', encoding='utf-8').write(s)
print('voiceAnswer added and wired')
