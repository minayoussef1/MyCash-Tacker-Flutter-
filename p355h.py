# -*- coding: utf-8 -*-
"""355 fix: stop the listener through _stop so _listening clears and the mic can
reopen after the sentence is spoken."""
p = 'lib/ui/voice_sheet.dart'
s = open(p, encoding='utf-8').read()
old = u"""    try {
      await _stt.stop();
    } catch (_) {}
    _spoke = await Tts.speakAndWait(line, lang: ar ? 'ar' : 'en');"""
assert s.count(old) == 1, s.count(old)
new = u"""    // (355) المايك بيقف بالطريقة اللي بتصفّر _listening، وإلا _start()
    // هيرجع على طول والمايك ما يفتحش تاني بعد الكلام.
    await _stop(ask: false);
    if (!mounted) return;
    _spoke = await Tts.speakAndWait(line, lang: ar ? 'ar' : 'en');"""
s = s.replace(old, new)
open(p, 'w', encoding='utf-8').write(s)
print('sayThenListen fixed')
