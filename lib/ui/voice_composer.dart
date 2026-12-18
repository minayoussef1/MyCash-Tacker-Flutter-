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

/// (438) ألوان الشريط: ✕ أحمر المصروف، و✓ بلون التمييز من الثيم نفسه —
/// الأزرق في التطبيق مصدره واحد (accentPair)، مفيش أزرق مكتوب بالإيد هنا.
const Color kVoiceRecCancel = Color(0xFFFF3B30);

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

  const VoiceComposer({
    super.key,
    required this.onDone,
    this.onCancel,
    this.autoStart = false,
    this.heard,
    this.note,
    this.engine,
    this.items,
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
  Widget _chip(AppScope a, Pal p, String Function(String) t, VoiceItem it) {
    final debt = it.type == 'loan' || it.type == 'borrow';
    final sub = debt ? it.note : catLabel(it.cat);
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
    final showBar = line.isNotEmpty || note != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBar) ...[
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Sp.x14, vertical: Sp.x10),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (line.isNotEmpty)
                  Text(line,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.p15_5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: _listening && heard == null ? p.mut : p.text)),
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
                if (_chips.length > 1) ...[
                  const SizedBox(height: Sp.x8),
                  Wrap(
                    spacing: Sp.x6,
                    runSpacing: Sp.x6,
                    children: [for (final it in _chips) _chip(a, p, t, it)],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Sp.x8),
        ],
        if (_listening) _recStrip(a, p) else _restStrip(a, p, t('voice_composer_hint')),
      ],
    );
  }

  /// الحالة الساكنة: نفس كبسولة الرئيسية — نص باهت ومايك في الطرف.
  Widget _restStrip(AppScope a, Pal p, String hint) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _start,
        child: Container(
          height: 48,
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

  /// حالة التسجيل: ✕ / الموجة / ✓ في نفس الكبسولة.
  Widget _recStrip(AppScope a, Pal p) => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
        decoration: BoxDecoration(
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
