# -*- coding: utf-8 -*-
"""355 (2/3): the spoken flow - confirm each entry out loud, ask before saving,
never close the sheet and lose the entries."""
p = 'lib/ui/voice_sheet.dart'
s = open(p, encoding='utf-8').read()

# 1. state flag
a = u"  TtsStatus? _ttsWhy;"
assert s.count(a) == 1, s.count(a)
s = s.replace(a, u"  TtsStatus? _ttsWhy;\n  /// (355) سألنا «تحب تحفظ دي؟» ومستنيين آه أو لا.\n  bool _awaitSave = false;")

# 2. helpers, right after _saySaved (before the text controller field)
b = u"  final _tc = TextEditingController();"
assert s.count(b) == 1, s.count(b)
helpers = u"""  /// (355) بينطق السطر وبعدين يفتح المايك — بعد ما الكلام يخلص فعلًا
  /// (speakAndWait)، مش بعد مدة مقدّرة. الصوت مقفول = يفتح المايك على طول.
  Future<void> _sayThenListen(String line) async {
    if (!mounted) return;
    final d = ref.read(appProvider);
    if (d.rest['ttsOn'] != true || line.trim().isEmpty) {
      if (!_noEngine) _start();
      return;
    }
    final ar = AppScope.of(context).tr.isAr;
    final st = await Tts.check(lang: ar ? 'ar' : 'en');
    if (st != TtsStatus.ok) {
      _ttsWhy = st;
      if (mounted && !_noEngine) _start();
      return;
    }
    try {
      await _stt.stop();
    } catch (_) {}
    _spoke = await Tts.speakAndWait(line, lang: ar ? 'ar' : 'en');
    if (!mounted) return;
    if (!_noEngine) _start();
  }

  /// (355) «تمام، ضفت {x}. حاجة كمان؟»
  String _okLine(List<VoiceItem> items) {
    final cur = ref.read(appProvider).settings.cur;
    final t = AppScope.of(context).tr.t;
    return '${_replyText(items, cur, key: 'voice_ok')}. ${t('voice_more')}';
  }

  /// (355) قبل الحفظ بنسأل بصوت عالي، والمايك بيفضل سامع.
  /// مفيش حاجة متجمّعة = مفيش سؤال، الجلسة بتتقفل زي الأول.
  void _askSave() {
    if (_pending.isEmpty) {
      _cancel();
      return;
    }
    final t = AppScope.of(context).tr.t;
    _awaitSave = true;
    _thread.add(_Msg.reply(t('voice_ask_save'), const <VoiceItem>[]));
    _scrollToLatest();
    _sayThenListen(t('voice_ask_save'));
  }

  // (355) آه / لا على النص المطبّع بـvNorm، زي باقي الكلمات.
  static const Set<String> _kYes = <String>{
    'اه', 'ايوه', 'تمام', 'ماشي', 'اكيد', 'yes', 'ok', 'yeah',
  };
  static const Set<String> _kNoNow = <String>{
    'لا', 'خلاص', 'لغي', 'الغي', 'اقفل', 'قفل', 'no', 'cancel',
  };

  bool _hitWord(String txt, Set<String> words) {
    final s = vNorm(txt).trim();
    if (s.isEmpty) return false;
    final w = s.split(RegExp(r'\\s+'));
    if (w.length > 2) return false;
    return w.any(words.contains);
  }

  bool _isYes(String txt) => _hitWord(txt, _kYes);

  bool _isNoNow(String txt) => _hitWord(txt, _kNoNow);

"""
s = s.replace(b, helpers + b)

# 3. the "no/done" branch in _commitWords becomes the ask-before-save flow
c = u"""    if (_closes(txt)) {
      _closeByWord(txt);
      return;
    }"""
assert s.count(c) == 1, s.count(c)
new_c = u"""    // (355) إحنا سألنا «تحب تحفظ دي؟» — الرد هنا بيفصل.
    if (_awaitSave) {
      if (_isYes(txt)) {
        _awaitSave = false;
        _confirmReview();
        return;
      }
      if (_isNoNow(txt)) {
        // «لا» تاني: بنقول لغيت وبنسيب الشيت مفتوح بالعمليات اللي فيه.
        _awaitSave = false;
        final tt = AppScope.of(context).tr.t;
        _thread.add(_Msg.reply(tt('voice_cancelled'), const <VoiceItem>[]));
        _scrollToLatest();
        _sayThenListen(tt('voice_cancelled'));
        return;
      }
    }
    if (_closes(txt)) {
      _askSave();
      return;
    }"""
s = s.replace(c, new_c)

# 4. speak after a parsed entry, in both word paths
d = u"""    _pending.add(res);
    _revOn.addAll(List<bool>.filled(res.items.length, true));
    _lastWords = '';
    _armReview();
    _scrollToLatest();"""
assert s.count(d) == 2, s.count(d)
s = s.replace(d, d + u"\n    _sayThenListen(_okLine(res.items));")

open(p, 'w', encoding='utf-8').write(s)
print('voice_sheet patched')
