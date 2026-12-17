# -*- coding: utf-8 -*-
p = 'lib/ui/voice_sheet.dart'
s = open(p, encoding='utf-8').read()
old = u"""      if (_closes(txt)) {
        _closeByWord(txt);
        return;
      }"""
assert s.count(old) == 1, s.count(old)
new = u"""      // (355) نفس فلو الشيت: بنسأل قبل الحفظ، والمايك بيفضل سامع.
      if (_awaitSave) {
        if (_isYes(txt)) {
          _awaitSave = false;
          _confirmReview();
          return;
        }
        if (_isNoNow(txt)) {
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
s = s.replace(old, new)
open(p, 'w', encoding='utf-8').write(s)
print('dialog path patched')
