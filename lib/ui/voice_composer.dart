/// (437) الترتيب اللي اتختار: التسجيل في الكومبوزر، والفورم بيفضل ظاهر وراه.
///
/// الشكل: كبسولة زي كبسولة الرئيسية وهي ساكنة، ولما التسجيل يشتغل بتبقى
/// ✕ / موجة / ✓، والنص اللي بيتسمع بيتكتب في سطر فوقها.
///
/// ✓ بيوقف التسجيل وبيسلّم النص لمحلل الصوت في شاشة الإضافة — مش بيحفظ.
/// ✕ بيرمي التسجيل والفورم ما بيتغيّرش.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/i18n/names.dart';
import '../core/logic/voice_logic.dart' show VoiceItem;
import '../core/models/cats.dart' show catLabel;
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import '../core/theme/sys.dart';
import 'ask_card.dart';
import '../core/logic/ask_logic.dart';
import '../core/util/gallery.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// (438) ألوان الشريط: ✕ أحمر المصروف، و✓ بلون التمييز من الثيم نفسه —
/// الأزرق في التطبيق مصدره واحد (accentPair)، مفيش أزرق مكتوب بالإيد هنا.
const Color kVoiceRecCancel = Sys.expenseLight;

/// عدد أعمدة الموجة اللي بتتحفظ. نفس رقم الشيت.
const int kVoiceSlots = 120;

/// (443) واجهة ضيقة على محرك التعرّف. الجلسة بتتكلم معاها بدل ما تتكلم مع
/// الباكدج مباشرة، عشان الاختبار يقدر يشغّل تسجيل كامل من غير مايك حقيقي.
abstract class VoiceEngine {
  Future<bool> init({
    required void Function(String code) onError,
    required void Function(String status) onStatus,
  });

  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    required void Function(double level) onLevel,
    required String localeId,
  });

  Future<void> stop();
  Future<void> cancel();
}

/// المحرك الحقيقي: speech_to_text زي ما كان بالحرف، بس ملفوف.
class SttVoiceEngine implements VoiceEngine {
  final SpeechToText _stt = SpeechToText();

  @override
  Future<bool> init({
    required void Function(String code) onError,
    required void Function(String status) onStatus,
  }) =>
      _stt.initialize(
        debugLogging: false,
        options: [SpeechConfigOption('android', 'noBluetooth', true)],
        onError: (e) => onError(e.errorMsg),
        onStatus: onStatus,
      );

  @override
  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    required void Function(double level) onLevel,
    required String localeId,
  }) =>
      _stt.listen(
        onResult: (SpeechRecognitionResult r) =>
            onResult(r.recognizedWords.trim(), r.finalResult),
        onSoundLevelChange: onLevel,
        localeId: localeId,
        listenFor: const Duration(minutes: 5),
        pauseFor: const Duration(seconds: 10),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );

  @override
  Future<void> stop() => _stt.stop();

  @override
  Future<void> cancel() => _stt.cancel();
}

class VoiceComposer extends StatefulWidget {
  /// ✓: النص اللي اتسمع كامل. الشاشة اللي فوق هي اللي بتحلله وتملّي.
  final void Function(String text) onDone;

  /// ✕: اتلغى. مفيش حاجة وصلت للفورم.
  final VoidCallback? onCancel;

  /// يبدأ التسجيل لوحده أول ما يظهر (فتح الفورم من مايك الرئيسية).
  final bool autoStart;

  /// النص اللي الفورم قبله، بيفضل معروض تحت أمر الشاشة (لحد ما الفورم
  /// يتغيّر أو يتسجل).
  final String? heard;

  /// سطر تحت النص لما التحليل ملقاش عملية.
  final String? note;

  /// (443) محرك بديل للاختبار. التطبيق بيسيبها فاضية.
  final VoiceEngine? engine;

  /// (446) العمليات اللي المحلل طلّعها من النص. الكومبوزر بيعرضها مربعات
  /// تحت النص قبل ✓، زي ما كان الشيت القديم بيعمل سطر لكل عملية.
  final List<VoiceItem> Function(String text)? items;

  /// (456) كارت الرئيسية: كل عملية بتظهر مرقّمة، حتى لو واحدة.
  final bool numbered;

  /// (458) الكارت بيرسم صفوفه بنفسه، فالكومبوزر بيبلّغه بالنص بدل ما يرسم
  /// مربعات، وشريط التحكم بيبقى صف عادي مش كبسولة حقل.
  final void Function(String text)? onText;
  final bool bare;

  /// (461) شريط سفلي فيه المايك والموجة بس (من غير ✕/✓) — الكارت بيحط
  /// أزراره فوق، فالثم اللي بيلمسه تحت يبقى المايك.
  final bool micBar;

  /// (462) زرار الحفظ في نفس صف المايك — اللي صباعه عليه تحت.
  final Widget? micTrailing;

  const VoiceComposer({
    super.key,
    required this.onDone,
    this.onCancel,
    this.autoStart = false,
    this.heard,
    this.note,
    this.engine,
    this.items,
    this.numbered = false,
    this.onText,
    this.bare = false,
    this.micBar = false,
    this.micTrailing,
  });

  /// (437) ستيلز بس: حالة مسجّلة جاهزة من غير ما المايك يفتح.
  /// التطبيق عمره ما بيحط فيها حاجة.
  @visibleForTesting
  static ({List<double> wave, String clock, String text})? debugRec;

  @override
  State<VoiceComposer> createState() => VoiceComposerState();
}

class VoiceComposerState extends State<VoiceComposer> {
  /// (443) المحرك ورا واجهة ضيقة. الافتراضي هو speech_to_text.
  late final VoiceEngine _engine = widget.engine ?? SttVoiceEngine();

  final ValueNotifier<List<double>> _wave =
      ValueNotifier<List<double>>(List<double>.filled(kVoiceSlots, 0));
  final ValueNotifier<String> _clock = ValueNotifier<String>('00:00.00');

  bool _ready = false;
  bool _listening = false;
  bool _starting = false;
  String _err = '';

  /// اللي خلص (نتايج نهائية) واللي لسه بيتقال.
  String _said = '';
  // (530) المحادثة: آخر سؤال ونتيجته. السؤال مابيسجّلش أي حاجة.
  AskQuery? _ask;
  List<Tx> _askHits = const [];
  String _live = '';

  /// (443) إحنا في نص إعادة فتح المحرك: الستاتس اللي بتيجي من جوه
  /// إعادة الفتح مش بتعمل واحدة تانية.
  bool _restarting = false;

  /// (446) العمليات اللي اتلقطت من اللي اتسمع، مربع لكل واحدة.
  List<VoiceItem> _chips = const [];

  final Stopwatch _sw = Stopwatch();
  Timer? _tick;
  Timer? _rel;
  double _lvl = 0, _lvlMin = 0, _lvlMax = 1;
  int _lvlSeen = 0;
  int _tickSinceWord = 0;
  double _phase = 0;

  bool get listening => _listening;

  @override
  void initState() {
    super.initState();
    final dbg = VoiceComposer.debugRec;
    if (dbg != null) {
      _wave.value = List<double>.of(dbg.wave);
      _clock.value = dbg.clock;
      _said = dbg.text;
      _listening = true;
      return;
    }
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _rel?.cancel();
    try {
      _engine.cancel();
    } catch (_) {}
    _wave.dispose();
    _clock.dispose();
    super.dispose();
  }

  String _fmtClock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final c = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return d2a('$m:$s.$c');
  }

  /// مستوى العمود الجديد. الجهاز اللي مش بيبعت مستوى صوت بنرسم له نبض من
  /// الكلام اللي وصل نفسه — حركة بتقول «سامعك»، مش قياس.
  double _sample() {
    if (_lvlSeen > 0) return _lvl;
    if (_tickSinceWord > 14) return 0;
    _phase += 0.55;
    final a = 0.5 + 0.5 * math.sin(_phase * 1.7);
    final b = 0.5 + 0.5 * math.sin(_phase * 0.9 + 1.2);
    return 0.18 + 0.72 * a * b;
  }

  void _tickFn() {
    if (!_listening) return;
    _tickSinceWord++;
    _clock.value = _fmtClock(_sw.elapsed);
    final v = _sample().clamp(0.0, 1.0).toDouble();
    _wave.value = (List<double>.of(_wave.value)..removeAt(0)..add(v));
  }

  // ------------------------------------------------------------- التسجيل

  /// (443) الجلسة بتفضل مفتوحة لحد ✓. محرك أندرويد بيقفل نفسه بعد أول
  /// نتيجة نهائية أو بعد سكوت، فبنفتحه تاني وبنكمّل تجميع اللي اتسمع.
  Future<void> _start() async {
    if (_listening || _starting) return;
    final t = AppScope.of(context).tr.t;
    _starting = true;
    _said = '';
    _live = '';
    _chips = const [];
    setState(() {
      _listening = true;
      _err = '';
    });
    _lvl = 0;
    _lvlMin = 0;
    _lvlMax = 1;
    _lvlSeen = 0;
    _tickSinceWord = 0;
    _sw
      ..reset()
      ..start();
    _clock.value = '00:00.00';
    _wave.value = List<double>.filled(kVoiceSlots, 0);
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 50), (_) => _tickFn());
    if (!_ready) _ready = await _initEngine();
    if (!_ready) {
      _fail(t('voice_unavailable'));
      _starting = false;
      return;
    }
    if (!mounted || !_listening) {
      _starting = false;
      return;
    }
    HapticFeedback.lightImpact();
    await _listen();
    _starting = false;
  }

  Future<bool> _initEngine() async {
    var timedOut = false;
    try {
      return await _engine
          .init(onError: _onEngineError, onStatus: _onStatus)
          .timeout(const Duration(seconds: 60), onTimeout: () {
        timedOut = true;
        return false;
      });
    } catch (e) {
      debugPrint('voice composer init failed: $e');
      return false;
    } finally {
      if (timedOut) debugPrint('voice composer init failed: timeout=true');
    }
  }

  /// نداء واحد للمحرك. مش بيتحقق من _listening: إعادة الفتح بتناديه
  /// والتسجيل شغّال.
  Future<void> _listen() async {
    if (!mounted || !_listening) return;
    final loc = speechLocale(AppScope.of(context).tr.lang);
    try {
      await _engine.listen(
        localeId: loc,
        onResult: _onResult,
        onLevel: _onLevel,
      );
    } catch (e) {
      // (437) السبب بيتكتب في اللوج، والمستخدم بيشوف جملة واحدة.
      debugPrint('voice composer listen failed: $e');
      HapticFeedback.heavyImpact();
      if (mounted) _fail(AppScope.of(context).tr.t('voice_unavailable'));
    }
  }

  /// (458) الكارت بيدير المايك من الهيدر بتاعه.
  void toggleMic() {
    if (_listening) {
      _done();
    } else {
      _start();
    }
  }

  /// (530) بيرد على السؤال بكارت إيصال. الفلترة على النوع والشهر والمبلغ.
  void _answer(String said) {
    final d = ProviderScope.containerOf(context).read(appProvider);
    final q = parseAsk(said);
    final hits = matchAsk<Tx>(
      d.tx,
      q: q,
      catOf: (x) => x.cat,
      dateOf: (x) => x.date,
      extraOf: (x) => x.extra,
      amtOf: (x) => x.amt,
    )..sort((a, b) => b.date.compareTo(a.date));
    setState(() {
      _ask = q;
      _askHits = hits;
      _said = said;
      _live = '';
    });
  }

  void _onResult(String text, bool isFinal) {
    if (!mounted) return;
    _tickSinceWord = 0;
    final txt = text.trim();
    setState(() {
      if (isFinal) {
        if (txt.isNotEmpty) _said = '$_said $txt'.trim();
        _live = '';
      } else {
        _live = txt;
      }
    });
    // (530) أول كلمة بتحدد: سؤال ولا عملية. السؤال بيروح للمحادثة ومش
    // بيوصل لشاشة الإضافة أبدًا، فمستحيل يسجّل حاجة.
    if (isFinal) {
      final said = '$_said $_live'.trim();
      if (isQuestion(said)) {
        _answer(said);
        return;
      }
      widget.onText?.call(said);
    }
    // (446) المربعات بتتحسب من اللي اتسمع لحد دلوقتي، مش بعد ✓.
    if (isFinal) {
      final f = widget.items;
      if (f != null) {
        final txt = '$_said $_live'.trim();
        try {
          _chips = txt.isEmpty ? const <VoiceItem>[] : f(txt);
        } catch (_) {
          _chips = const <VoiceItem>[];
        }
      }
    }
    // (443) النتيجة النهائية مش نهاية الجلسة: بنفتح المحرك تاني على طول.
    if (isFinal) _restart(const Duration(milliseconds: 120));
  }

  void _onLevel(double level) {
    _lvlSeen++;
    if (level < _lvlMin) _lvlMin = level;
    if (level > _lvlMax) _lvlMax = level;
    final span = _lvlMax - _lvlMin;
    _lvl = span < 0.001
        ? 0
        : ((level - _lvlMin) / span).clamp(0.0, 1.0).toDouble();
  }

  /// المنصة بتبعت done / notListening بعد كل جملة: بنفتح السماع تاني
  /// بدل ما التسجيل يخلص من غير ما حد يدوس ✓.
  void _onStatus(String s) {
    if (!mounted || _restarting) return;
    if ((s == 'done' || s == 'notListening') && _listening) {
      _restart(const Duration(milliseconds: 120));
    }
  }

  /// أخطاء السكوت مش أعطال: معناها إن المحرك سكت، فبنفتحه تاني.
  /// الأعطال الحقيقية (ميكروفون مرفوض، محرك مش موجود) هي اللي بتوقف.
  void _onEngineError(String code) {
    if (!mounted) return;
    if (_silenceCodes.contains(code)) {
      if (_listening) _restart(const Duration(milliseconds: 300));
      return;
    }
    _fail(AppScope.of(context).tr.t('voice_unavailable'));
  }

  static const Set<String> _silenceCodes = {
    'error_no_match',
    'error_no_speech',
    'error_speech_timeout',
    'error_busy',
    'error_recognizer_busy',
  };

  /// إعادة فتح المحرك. الشريط بيفضل في شكل التسجيل، والساعة ما بتوقفش،
  /// والنص اللي اتسمع بيتجمّع في _said.
  void _restart(Duration gap) {
    if (!_listening || _rel != null) return;
    _restarting = true;
    _rel = Timer(gap, () async {
      _rel = null;
      await _stopEngine();
      _restarting = false;
      if (!mounted || !_listening) return;
      await _listen();
    });
  }

  /// بيسكّت المحرك بس. العدّاد والموجة بيفضلوا شغالين.
  Future<void> _stopEngine() async {
    if (!_ready) return;
    try {
      await _engine.stop();
    } catch (_) {}
  }

  Future<void> _stopStt() async {
    _tick?.cancel();
    _tick = null;
    await _stopEngine();
  }

  void _fail(String msg) {
    _tick?.cancel();
    _tick = null;
    _restarting = false;
    if (!mounted) return;
    setState(() {
      _listening = false;
      _err = msg;
    });
    _wave.value = List<double>.filled(kVoiceSlots, 0);
    _clock.value = '00:00.00';
  }

  /// ✕: بيرمي التسجيل. الفورم ما بيتغيّرش.
  Future<void> _cancel() async {
    _rel?.cancel();
    _rel = null;
    final was = _listening;
    _listening = false;
    _restarting = false;
    _said = '';
    _live = '';
    _chips = const [];
    setState(() => _err = '');
    if (was) await _stopStt();
    widget.onCancel?.call();
  }

  /// ✓: بيوقف التسجيل وبيسلّم النص. الحفظ مش هنا.
  Future<void> _done() async {
    _rel?.cancel();
    _rel = null;
    final text = '$_said $_live'.trim();
    _listening = false;
    _restarting = false;
    await _stopStt();
    _said = '';
    _live = '';
    if (text.isEmpty) {
      if (!mounted) return;
      setState(() => _err = AppScope.of(context).tr.t('voice_not_heard'));
      return;
    }
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _err = '');
    widget.onDone(text);
  }

  /// (446) مربع عملية: النوع والمبلغ، وتحته البند أو اسم الشخص.
  Widget _chip(AppScope a, Pal p, String Function(String) t, VoiceItem it,
      {int? number}) {
    final debt = it.type == 'loan' || it.type == 'borrow';
    // (458) كلمته هو الأول: «بنزين» تفضل «بنزين» مش «مواصلات». البند
    // بيتعرض بس لما مفيش كلمة منه.
    final sub = debt
        ? it.note
        : (it.note.isNotEmpty ? it.note : catLabel(it.cat));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x6),
      decoration: BoxDecoration(
        color: a.pal.page,
        borderRadius: BorderRadius.circular(Rd.l),
        border: Border.all(color: p.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (number != null) ...[
            // (456) رقم الصف: العمليات بتيجي واحد ورا التاني وهو بيتكلم.
            // الرقم في دايرة من غير نقطة — قاعدة ٣١٣: مفيش نص بيخلص بنقطة.
            Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.inp,
                shape: BoxShape.circle,
              ),
              child: Text('$number',
                  style: TextStyle(
                      fontSize: Fs.cap,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: p.mut)),
            ),
            const SizedBox(width: Sp.x4),
          ],
          Text(t('type_${it.type}'),
              style: TextStyle(
                  fontSize: Fs.small,
                  fontWeight: FontWeight.w700,
                  color: p.text)),
          const SizedBox(width: Sp.x6),
          Text(fmtNum(it.amt),
              style: TextStyle(
                  fontSize: Fs.small,
                  fontWeight: FontWeight.w600,
                  color: p.text)),
          if (sub.trim().isNotEmpty) ...[
            const SizedBox(width: Sp.x6),
            Text(sub,
                style: TextStyle(fontSize: Fs.small, color: p.mut)),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- الرسم

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final heard = widget.heard;
    final line = _listening
        ? ('$_said $_live'.trim().isEmpty ? t('voice_listening') : '$_said $_live'.trim())
        : (heard ?? '');
    final note = _listening ? null : (_err.isNotEmpty ? _err : widget.note);
    // (471) «بيسمع…» بس هي اللي رمادية. أول ما يبقى فيه كلام اتسمع، النص
    // بياخد نفس لون تسميات الصفوف — مش أفتح منها.
    final waiting = _listening &&
        heard == null &&
        _said.trim().isEmpty &&
        _live.trim().isEmpty;
    final showBar = line.isNotEmpty || note != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBar) ...[
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: Sp.x14, vertical: widget.bare ? Sp.x6 : Sp.x10),
            // (471) جوه الكارت الجملة مش صندوق: هي تأكيد إن التطبيق سمع،
            // فنص تانوي على سطح الكارت. الصندوق الرمادي كان بينافس الصفوف
            // وهو أضعف حاجة في الكارت. بره الكارت (شاشة الإضافة) بيفضل
            // صندوق زي ما هو.
            decoration: widget.bare
                ? null
                : BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(Rd.l),
                    border: Border.all(color: p.line),
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (line.isNotEmpty)
                  // (479) على أكبر حجم خط الجملة بتتقصّ على سطرين بنقط،
                  // والنص الكامل بيفضل مقروء للقارئ. سكرول جوه سكرول في
                  // كارت بالحجم ده أسوأ من سطر مقصوص.
                  Semantics(
                    label: line,
                    child: Text(line,
                    // (472) فقرة من أول السطر (يمين في RTL)، مش في النص.
                    textAlign: TextAlign.start,
                    maxLines:
                        MediaQuery.textScalerOf(context).scale(1) > 1.25
                            ? 2
                            : 3,
                    overflow: TextOverflow.ellipsis,
                    // (471) في الكارت الجملة أصغر وأخف وزنًا من الصفوف
                    // (١٤ مقابل ١٥٫٥، ووزن ٤٠٠ مقابل ٦٠٠) — الترتيب من الحجم
                    // والوزن، واللون لسه نفس سواد تسميات الصفوف مش أفتح.
                    style: TextStyle(
                        fontSize: widget.bare ? Fs.bodyS : Fs.p15_5,
                        height: 1.35,
                        fontWeight: widget.bare
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: waiting ? p.mut : p.text)),
                  ),
                if (note != null) ...[
                  const SizedBox(height: Sp.x4),
                  Text(note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ],
                // (446) عملية واحدة مش محتاجة مربع (الفورم بيوريها). من
                // اتنين وطالع المربعات هي اللي بتقول إن الجملة فيها أكتر من
                // عملية، وده اللي كان ناقص بعد ٤٤١.
                if (!widget.bare &&
                    (widget.numbered
                        ? _chips.isNotEmpty
                        : _chips.length > 1)) ...[
                  const SizedBox(height: Sp.x8),
                  Wrap(
                    spacing: Sp.x6,
                    runSpacing: Sp.x6,
                    children: [
                      for (var i = 0; i < _chips.length; i++)
                        _chip(a, p, t, _chips[i],
                            number: widget.numbered ? i + 1 : null)
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Sp.x8),
        ],
        if (_ask != null) ...[
          const SizedBox(height: Sp.x10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: Sp.x14, vertical: Sp.x10),
              decoration: BoxDecoration(
                  color: a.acc[0], borderRadius: BorderRadius.circular(18)),
              child: Text(_said,
                  style: const TextStyle(fontSize: Fs.body, color: Colors.white)),
            ),
          ),
          const SizedBox(height: Sp.x6),
          AskAnswer(
            q: _ask!,
            hits: _askHits,
            onOpen: (tx) => openReceipt(context, tx, save: saveReceiptToGallery),
            onSave: (tx) => saveReceiptToGallery('${tx.extra['img'] ?? ''}'),
          ),
        ],
        // (458) الكارت بيرسم أزراره بنفسه، فالكومبوزر بيسيب النص بس.
        if (widget.micBar)
          _micStrip(a, p)
        else if (!widget.bare)
          if (_listening) _recStrip(a, p) else _restStrip(a, p, t('voice_composer_hint')),
      ],
    );
  }

  /// الحالة الساكنة: نفس كبسولة الرئيسية — نص باهت ومايك في الطرف.
  Widget _restStrip(AppScope a, Pal p, String hint) => PressDim(
        onTap: _start,
        child: Container(
          height: 50,
          padding: const EdgeInsetsDirectional.fromSTEB(Sp.x14, 0, Sp.x6, 0),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(Rd.xxl),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.body, color: p.mut)),
              ),
              Semantics(
                button: true,
                label: AppScope.of(context).tr.t('today_speak'),
                child: _circleButton(
                  icon: CupertinoIcons.waveform,
                  fill: a.acc[0],
                  color: Colors.white,
                  onTap: _start,
                ),
              ),
            ],
          ),
        ),
      );

  /// (461) شريط المايك: دايرة المايك في الطرف والموجة جنبها بتتحرك مع
  /// الكلام. مفيش ✕ ولا ✓ هنا — دول فوق في الكارت.
  Widget _micStrip(AppScope a, Pal p) => Padding(
        // (462) حشو الكارت: الموجة ما تلمسش حرف الكارت.
        padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x2, Sp.x12, Sp.x2),
        child: SizedBox(
        height: 52,
        child: Row(children: [
          Semantics(
            button: true,
            label: AppScope.of(context).tr.t('today_speak'),
            child: GestureDetector(
              key: const ValueKey('voice-card-mic'),
              behavior: HitTestBehavior.opaque,
              onTap: toggleMic,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _listening
                      ? a.acc[0]
                      : a.acc[0].withValues(alpha: .14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                    _listening ? CupertinoIcons.stop_fill : CupertinoIcons.waveform,
                    size: 20,
                    color: _listening ? Colors.white : a.acc[0]),
              ),
            ),
          ),
          const SizedBox(width: Sp.x10),
          Expanded(
            child: ValueListenableBuilder<List<double>>(
              valueListenable: _wave,
              builder: (c, w, _) => Row(
                children: [
                  // كل عمود في Expanded: الشريط بيتقاس على العرض المتاح،
                  // فمفيش overflow على أي مقاس.
                  for (var i = 0; i < w.length; i++)
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 3,
                          height: 3 + 21 * w[i].clamp(0.0, 1.0),
                          decoration: BoxDecoration(
                            color: a.acc[0].withValues(alpha: .55),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (widget.micTrailing != null) ...[
            const SizedBox(width: Sp.x10),
            widget.micTrailing!,
          ],
        ]),
      ));

  /// حالة التسجيل: ✕ / الموجة / ✓ في نفس الكبسولة.
  Widget _recStrip(AppScope a, Pal p) => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
        // (458) في الكارت الشريط صف مش حقل: من غير تعبئة ولا إطار.
        decoration: widget.bare
            ? null
            : BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.xxl),
                border: Border.all(color: p.line),
              ),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: AppScope.of(context).tr.t('voice_discard'),
              child: _circleButton(
                icon: CupertinoIcons.xmark,
                fill: kVoiceRecCancel.withValues(alpha: .14),
                color: kVoiceRecCancel,
                onTap: _cancel,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x10),
                child: SizedBox(
                  height: 22,
                  child: ValueListenableBuilder<List<double>>(
                    valueListenable: _wave,
                    builder: (c, lv, __) => CustomPaint(
                      painter: VoiceWavePainter(lv, a.acc[0], slim: true),
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: AppScope.of(context).tr.t('voice_use'),
              child: _circleButton(
                icon: CupertinoIcons.checkmark,
                fill: a.acc[0],
                color: Colors.white,
                onTap: _done,
              ),
            ),
          ],
        ),
      );

  /// دايرة ٣٤ في هدف لمس ٤٨ (حارس ٣٩٢).
  Widget _circleButton({
    required IconData icon,
    required Color fill,
    required Color color,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
              child: Icon(icon, size: Ic.glyph, color: color),
            ),
          ),
        ),
      );
}

/// شريط الصوت: أعمدة ١dp على مسافة ٤dp، متطابقة حوالين خط النص، والسكون
/// بيتحول لنقط صغيرة. البلايهيد ثابت في نص الشاشة والأعمدة بتتحرك تحته.
class VoiceWavePainter extends CustomPainter {
  VoiceWavePainter(this.levels, this.color, {this.slim = false});

  final List<double> levels;
  final Color color;
  final bool slim;

  @override
  void paint(Canvas canvas, Size size) {
    const double pitch = 4, barW = 1.2;
    final n = (size.width / pitch).floor();
    final mid = size.height / 2;
    final maxH = size.height * (slim ? .5 : .64);
    final paint = Paint()..isAntiAlias = true;
    for (var i = 0; i < n; i++) {
      final idx = levels.length - n + i;
      final v = (idx >= 0 && idx < levels.length) ? levels[idx] : 0.0;
      final cx = i * pitch + pitch / 2;
      if (v < .03) {
        paint.color = color.withValues(alpha: .42);
        canvas.drawCircle(Offset(cx, mid), slim ? 1.0 : 1.25, paint);
      } else {
        final h = (2 + v * maxH).clamp(2.0, maxH).toDouble();
        paint.color = color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - barW / 2, mid - h / 2, barW, h),
            const Radius.circular(.6),
          ),
          paint,
        );
      }
    }
    if (slim) return;
    paint.color = color;
    canvas.drawRect(
        Rect.fromLTWH(size.width / 2 - .5, 8, 1, size.height - 16), paint);
    canvas.drawCircle(Offset(size.width / 2, 8), 3, paint);
    canvas.drawCircle(Offset(size.width / 2, size.height - 8), 3, paint);
  }

  @override
  bool shouldRepaint(covariant VoiceWavePainter old) =>
      old.levels != levels || old.color != color;
}
