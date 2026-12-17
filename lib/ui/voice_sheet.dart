import 'dart:async';
import '../core/i18n/names.dart';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show HapticFeedback, MissingPluginException, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/logic/plan_logic.dart';
import '../core/voice/tts.dart';
import '../core/logic/voice_intent.dart';
import '../core/logic/voice_dialogue.dart';
import '../core/logic/voice_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import '../core/sms/sms_inbox.dart';
import 'add_screen.dart';
import 'ios_list.dart';
import 'app_icons.dart';
import 'kit.dart';
import 'sms_screen.dart' show openBankSms;
import 'stack_menu.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

/// اختيار طريقة الإضافة: صوتي/يدوي + كرر آخر عملية + الأكتر استخدامًا + اختصارات
void showAddChooser(BuildContext context) {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final p = a.pal;
  final d = ProviderScope.containerOf(context).read(appProvider);
  final cur = d.settings.cur;
  // (212) السطح الأبيض بتاع الشيت كان بيخفي الكروت (p.inp وIosGroup أبيض على أبيض).
  // فالكروت بلون مجموعة iOS صريح بيفرق عن خلفية الشيت في الفاتح والداكن.
  final dark = Theme.of(context).brightness == Brightness.dark;
  final card = dark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7);
  Widget tile(IconData icon, String label, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 96,
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: Fs.p32, color: p.text),
                const SizedBox(height: 6),
                Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
              ],
            ),
          ),
        ),
      );

  // آخر عملية مصروف/دخل (بالتسجيل)
  Tx? last;
  for (final x in d.tx) {
    if ((x.type == 'expense' || x.type == 'income') && (last == null || x.t > last.t)) {
      last = x;
    }
  }

  // الأكتر استخدامًا: آخر ٦٠ يوم، نفس النوع + الفئة + الوصف، الأعلى تكرارًا (٢+)
  final since = isoDay(DateTime.now().subtract(const Duration(days: 60)));
  final cnt = <String, int>{};
  final latest = <String, Tx>{};
  final amts = <String, Map<num, int>>{};
  for (final x in d.tx) {
    final nt = x.note.trim();
    if (nt.isEmpty || x.date.compareTo(since) < 0) continue;
    if (x.type != 'expense' && x.type != 'income') continue;
    final k = '${x.type}|${x.cat}|$nt';
    cnt[k] = (cnt[k] ?? 0) + 1;
    final l = latest[k];
    if (l == null || x.t > l.t) latest[k] = x;
    final m = amts[k] ??= {};
    m[x.amt] = (m[x.amt] ?? 0) + 1;
  }
  final keys = cnt.keys.where((k) => cnt[k]! >= 2).toList()
    ..sort((x, y) => cnt[y]!.compareTo(cnt[x]!));
  final top = keys.take(4).toList();

  void prefill(Tx x, {num? amt}) {
    Navigator.pop(context);
    openAddScreen(context,
        preType: x.type,
        preCat: x.cat,
        preNote: x.note,
        preAmt: amt ?? x.amt,
        preW: x.w);
  }

  /// (417) `null` يعني الصف متعطّل: باهت، من غير سهم، ومش بيتداس.
  Widget row(IconData ic, Color ic0, String label, VoidCallback? f,
          {String sub = '', String badge = ''}) =>
      PressHighlight(
        onTap: f,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: Ic.tile,
                height: Ic.tile,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: f == null ? ic0.withValues(alpha: .35) : ic0,
                  borderRadius: BorderRadius.circular(Rd.xs),
                ),
                child: Icon(ic, size: Ic.glyph, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.title,
                            fontWeight: FontWeight.w500,
                            color: f == null ? p.mut : p.text)),
                    if (sub.isNotEmpty)
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ],
                ),
              ),
              if (badge.isNotEmpty)
                Container(
                  margin: const EdgeInsetsDirectional.only(end: 8),
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: Sp.x2),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFF3B30),
                      borderRadius: BorderRadius.circular(Rd.s)),
                  child: Text(badge,
                      style: const TextStyle(
                          color: Colors.white, fontSize: Fs.small, fontWeight: FontWeight.w800)),
                ),
              if (f != null) chev(context, size: 18),
            ],
          ),
        ),
      );

  Widget group(List<Widget> rs) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(Rd.l)),
        child: Column(
          children: [
            for (var i = 0; i < rs.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: .5, indent: 56, color: p.line),
              rs[i],
            ],
          ],
        ),
      );

  final smsPend = SmsInbox.pending(d).length;
  final rows = <Widget>[
    row(
        CupertinoIcons.arrow_right_arrow_left,
        const Color(0xFF5E5CE6),
        t('chooser_transfer'),
        d.wallets.length < 2
            ? null
            : () {
                Navigator.pop(context);
                openAddScreen(context, openTypes: true);
              }),
    row(CupertinoIcons.person_2_fill, const Color(0xFF34C759), t('chooser_debt'), () {
      Navigator.pop(context);
      openAddScreen(context, openTypes: true);
    }),
    if (smsPend > 0)
      row(CupertinoIcons.chat_bubble_fill, const Color(0xFF0A84FF), t('chooser_sms'), () {
        Navigator.pop(context);
        openBankSms(context);
      }, badge: d2a(smsPend)),
  ];

  showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(t('chooser_title'),
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            tile(CupertinoIcons.mic_fill, t('chooser_voice'), () {
              Navigator.pop(context);
              showAppSheet(context, const VoiceSheet());
            }),
            const SizedBox(width: 12),
            tile(CupertinoIcons.pencil, t('chooser_manual'), () {
              Navigator.pop(context);
              openAddScreen(context);
            }),
          ],
        ),
        const SizedBox(height: 14),
        if (last != null) ...[
          group([
            row(CupertinoIcons.repeat, const Color(0xFFFF9F0A), t('chooser_repeat'), () => prefill(last!),
                sub:
                    '${last.note.trim().isNotEmpty ? last.note.trim() : (last.cat.isNotEmpty ? catLabel(last.cat) : t('type_${last.type}'))} - ${fmtNum(last.amt)} $cur'
                        .trim()),
          ]),
          const SizedBox(height: 14),
        ],
        if (top.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
            child: Text(t('chooser_top'),
                style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w600, color: p.mut)),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in top)
                Builder(builder: (_) {
                  var best = latest[k]!.amt;
                  var bc = 0;
                  amts[k]!.forEach((v, c) {
                    if (c > bc) {
                      bc = c;
                      best = v;
                    }
                  });
                  return GestureDetector(
                    onTap: () => prefill(latest[k]!, amt: best),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x8),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(latest[k]!.note.trim(),
                              style: TextStyle(
                                  fontSize: Fs.bodyS, fontWeight: FontWeight.w600, color: p.text)),
                          const SizedBox(width: 6),
                          Text(fmtNum(best),
                              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
          const SizedBox(height: 14),
        ],
        group(rows),
        if (d.wallets.length < 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x8, Sp.x4, 0),
            child: Text(t('wal_transfer_need2'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: Fs.small, color: p.mut)),
          ),
      ],
    ),
  );
}

/// تسجيل صوتي (٢٤٨): الشريط بلون الأكسنت، الكلام بيتكتب وهو بيتكلم، الصفوف
/// بتطلع واحدة واحدة، وبعد ٥ ثواني سكوت التسجيل بيقف وبيسأل «تحب تحفظ دي؟».
/// مفيش حفظ من غير الجواب.
class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({super.key});

  /// (430) ستيلز بس: مستويات الموجة والساعة اللي الشريط يعرضهم من غير ما
  /// المايك يفتح. التطبيق عمره ما بيحط فيها حاجة.
  @visibleForTesting
  static ({List<double> wave, String clock})? debugRec;

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

Map<String, dynamic>? _asMap(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : null;

// كلمتين ثابتتين في الشيت، مش لون الأكسنت (قرار مينا).
const Color kVoiceCancel = Color(0xFFFF3B30);
const Color kVoiceSave = Color(0xFF007AFF);
const double kSilenceLimit = 5;

/// (266) السكتة اللي بعدها كارت المراجعة بيظهر: ٢٫٥ ثانية من غير كلام.
const double kReviewQuiet = 2.5;
// (261) سطر السبب التقني: مقفول في النسخة العادية، اللوج شغال دايمًا.
const bool kVoiceDiag = false;

class _VoiceSheetState extends ConsumerState<VoiceSheet> {
  final SpeechToText _stt = SpeechToText();

  /// (296) بيقول اللي اتسجل: بعد الحفظ بس، ولو المفتاح شغال والصوت متاح.
  /// المستمع بيتوقف الأول (الكلام والاستماع بيتخانقوا)، وأي فشل بيسكت بهدوء.
  Future<void> _saySaved(List<VoiceItem> items, AppData d) async {
    _spoke = false;
    if (d.rest['ttsOn'] != true) return;
    final ar = AppScope.of(context).tr.isAr;
    final st = await Tts.check(lang: ar ? 'ar' : 'en');
    if (st != TtsStatus.ok) {
      _ttsWhy = st;
      return;
    }
    try {
      await _stt.stop();
    } catch (_) {}
    final cur = d.settings.cur;
    final list = [
      for (final it in items) TtsItem(it.type, it.cat, it.amt, name: it.note)
    ];
    final line = ttsReply(list, ar: ar, cur: ar ? cur : '');
    if (line.isNotEmpty) _spoke = await Tts.speak(line, lang: ar ? 'ar' : 'en');
  }
  /// (355) بينطق السطر وبعدين يفتح المايك — بعد ما الكلام يخلص فعلًا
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
    // (355) المايك بيقف بالطريقة اللي بتصفّر _listening، وإلا _start()
    // هيرجع على طول والمايك ما يفتحش تاني بعد الكلام.
    await _stop(ask: false);
    if (!mounted) return;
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

  bool _isYes(String txt) => voiceAnswer(txt) == VoiceAnswer.yes;

  bool _isNoNow(String txt) => voiceAnswer(txt) == VoiceAnswer.no;

  final _tc = TextEditingController();

  // شريط الصوت: حلقة مستويات، ٠ = سكون (نقطة صغيرة على الخط).
  static const int _slots = 120;
  final ValueNotifier<List<double>> _wave =
      ValueNotifier<List<double>>(List<double>.filled(_slots, 0));
  final ValueNotifier<String> _clock = ValueNotifier<String>('00:00.00');
  final ValueNotifier<double> _drain = ValueNotifier<double>(1);
  final ValueNotifier<int> _left = ValueNotifier<int>(0);

  bool _ready = false;
  bool _listening = false;
  bool _asking = false;
  // (262) الخدمة جوه التطبيق مش ظاهرة: بنشتغل بنافذة الصوت بتاعة النظام بدل التسجيل.
  bool _noEngine = false;
  bool _dlgBusy = false;
  String _err = '';
  // (260) سبب تقني صغير تحت الرسالة: أي فرع اشتغل وإيه اللي رجعته المنصة.
  String _diag = '';
  String? _wOverride;
  bool _walManual = false;
  VoiceResult? _res;

  /// (274) جولة الحوار: سؤال واحد أو نتيجة محسومة.
  VoiceTurn? _turn;
  int _shown = 0;

  // (٢٤٩) الخيط: بعد أول حفظ الشيت ما بيقفلش، بيكمل محادثة.
  final List<_Msg> _thread = <_Msg>[];
  String _live = '';
  String _lastWords = '';
  int _savedTotal = 0;

  /// (297) هل الكلام طلع فعلًا، ولو لأ ليه — بيتقال للمستخدم بعد الحفظ.
  bool _spoke = false;
  TtsStatus? _ttsWhy;
  /// (355) سألنا «تحب تحفظ دي؟» ومستنيين آه أو لا.
  bool _awaitSave = false;
  bool _heard = false;

  Timer? _tick;
  Timer? _reveal;
  // (265) مؤقت إعادة السماع: بعد كل جملة بنفتح نافذة الصوت تاني لوحده،
  // عشان تبقى محادثة مش ضغطة مايك على كل جملة.
  Timer? _rel;
  // (265) موجة نافذة النظام: مفيش مستويات صوت بترجع من النافذة، فالموجة
  // حركة سكون بتقول «سامعك» — مش قياس. بتشتغل طول ما النافذة مفتوحة.
  Timer? _wvTick;
  int _wvPhase = 0;
  final Stopwatch _sw = Stopwatch();
  double _quiet = 0;
  double _lvl = 0, _lvlMin = 0, _lvlMax = 1;
  int _lvlSeen = 0;
  double _phase = 0;
  /// (266) عدد التكات من آخر كلمة: بديل الساعة في حساب الصمت، عشان
  /// الصمت يتحسب من نفس التكت اللي بيرسم الشريط.
  int _tickSinceWord = 0;

  @override
  void initState() {
    super.initState();
    // (430) خطّاف للستيلز بس: بيحقن مستويات الموجة والساعة عشان الشريط
    // يتصوّر وهو شغال من غير ما المايك يفتح.
    final dbg = VoiceSheet.debugRec;
    if (dbg != null) {
      _wave.value = List<double>.of(dbg.wave);
      _clock.value = dbg.clock;
      _listening = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _reveal?.cancel();
    _rel?.cancel();
    _pause?.cancel();
    _wvTick?.cancel();
    try {
      _stt.cancel();
    } catch (_) {}
    _tc.dispose();
    _wave.dispose();
    _clock.dispose();
    _drain.dispose();
    _left.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- الأرقام

  String _fmtClock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final c = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return d2a('$m:$s.$c');
  }

  String _hm(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return d2a('$h:$m ${t.hour < 12 ? 'ص' : 'م'}');
  }

  /// مستوى العمود الجديد. الجهاز اللي مش بيبعت مستوى صوت بنرسم له نبض من
  /// الكلام اللي وصل نفسه، عشان الشريط ما يفضلش نقط وهو بيتكلم.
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
    if (v > 0.12) {
      _quiet = 0;
    } else {
      _quiet += 0.05;
    }
    _drain.value = (1 - _quiet / kSilenceLimit).clamp(0.0, 1.0).toDouble();
    _left.value = _quiet > 0.3 ? (kSilenceLimit - _quiet).ceil() : 0;
    // (266) سكتة حقيقية: الكارت بيظهر لوحده، من غير سؤال بعد كل جملة.
    if (_pending.isNotEmpty && !_reviewOn && _quiet >= kReviewQuiet) {
      setState(() => _reviewOn = true);
      _scrollToLatest();
    }
    if (_quiet >= kSilenceLimit) {
      if (_threadMode) {
        // (265) محادثة: بنسكت شوية فبنفتح سماع جديد بدل ما نسأل ونقف.
        _stop(ask: false);
        _rel?.cancel();
        _rel = Timer(const Duration(milliseconds: 300), () {
          _rel = null;
          if (mounted && _threadMode && !_listening) _start();
        });
      } else {
        _stop(ask: true);
      }
    }
  }

  // ---------------------------------------------------------------- التسجيل

  Future<void> _start() async {
    if (_listening) return;
    if (_noEngine) {
      _dialog();
      return;
    }
    final a = AppScope.of(context);
    final t = a.tr.t;
    setState(() {
      _listening = true;
      _asking = false;
      _err = '';
      _diag = '';
      _heard = false;
    });
    _quiet = 0;
    _lvl = 0;
    _lvlMin = 0;
    _lvlMax = 1;
    _lvlSeen = 0;
    _sw
      ..reset()
      ..start();
    _clock.value = '00:00.00';
    _drain.value = 1;
    _left.value = 0;
    _wave.value = List<double>.filled(_slots, 0);
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 50), (_) => _tickFn());
    var timedOut = false;
    try {
      if (!_ready) {
        _ready = await _stt
            .initialize(
              debugLogging: true,
              // (260) مانطلبش BLUETOOTH_CONNECT: مش في المانيفست، فالأندرويد بيرجّعه
              // مرفوض على طول من غير ما تظهر رسالة. بنسأل على المايك بس.
              options: [SpeechConfigOption('android', 'noBluetooth', true)],
              onError: (e) {
                if (mounted) {
                  setState(() {
                    _listening = false;
                    _err = e.errorMsg;
                    _diag = 'onError: ${e.errorMsg} permanent=${e.permanent}';
                  });
                  _tick?.cancel();
                  _tick = null;
                }
              },
              onStatus: (s) {
                if ((s == 'done' || s == 'notListening') && mounted && _listening) {
                  _stop(ask: true);
                }
              },
            )
            // (260) كان 8 ثواني: أول مرة بيظهر فيها طلب إذن المايك، وقرار المستخدم
            // بياخد أطول من كده، فالـ timeout كان بيرجّع false والإذن بيتقبل بعدها
            // فيبقى الشيت بيقول "مش شغال" والمايك شغال. 60 ثانية ولسه فيه سقف.
            .timeout(const Duration(seconds: 60), onTimeout: () {
          timedOut = true;
          return false;
        });
      }
      if (!_ready) {
        if (mounted) {
          setState(() {
            _listening = false;
            _err = t('voice_unavailable');
            _diag = timedOut ? 'init-timeout' : 'init-false';
          });
          _tick?.cancel();
          _tick = null;
        }
        return;
      }
      final lang = ref.read(appProvider).settings.lang;
      final loc = speechLocale(lang);
      if (!mounted) return;
      // (261) الإقلاع نجح: أي رسالة خطأ قديمة من محاولة فاشلة قبل كده تتشال.
      if (_err.isNotEmpty || _diag.isNotEmpty) {
        setState(() {
          _err = '';
          _diag = '';
        });
      }
      // (410) هابتيك بدء التسجيل: بيتنطق بعد ما listen ترجع فعلًا، مش لما
      // الشيت يتفتح، عشان يبقى معناه «المايك شغال» بجد.
      HapticFeedback.lightImpact();
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) {
          if (!mounted) return;
          _tickSinceWord = 0;
          _quiet = 0;
          final txt = r.recognizedWords.trim();
          // (265) كل جملة بتمشي في نفس المحادثة، أول جملة كمان: فقاعته ومعاها
          // سطر العملية ورد التطبيق، مش خانة كتابة منفصلة.
          setState(() {
            if (txt.isNotEmpty) _heard = true;
            // (266) بيتكلم تاني؟ المراجعة تتنحى، مش تفضل واقفة وهي بقت قديمة.
            if (txt.isNotEmpty && _reviewOn) _reviewOn = false;
            _live = r.finalResult ? '' : txt;
            if (r.finalResult && txt.isNotEmpty) _commitWords(txt);
          });
          if (txt.isNotEmpty && !r.finalResult) {
            _pause?.cancel();
            _pause = null;
          }
          if (r.finalResult && txt.isNotEmpty) _restartListen();
        },
        onSoundLevelChange: (level) {
          _lvlSeen++;
          if (level < _lvlMin) _lvlMin = level;
          if (level > _lvlMax) _lvlMax = level;
          final span = _lvlMax - _lvlMin;
          _lvl = span < 0.001
              ? 0
              : ((level - _lvlMin) / span).clamp(0.0, 1.0).toDouble();
        },
        localeId: loc,
        listenFor: const Duration(minutes: 5),
        pauseFor: const Duration(seconds: 10),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (e) {
      // (260) مش بنبلع السبب: recognizerNotAvailable / multipleRequests / فشل
      // listen كلهم كانوا بيوصلوا هنا ونفس الرسالة العامة.
      debugPrint('voice start failed: $e');
      // (410) وهابتيك فشل لما التسجيل ما يبدأش.
      HapticFeedback.heavyImpact();
      if (mounted) {
        setState(() {
          _listening = false;
          _err = t('voice_unavailable');
          _diag = '${_ready ? 'listen-threw' : 'init-threw'}: $e';
          if (e is PlatformException && e.code == 'recognizerNotAvailable') {
            _noEngine = true;
            _err = '';
          }
        });
        _tick?.cancel();
        _tick = null;
        _wave.value = List<double>.filled(_slots, 0);
        _drain.value = 0;
        _left.value = 0;
        _clock.value = '00:00.00';
        // (265) النافذة بتفتح لوحدها كل مرة المايك يلاقي الخدمة مش موجودة،
        // مش أول مرة بس: قبل كده بعد أول جملة كان المايك بيموت ومش بيفتح حاجة.
        if (_noEngine && !_dlgBusy) _dialog();
      }
    }
  }

  /// (265) ننزل لآخر فقاعة جديدة. لو الفقاعة ظاهرة خلاص مفيش حركة خالص.
  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sc = Scrollable.maybeOf(context);
      if (sc == null || !sc.position.hasContentDimensions) return;
      final pos = sc.position;
      final target = pos.maxScrollExtent;
      if (target <= pos.pixels + 1) return;
      if (noAnim) {
        pos.jumpTo(target);
      } else {
        pos.animateTo(target,
            duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  /// (265) جملة مكتوبة في الخيط: نفس فقاعات الكلام ونفس الرد ونفس التأجيل.
  void _commitTyped(String txt) {
    final v = txt.trim();
    if (v.isEmpty) return;
    _tc.clear();
    setState(() {
      _commitDialogWords(v);
    });
  }

  /// (265) محادثة بالتسجيل الجوهري: بعد كل جملة بنقفل السماع ونفتحه من جديد.
  /// لازم، لأن المنصة بتبعت نتيجة نهائية واحدة لكل listen وبعدها بتسكت.
  void _restartListen() {
    if (_noEngine) return;
    _rel?.cancel();
    _rel = Timer(const Duration(milliseconds: 300), () async {
      _rel = null;
      if (!mounted || _noEngine) return;
      if (_listening) await _stop(ask: false);
      if (!mounted) return;
      _start();
    });
  }

  /// (265) بعد الجملة، بنفتح نافذة الصوت تاني بعد لحظة قصيرة. اللحظة دي
  /// عشان نافذة النظام تكون قفلت خلاص على الجهاز قبل ما نطلبها من جديد.
  void _listenAgain() {
    _rel?.cancel();
    if (!mounted || !_noEngine) return;
    _rel = Timer(const Duration(milliseconds: 400), () {
      _rel = null;
      if (!mounted || _dlgBusy) return;
      _dialog();
    });
  }

  /// (265) موجات نافذة النظام. بتتحرك طول ما النافذة مفتوحة وبتقف أول ما
  /// تتقفل. مستويات الصوت مش بترجع من النافذة، فالحركة دي مؤشر سماع مش قياس.
  void _waveIdle(bool on) {
    if (on) {
      if (_wvTick != null) return;
      _wvPhase = 0;
      _wave.value = List<double>.filled(_slots, 0);
      _wvTick = Timer.periodic(const Duration(milliseconds: 60), (_) {
        _wvPhase++;
        final v = 0.34 +
            0.26 * math.sin(_wvPhase / 3.4) +
            0.13 * math.sin(_wvPhase / 1.27);
        _wave.value =
            (List<double>.of(_wave.value)..removeAt(0)..add(v.clamp(0.0, 1.0)));
      });
    } else {
      _wvTick?.cancel();
      _wvTick = null;
      _wave.value = List<double>.filled(_slots, 0);
    }
  }

  /// (262) نافذة الصوت بتاعة النظام. الجملة اللي بترجع بتمشي في نفس التحليل
  /// والعرض والحفظ بتوع التسجيل العادي.
  Future<void> _dialog() async {
    if (_dlgBusy || !mounted) return;
    final a = AppScope.of(context);
    final t = a.tr.t;
    final lang = ref.read(appProvider).settings.lang;
    _dlgBusy = true;
    _waveIdle(true);
    if (mounted) setState(() {});
    if (_err.isNotEmpty) setState(() => _err = '');
    try {
      final txt = await VoiceIntent.recognize(
          lang: speechLocale(lang), prompt: t('voice_dialog_prompt'));
      if (!mounted || txt == null) return;
      // (263) «لأ / خلاص / كفاية» بتقفل الحكاية.
      // (264) وبتكتب كل اللي اتجمع في الجلسة، والتوست بيقول العدد.
      // (266) «خلاص» بتأكد، و«لأ» بتوقف من غير ما تكتب حاجة.
      // (355) نفس فلو الشيت: بنسأل قبل الحفظ، والمايك بيفضل سامع.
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
      }
      setState(() {
        _heard = true;
        // (263) نافذة النظام بتمشي في الخيط زي التسجيل جوه التطبيق: فقاعته
        // بكلامه ومعاها سطر العملية، ورد التطبيق بيأكد ويسأل «حاجة كمان؟».
        if (_noEngine) {
          _live = '';
          _commitDialogWords(txt);
        } else if (_threadMode) {
          _live = '';
          _commitWords(txt);
        } else {
          _tc.text = txt;
          _lastWords = txt;
          _reparse();
          _asking = true;
        }
      });
      if (!_noEngine && !_threadMode) _revealAll();
      // (265) جملة عدت: نرجع نسمع لوحدنا. القفلة بتحصل لما هو يقفل نافذة
      // الصوت من غير كلام (بترجع null) أو يقول «لأ» أو يحفظ أو يلغي.
      if (_noEngine) _listenAgain();
    } on PlatformException catch (e) {
      debugPrint('voice dialog failed: $e');
      if (mounted) {
        setState(() {
          _err = e.code == 'no_activity' ? t('voice_no_dialog') : t('voice_unavailable');
          _diag = 'dialog: ${e.code}';
        });
      }
    } on MissingPluginException catch (e) {
      debugPrint('voice dialog bridge missing: $e');
      if (mounted) {
        setState(() {
          _err = t('voice_unavailable');
          _diag = 'dialog: bridge-missing';
        });
      }
    } finally {
      _dlgBusy = false;
      _waveIdle(false);
      if (mounted) setState(() {});
    }
  }

  Future<void> _stop({required bool ask}) async {
    if (!_listening) return;
    _listening = false;
    _tick?.cancel();
    _tick = null;
    _sw.stop();
    _wave.value = List<double>.filled(_slots, 0);
    _drain.value = 0;
    _left.value = 0;
    try {
      await _stt.stop();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _asking = ask);
    _revealAll();
  }

  Future<void> _cancel() async {
    // (264) إلغاء = الجلسة كلها بتترمي، مفيش أي حاجة بتتكتب.
    _pending.clear();
    _revOn.clear();
    _reviewOn = false;
    _pause?.cancel();
    _pause = null;
    _rel?.cancel();
    _rel = null;
    _tick?.cancel();
    _tick = null;
    try {
      await _stt.cancel();
    } catch (_) {}
    if (mounted) Navigator.pop(context);
  }

  void _onSaveWord() {
    if (_asking && _res != null) {
      _save();
      return;
    }
    if (_threadMode) {
      // (264) «حفظ» بيكتب كل اللي اتجمع في الجلسة، بالترتيب.
      // (265) ولو مفيش حاجة اتجمعت، بيقفل بهدوء من غير توست.
      // (266) وبيحفظ اللي معلّم عليه في المراجعة بس.
      _closeByWord('خلاص');
      return;
    }
    if (_listening) {
      _stop(ask: true);
      return;
    }
    _start();
  }

  // ---------------------------------------------------------------- التحليل

  void _reparse() {
    final d = ref.read(appProvider);
    // (274) تصحيح بالكلام بيعدّل النتيجة الحالية وبيتعلّم فورًا
    final corr = parseCorrection(_tc.text, d.wallets);
    if (corr != null && _res != null) {
      _applyCorrection(corr.$1, corr.$2);
      return;
    }
    // (274) الحوار بيشتغل على نفس النص: يا بيحل، يا بيسأل سؤال واحد
    final turn = dialogue(_tc.text, d.wallets, d.settings.lang,
        VoicePatterns.of(d));
    _turn = turn;
    _res = turn.result ??
        parseVoice(_tc.text, d.wallets, d.settings.lang,
            learned: _asMap(d.rest['vlearn']),
            learnedW: _asMap(d.rest['vlearnW']));
    // اللي اتعبّى من نمط متعلّم بيتعرض في كارت المراجعة (مش بيتخبّى)
    _wOverride = turn.wallet;
    _walManual = false;
    _scheduleReveal();
  }

  /// تصحيح المستخدم: بيتطبّق على النتيجة الحالية، وبيتسجل بوزن تصحيح
  /// (3 أضعاف القبول الصامت) عشان الاقتراح الجاي يتغيّر على طول.
  void _applyCorrection(String slot, String id) {
    final d = ref.read(appProvider);
    final n = ref.read(appProvider.notifier);
    final r = _res;
    if (r == null) return;
    var pat = VoicePatterns.of(d);
    if (slot == 'tw') {
      // القديم بيتنسي نصه والجديد بياخد وزن تصحيح
      final old = pat.transferWallet.top ?? _res?.w;
      pat = pat.correct('tw', old, id);
      setState(() {
        _wOverride = id;
        _walManual = true;
        _tc.clear();
      });
    } else if (slot == 'pc') {
      pat = pat.correctCat(r.items.first.note, r.items.first.cat, id);
      final items = [...r.items];
      items[0] = items[0].copyWith(cat: id, manual: true);
      setState(() {
        _res = VoiceResult(items, r.w, r.dOff);
        _tc.clear();
      });
    }
    n.setRest(VoicePatterns.key, pat.toMap());
  }

  /// إجابة على السؤال الواحد: بنحل تاني بالإجابة، وبنحفظ النمط عشان المرة
  /// الجاية ما نسألش.
  void _answer(String slot, String id) {
    final d = ref.read(appProvider);
    final n = ref.read(appProvider.notifier);
    final pat = VoicePatterns.of(d);
    final turn = dialogue(_tc.text, d.wallets, d.settings.lang, pat,
        answerSlot: slot, answerId: id);
    // (274) بنتعلّم من الإجابة نفسها: عدّاد واحد، مش قيمة أخيرة
    VoicePatterns next = pat;
    if (slot == 'transfer_target' && id == 'person') {
      next = pat.bumpNested('pp', 'person', 'person');
    } else if (slot == 'transfer_target') {
      next = pat.bump('tw', id);
    } else if (slot == 'sold_or_sent') {
      next = pat.bump('sold', id == 'sold' ? 'income' : 'expense');
    }
    n.setRest(VoicePatterns.key, next.toMap());
    setState(() {
      _turn = turn;
      if (turn.result != null) _res = turn.result;
      if (turn.wallet != null) _wOverride = turn.wallet;
      _shown = turn.result?.items.length ?? _shown;
    });
  }

  /// (274) سطر صغير: القيمة دي جت من عادة متعلّمة، ومكانها في كارت المراجعة
  /// عشان يغيّرها لو غلط. مش مخبّية.
  Widget _filledRow(AppScope a) {
    final t = a.tr.t;
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x6),
      child: Text(t('voice_filled'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
    );
  }

  /// شريط السؤال: سطر واحد + شرائح الإجابة. سؤال واحد بس في المرة.
  Widget _askRow(AppScope a) {
    final t = a.tr.t;
    final p = a.pal;
    final ask = _turn!.ask!;
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x8, bottom: Sp.x4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t(ask.questionKey),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: Fs.p14_5, fontWeight: FontWeight.w700, color: p.text)),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in ask.chips)
              GestureDetector(
                onTap: () => _answer(ask.slot, c.$1),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x8),
                  decoration: BoxDecoration(
                      color: a.acc[0].withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(Rd.xl)),
                  child: Text(
                      c.$2.startsWith('voice_') ? t(c.$2) : c.$2,
                      style: TextStyle(
                          fontSize: Fs.bodyS,
                          fontWeight: FontWeight.w700,
                          color: a.acc[0])),
                ),
              ),
          ],
        ),
      ]),
    );
  }

  void _scheduleReveal() {
    final n = _res?.items.length ?? 0;
    if (_shown >= n) return;
    _reveal?.cancel();
    _reveal = Timer(const Duration(milliseconds: 320), () {
      if (!mounted) return;
      setState(() => _shown = math.min(_shown + 1, _res?.items.length ?? 0));
      _scheduleReveal();
    });
  }

  void _revealAll() {
    _reveal?.cancel();
    final n = _res?.items.length ?? 0;
    if (_shown != n) setState(() => _shown = n);
  }

  void _removeAt(int i) {
    final r = _res;
    if (r == null) return;
    setState(() {
      _res = VoiceResult([...r.items]..removeAt(i), r.w, r.dOff);
      if (_shown > _res!.items.length) _shown = _res!.items.length;
    });
  }

  void _editItem(int i) {
    final r = _res;
    if (r == null) return;
    final it = r.items[i];
    if (it.type == 'loan' || it.type == 'borrow') return;
    showAppSheet(
      context,
      _ItemEdit(
        item: it,
        onApply: (type, cat) {
          final items = [...r.items];
          items[i] = it.copyWith(type: type, cat: cat, manual: true);
          setState(() => _res = VoiceResult(items, r.w, r.dOff));
        },
      ),
    );
  }

  void _editNum(int i) {
    final r = _res;
    if (r == null) return;
    final it = r.items[i];
    final d = ref.read(appProvider);
    showAppSheet(
      context,
      _NumEdit(
        amt: it.amt,
        cur: d.settings.cur,
        wallets: d.wallets,
        wallet: _wOverride ?? r.w,
        onApply: (amt, w) {
          final items = [...r.items];
          items[i] = VoiceItem(it.type, it.cat, amt, it.note,
              needsPerson: it.needsPerson, manual: it.manual);
          setState(() {
            _res = VoiceResult(items, w ?? r.w, r.dOff);
            if (w != null) _wOverride = w;
            _walManual = w != null;
          });
        },
      ),
      compact: true,
    );
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final r = _res;
    if (r == null || r.items.isEmpty) return;
    final d = ref.read(appProvider);
    if (r.items.any((x) => x.needsPerson)) {
      // (416) الحفظ ما حصلش: أليرت بيقول الناقص، مش توست بيختفي.
      final pal = AppScope.of(context).pal;
      showIosAlert<void>(
        context,
        title: Text(t('voice_need_person'), style: TextStyle(color: pal.text)),
        content: const SizedBox.shrink(),
        actions: [IosAlertAction(t('ok'), null, bold: true)],
      );
      return;
    }
    _commitItems(r);
    // (411) نفس هابتيك الحفظ الناجح.
    HapticFeedback.lightImpact();
    String? warn;
    for (final x in r.items) {
      warn ??= budgetWarning(ref.read(appProvider), a.tr, x.type, x.cat);
    }
    // (417) تحذير الميزانية فلوس: أليرت، مش رسالة بتختفي.
    if (warn != null) {
      showFailureAlert(context,
          title: warn, message: warn, actionLabel: t('ok'), onAction: () {});
    }
    // أول حفظ: الشيت بيكمل محادثة باللي اتسجل (٢٤٩).
    setState(() {
      _thread.add(_Msg.words(_lastWords.isNotEmpty ? _lastWords : _tc.text.trim()));
      _thread.add(_Msg.reply(_replyText(r.items, d.settings.cur), r.items,
          sub: _replySub(r)));
      _res = null;
      _shown = 0;
      _asking = false;
      _tc.clear();
      _lastWords = '';
      _live = '';
    });
    if (!_noEngine) _start();
  }

  /// خلص: بيقفل الشيت (كل حاجة اتسجلت في الخيط أصلًا).
  void _finish() {
    _rel?.cancel();
    _rel = null;
    _tick?.cancel();
    _tick = null;
    try {
      _stt.cancel();
    } catch (_) {}
    // (415) التشخيص كان بيتحط في نص التوست؛ بقى في اللوج.
    debugPrint('voice finish: spoke=$_spoke ttsWhy=$_ttsWhy');
    Navigator.pop(context);
    // (415) مفيش تأكيد حفظ: الشيت بيقفل والمعاملة بتبان في السجل.
  }

  // (265) ونافذة النظام هي المتاحة، الشكل بيبقى المحادثة من أول لحظة:
  // يقدر يبدأ بالكتابة أو بالكلام، والرد واحد في الحالتين.
  bool get _threadMode => _noEngine || _thread.isNotEmpty;

  /// رد التطبيق بالكلام: بيسمّي المبلغ والتصنيف اللي اتسجلوا.
  String _replyText(List<VoiceItem> items, String cur,
      {String key = 'voice_reply'}) {
    final t = AppScope.of(context).tr.t;
    final parts = <String>[
      for (final it in items)
        '${fmtNum(it.amt)} $cur ${it.note.isNotEmpty ? it.note : catLabel(it.cat)}'
    ];
    final joined = parts.length == 1
        ? parts.first
        : '${parts.sublist(0, parts.length - 1).join('، ')} و${parts.last}';
    return t(key).replaceFirst('{x}', joined);
  }

  /// سطر الرد التاني: اليوم · المحفظة.
  String _replySub(VoiceResult r) {
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    final day = r.dOff == 0
        ? t('today')
        : (r.dOff == -1 ? t('yesterday') : '');
    final wid = _wOverride ?? r.w ?? d.rest['lastW']?.toString();
    var wn = '';
    if (wid != null) {
      for (final x in d.wallets) {
        if (x.id == wid) wn = walletLabel(x.name);
      }
    }
    return [if (day.isNotEmpty) day, if (wn.isNotEmpty) wn].join(' · ');
  }

  /// جملة جديدة في الخيط: فقاعته، ورد التطبيق، والتسجيل لو اتفهمت.
  /// (265) وبقت زي نافذة النظام بالظبط: بتتجمع في _pending ومبتتكتبش غير
  /// لما الجلسة تخلص بحفظ أو كلمة قفل، و«لأ» بتقفل من هنا كمان.
  void _commitWords(String txt) {
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    // (355) إحنا سألنا «تحب تحفظ دي؟» — الرد هنا بيفصل.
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
    }
    final res = parseVoice(txt, d.wallets, d.settings.lang,
        learned: _asMap(d.rest['vlearn']), learnedW: _asMap(d.rest['vlearnW']));
    if (res == null || res.items.isEmpty || res.items.any((x) => x.needsPerson)) {
      _thread.add(_Msg.words(txt));
      _thread.add(_Msg.reply(t('voice_not_entry'), const <VoiceItem>[]));
      _lastWords = '';
      _armReview();
      _scrollToLatest();
      return;
    }
    // (266) مفيش رد بعد كل جملة: فقاعته ومعاها سطر العملية، والمراجعة بتيجي
    // على السكتة. «تمام، ضفت … حاجة كمان؟» كان هو المقاطعة نفسها.
    _thread.add(_Msg.words(txt, items: res.items));
    _pending.add(res);
    _revOn.addAll(List<bool>.filled(res.items.length, true));
    _lastWords = '';
    _armReview();
    _scrollToLatest();
    _awaitSave = false; // (355) سطر جديد = السؤال القديم اتلغي
    _sayThenListen(_okLine(res.items));
  }

  /// (263) جملة من نافذة النظام: فقاعته ومعاها سطر العملية اللي اتفهم،
  /// ورد التطبيق بيأكد اللي اتفهم ويسأل «حاجة كمان؟».
  /// (264) العملية بتتجمع في _pending ومش بتتكتب في السجل دلوقتي: الكتابة
  /// بتحصل مرة واحدة لما الجلسة تخلص بحفظ أو «لأ».
  void _commitDialogWords(String txt) {
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    final res = parseVoice(txt, d.wallets, d.settings.lang,
        learned: _asMap(d.rest['vlearn']), learnedW: _asMap(d.rest['vlearnW']));
    if (res == null || res.items.isEmpty || res.items.any((x) => x.needsPerson)) {
      // (265) جملة مش عملية: بنقول اللي فاتنا وبنكمل سماع، مش بنقفل الجلسة.
      _thread.add(_Msg.words(txt));
      _thread.add(_Msg.reply(t('voice_not_entry'), const <VoiceItem>[]));
      _lastWords = '';
      _armReview();
      _scrollToLatest();
      return;
    }
    // (266) مفيش رد بعد كل جملة: فقاعته ومعاها سطر العملية، والمراجعة بتيجي
    // على السكتة. «تمام، ضفت … حاجة كمان؟» كان هو المقاطعة نفسها.
    _thread.add(_Msg.words(txt, items: res.items));
    _pending.add(res);
    _revOn.addAll(List<bool>.filled(res.items.length, true));
    _lastWords = '';
    _armReview();
    _scrollToLatest();
    _awaitSave = false; // (355) سطر جديد = السؤال القديم اتلغي
    _sayThenListen(_okLine(res.items));
  }

  /// (263) «لأ» بأشكالها: لأ / لا / لاء / خلاص / كفاية / كافي / بس،
  /// وكمان no / nope / done / stop / enough. بنشيل التشكيل والتطويل
  /// ونوحّد الألف والهمزة والتاء المربوطة والياء، وبعدين نقارن كلمة بكلمة:
  /// الجملة كلها لازم تكون كلمة أو اتنين عشان ما نبلعش عملية زي «لا قهوة ٢٥».
  static const Set<String> _kNoWords = <String>{'لا', 'لأ', 'لاء', 'no', 'nope'};

  /// (266) «خلاص» بتأكد اللي معلّم عليه. «لأ» بتوقف من غير كتابة.
  static const Set<String> _kDoneWords = <String>{
    'خلاص', 'كفايه', 'كافي', 'بس', 'done', 'stop', 'enough',
  };

  bool _isDone(String txt) => _isClose(txt, _kDoneWords);

  bool _isNo(String txt) => _isClose(txt, _kNoWords);

  bool _isClose(String txt, Set<String> words) {
    final s = txt
        .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[^\w\u0600-\u06FF\s]'), ' ')
        .toLowerCase()
        .trim();
    if (s.isEmpty) return false;
    final w = s.split(RegExp(r'\s+'));
    if (w.length > 2) return false;
    return w.any(words.contains);
  }

  bool _closes(String txt) => _isNo(txt) || _isDone(txt);

  /// (266) قفلة بالكلام: «لأ» بترمي الجلسة، «خلاص» بتحفظ اللي معلّم عليه.
  void _closeByWord(String txt) {
    if (_isNo(txt) && !_isDone(txt)) {
      _cancel();
      return;
    }
    final before = _savedTotal;
    _commitPending();
    if (_savedTotal == before) {
      _cancel();
      return;
    }
    _finish();
  }

  /// تسجيل دفعة في التطبيق + تعلّم من التعديلات.
  /// (264) جلسة نافذة النظام: كل جملة بتتحلل وبتتجمع هنا في الشيت بس،
  /// ومفيش حاجة بتتكتب في السجل غير لما الجلسة تخلص بحفظ أو «لأ».
  /// «إلغاء» بيرمي اللي اتجمع كله.
  final List<VoiceResult> _pending = <VoiceResult>[];

  /// (266) علامة لكل سطر في المراجعة (متسجل افتراضيًا)، وكارت المراجعة
  /// بيظهر على السكتة الحقيقية بس، وبيتنحى أول ما يتكلم تاني.
  final List<bool> _revOn = <bool>[];
  bool _reviewOn = false;
  Timer? _pause;

  /// (266) سكتة حقيقية = ٢٫٥ ثانية من غير كلام. بعدها الكارت بيظهر، ولو كمّل
  /// كلام بيتنحى ويرجع تاني على السكتة اللي بعدها.
  void _armReview() {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 2500), () {
      _pause = null;
      if (!mounted || _pending.isEmpty || _reviewOn) return;
      setState(() => _reviewOn = true);
      _scrollToLatest();
    });
  }

  void _confirmReview() {
    if (_pending.isEmpty) return;
    final before = _savedTotal;
    setState(_commitPending);
    if (_savedTotal == before) return;
    _finish();
  }

  /// بيكتب اللي معلّم عليه بس، بالترتيب. اللي اتشال علامته بيترمي.
  void _commitPending() {
    if (_pending.isEmpty) return;
    final seed = DateTime.now().millisecondsSinceEpoch;
    var offset = 0;
    var k = 0;
    for (final r in _pending) {
      final keep = <VoiceItem>[];
      for (final it in r.items) {
        if (k >= _revOn.length || _revOn[k]) keep.add(it);
        k++;
      }
      if (keep.isEmpty) continue;
      _commitItems(VoiceResult(keep, r.w, r.dOff), seed: seed, offset: offset);
      offset += keep.length;
    }
    _pending.clear();
    _revOn.clear();
    _reviewOn = false;
    _pause?.cancel();
    _pause = null;
  }

  // (264) seed/offset عشان جلسة نافذة النظام تتكتب كلها مرة واحدة من غير
  // ما الأيديهات تتكرر لو العمليات اتكتبت في نفس الميلي ثانية.
  void _commitItems(VoiceResult r, {int? seed, int offset = 0}) {
    final d = ref.read(appProvider);
    final n = ref.read(appProvider.notifier);
    final last = d.rest['lastW'];
    final w = _wOverride ??
        r.w ??
        (d.wallets.any((x) => x.id == last)
            ? '$last'
            : (d.wallets.isEmpty ? null : d.wallets.first.id));
    final day = DateTime.now().add(Duration(days: r.dOff));
    final base = seed ?? DateTime.now().millisecondsSinceEpoch;
    final txs = <Tx>[
      for (var i = 0; i < r.items.length; i++)
        Tx(
          id: '${base}v${offset + i}',
          type: r.items[i].type,
          cat: r.items[i].cat,
          amt: r.items[i].amt,
          note: r.items[i].note,
          date: isoDay(day),
          t: base + offset + i,
          w: w,
        ),
    ];
    n.addTxs(txs);
    _savedTotal += txs.length;
    // (296) الرد بالصوت: بعد الحفظ بس، ولو المفتاح شغال والصوت متاح.
    _saySaved(r.items, d);
    if (w != null) n.setRest('lastW', w);
    final vl = _asMap(d.rest['vlearn']) ?? <String, dynamic>{};
    final vw = _asMap(d.rest['vlearnW']) ?? <String, dynamic>{};
    var learnedAny = false, learnedWal = false;
    for (final it in r.items) {
      if (it.type == 'loan' || it.type == 'borrow') continue;
      for (final word in learnableWords(it.note)) {
        if (it.manual) {
          vl[word] = {'cat': it.cat, 'type': it.type};
          learnedAny = true;
        }
        if (_walManual && w != null) {
          vw[word] = w;
          learnedWal = true;
        }
      }
    }
    // (274) عدّادات الوعي: محفظة التحويل، محفظة المصروف، التاجر->البند
    final pat2 = learnCommit(VoicePatterns.of(d), r, w,
        walletCorrected: _walManual,
        catCorrected: r.items.any((it) => it.manual));
    n.setRest(VoicePatterns.key, pat2.toMap());
    if (learnedAny) n.setRest('vlearn', vl);
    if (learnedWal) n.setRest('vlearnW', vw);
  }

  /// الرأس: إلغاء / حفظ + العنوان + الساعة. نفس الحاجة في الشكلين.
  /// (266) كارت المراجعة: سطر لكل عملية اتجمعت، بعلامة، وزرار واحد بيحفظ
  /// اللي معلّم عليه بس.
  Widget _reviewCard(String Function(String) t, Pal p, String cur) {
    final a = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rows = <(int, int)>[
      for (var r = 0; r < _pending.length; r++)
        for (var i = 0; i < _pending[r].items.length; i++) (r, i)
    ];
    final picked = _revOn.where((e) => e).length;
    return Container(
      margin: const EdgeInsets.only(top: Sp.x10),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: dark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(t('voice_review'),
                  style: TextStyle(
                      fontSize: Fs.p14_5,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              const Spacer(),
              Text(t('voice_found').replaceFirst('{n}', d2a(rows.length)),
                  style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
            ],
          ),
          const SizedBox(height: 4),
          for (var k = 0; k < rows.length; k++)
            _reviewRow(k, rows[k].$1, rows[k].$2, p, cur),
          const SizedBox(height: 2),
          Text(t('voice_review_hint'),
              style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: picked == 0 ? null : _confirmReview,
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    picked == 0 ? a.acc[0].withValues(alpha: .35) : a.acc[0],
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('voice_save').replaceFirst('{n}', d2a(picked)),
                  style: const TextStyle(
                      fontSize: Fs.p15_5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  /// سطر في المراجعة: علامة، التصنيف، الاسم/الملاحظة، والمبلغ.
  Widget _reviewRow(int k, int r, int i, Pal p, String cur) {
    final a = AppScope.of(context);
    final it = _pending[r].items[i];
    final on = k >= _revOn.length || _revOn[k];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() {
        if (k < _revOn.length) _revOn[k] = !_revOn[k];
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Sp.x6),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? a.acc[0] : Colors.transparent,
                borderRadius: BorderRadius.circular(Rd.xs),
                border: Border.all(color: on ? a.acc[0] : p.line, width: 1.4),
              ),
              child: on
                  ? const Icon(CupertinoIcons.checkmark,
                      size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 9),
            Icon(catGlyph(it.cat) ?? CupertinoIcons.tag_fill, size: Fs.p12_5, color: Colors.white),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                it.note.isEmpty ? catLabel(it.cat) : it.note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: Fs.p13_5,
                    color: on ? p.text : p.mut,
                    decoration: on ? null : TextDecoration.lineThrough),
              ),
            ),
            const SizedBox(width: 8),
            Text(amtText(it.amt, cur),
                style: TextStyle(
                    fontSize: Fs.sub,
                    fontWeight: FontWeight.w700,
                    color: on ? p.text : p.mut)),
          ],
        ),
      ),
    );
  }

  /// (430) زرار الشريط: مساحة لمس 48×48 والدايرة المرسومة جوّاها. المساحة
  /// هي اللي بتخلّي الزرار في طرف الشريط، والقص على الموجة هو اللي بيمنع
  /// أي عمود إنه يرسم فوقه.
  Widget _recBtn({
    required VoidCallback onTap,
    required Color fill,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: 48,
      height: 48,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
            child: Icon(icon, size: 17, color: color),
          ),
        ),
      ),
    );
  }

  Widget _head(String Function(String) t, Pal p, {bool actions = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // (430) شريط التسجيل عنده ✕ و✓ في الطرفين، فالهيدر بيسيب دوره هنا:
        // كان فيه زوجين لنفس الوظيفتين على شاشة واحدة.
        if (actions) Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _cancel,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.x6, horizontal: Sp.x2),
                child: Text(t('cancel'),
                    style: const TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: kVoiceCancel)),
              ),
            ),
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _onSaveWord,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.x6, horizontal: Sp.x2),
                child: Text(t('save'),
                    style: const TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: kVoiceSave)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(t('voice_heading'),
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: Fs.p19, fontWeight: FontWeight.w800, color: p.text)),
        const SizedBox(height: 2),
        Text(_hm(DateTime.now()),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
      ],
    );
  }

  /// (٢٤٩) الشكل التاني: الخيط. كلامه يمين، ورد التطبيق شمال، والشريط الرفيع
  /// تحت التلميح، وشريط إدخال رفيع فيه المايك.
  Widget _threadView() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final sw = MediaQuery.of(context).size.width;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final live = _live.trim();
    final unclear = _listening && _heard && _quiet > 1.2;
    // (263) ونافذة النظام شغالة، التلميح بيقول دوس على المايك (مفيش تسجيل مباشر).
    final field = _dlgBusy
        ? t('voice_live')
        : (!_listening
            ? (_noEngine ? t('voice_dialog_hint') : t('voice_live'))
            : (unclear ? t('voice_unclear') : t('voice_live')));
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _head(t, p),
        const SizedBox(height: 10),
        for (final m in _thread) _Bubble(m: m, p: p, cur: cur),
        if (live.isNotEmpty) ...[
          _Bubble(m: _Msg.words(live), p: p, cur: cur),
          const _Dots(),
        ],
        if (_reviewOn && _pending.isNotEmpty) _reviewCard(t, p, cur),
        // (263) نافذة النظام: التلميح مكتوب في الشريط اللي تحت، فمش بنكرره هنا.
        if (_err.isNotEmpty || !_noEngine) ...[
        const SizedBox(height: 12),
        Text(_err.isNotEmpty ? _err : t('voice_hint_live'),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: Fs.sub, height: 1.3, color: _err.isNotEmpty ? Sem.exp : p.mut)),
        ],
        if (kVoiceDiag && _err.isNotEmpty && _diag.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Sp.x2, bottom: Sp.x2),
            child: Text(_diag,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: Fs.p10_5, height: 1.25, color: p.mut)),
          ),
        const SizedBox(height: 6),
        if (!_noEngine || _dlgBusy) ...[
        SizedBox(
          height: 22,
          child: OverflowBox(
            maxWidth: sw,
            minWidth: sw,
            child: SizedBox(
              width: sw,
              height: 22,
              child: ValueListenableBuilder<List<double>>(
                valueListenable: _wave,
                builder: (c, lv, __) => CustomPaint(
                  size: Size(sw, 22),
                  painter: VoiceWavePainter(lv, a.acc[0], slim: true),
                ),
              ),
            ),
          ),
        ),
        // خط التصريف: بيبين إن الصمت بدأ يعدّ (٥ ثواني وبيسأل).
        LayoutBuilder(
          builder: (c, cs) => ValueListenableBuilder<double>(
            valueListenable: _drain,
            builder: (c, v, __) => Stack(
              children: [
                Container(height: 2, width: cs.maxWidth, color: p.line),
                Container(
                    height: 2,
                    width: cs.maxWidth * v.toDouble(),
                    color: a.acc[0].withValues(alpha: .55)),
              ],
            ),
          ),
        ),
        ],
        const SizedBox(height: 10),
        Container(
          height: 46,
          padding: const EdgeInsetsDirectional.only(start: 6, end: 6),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
                color: dark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA)),
          ),
          child: Row(
            children: [
              Expanded(
                // (265) ونافذة النظام شغالة، الشريط بيبقى كتابة: يقدر يكتب
                // الجملة بدل ما يقولها، وترد عليه نفس الرد بالظبط.
                child: (_noEngine && !_dlgBusy)
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10),
                        child: TextField(
                          controller: _tc,
                          textInputAction: TextInputAction.done,
                          onSubmitted: _commitTyped,
                          style: TextStyle(fontSize: Fs.p14_5, color: p.text),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: Sp.x8),
                            hintText: t('voice_type_hint'),
                            hintStyle: TextStyle(fontSize: Fs.p13_5, color: p.mut),
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10),
                        child: Text(field,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                                fontSize: Fs.p14_5, color: unclear ? p.mut : p.text)),
                      ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                // (265) ونافذة النظام هي اللي بتشتغل، المايك بيفتحها. قبل كده
                // كان بينادي التسجيل الجوهري اللي مش موجود، فمكانش بيعمل حاجة.
                onTap: _noEngine
                    ? _dialog
                    : () {
                        if (_listening) {
                          _stop(ask: false);
                        } else {
                          _start();
                        }
                      },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration:
                      BoxDecoration(color: a.acc[0], shape: BoxShape.circle),
                  child:
                      const Icon(CupertinoIcons.mic, size: 19, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ الشكل

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final r = _res;
    final items = r?.items ?? const <VoiceItem>[];
    final shown = math.min(_shown, items.length);
    final curW = _wOverride ?? r?.w;
    String? wname;
    if (curW != null) {
      for (final w in d.wallets) {
        if (w.id == curW) wname = walletLabel(w.name);
      }
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? const Color(0xFF2C2C2E) : Colors.white;

    if (_threadMode) return _threadView();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _head(t, p, actions: _noEngine),
        const SizedBox(height: 8),
        if (!_asking && _turn?.ask != null) _askRow(a),
        if (!_asking && _turn?.ask == null && _turn?.filledFrom != null)
          _filledRow(a),
        if (_asking)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Text(items.isEmpty ? t('voice_none') : t('voice_ask_save'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: Fs.p16_5, fontWeight: FontWeight.w800, color: p.text)),
          )
        else
          TextField(
            controller: _tc,
            minLines: 1,
            maxLines: 2,
            textAlign: TextAlign.center,
            onChanged: (_) => setState(_reparse),
            style: TextStyle(fontSize: Fs.p15_5, color: p.text),
            decoration: InputDecoration(
              isDense: true,
              hintText: _err.isNotEmpty
                  ? _err
                  : (_noEngine ? t('voice_dialog_hint') : t('voice_hint_live')),
              hintStyle: TextStyle(
                  fontSize: Fs.sub,
                  color: _err.isNotEmpty ? Sem.exp : p.mut),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 7),
            ),
          ),
        if (kVoiceDiag && _err.isNotEmpty && _diag.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Sp.x2, bottom: Sp.x2),
            child: Text(_diag,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: Fs.p10_5, height: 1.25, color: p.mut)),
          ),
        const SizedBox(height: 6),
        if (_noEngine) ...[
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _dialog,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: a.acc[0], shape: BoxShape.circle),
                child: const Icon(CupertinoIcons.mic, size: 30, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 18),
        ] else ...[
        // (427) شريط التسجيل بقى شريط واحد زي اللي اتختار: إلغاء بالأحمر
        // في طرف، الموجة الحقيقية والوقت في النص، وحفظ بالأزرق في الطرف
        // التاني. نفس الأزرار اللي كانت شغالة (_cancel و_finish): الشكل
        // اتغيّر، الوظيفة لأ.
        // (430) ثلاث حاجات في الفيديو: الموجة كانت 120 عمود في Row من غير
        // قص فبتطلع بره الشريط وتغطّي زرار الإلغاء؛ والإلغاء كان دايرة 32
        // وسط الموجة مش زرار في الطرف؛ والموجة مالهاش حشو متساوي. دلوقتي
        // الشريط: [✕ 48] [حشو] [موجة مقصوصة جوه صندوقها] [الوقت] [حشو] [✓ 48].
        Container(
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: Sp.x14),
          padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              _recBtn(
                onTap: _cancel,
                fill: const Color(0xFFFF3B30).withValues(alpha: .14),
                icon: CupertinoIcons.xmark,
                color: const Color(0xFFFF3B30),
              ),
              const SizedBox(width: Sp.x6),
              // الموجة: صندوق بعرض اللي فاضل، مقصوص، عدد الأعمدة محسوب من
              // العرض عشان ما يفيضش أبدًا.
              Expanded(
                child: ClipRect(
                  child: SizedBox(
                    height: 34,
                    child: ValueListenableBuilder<List<double>>(
                      valueListenable: _wave,
                      builder: (c, lv, __) => LayoutBuilder(
                        builder: (c, cs) {
                          const slot = 5.5;
                          final n = math.max(1, (cs.maxWidth / slot).floor());
                          final from = math.max(0, lv.length - n);
                          return Row(
                            children: [
                              for (var i = from; i < lv.length; i++)
                                Container(
                                  width: 2.5,
                                  height: 6 + (lv[i].clamp(0.0, 1.0) * 22),
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 1.5),
                                  decoration: BoxDecoration(
                                    color: a.acc[0],
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Sp.x6),
              ValueListenableBuilder<String>(
                valueListenable: _clock,
                builder: (c, str, __) => Text(str,
                    style: TextStyle(
                        fontSize: Fs.small,
                        fontWeight: FontWeight.w700,
                        color: p.mut,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              ValueListenableBuilder<int>(
                valueListenable: _left,
                builder: (c, v, __) => v > 0
                    ? Text(' · ${d2a(v)}',
                        style: TextStyle(fontSize: Fs.small, color: p.mut))
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: Sp.x6),
              _recBtn(
                onTap: _finish,
                fill: a.acc[0],
                icon: CupertinoIcons.checkmark,
                color: Colors.white,
              ),
            ],
          ),
        ),
        ],
        if (shown > 0) ...[
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(Rd.l),
              // (402) مفيش حد حوالين الكارت.
            ),
            child: Column(
              children: [
                for (var i = 0; i < shown; i++) ...[
                  if (i > 0)
                    Divider(
                        height: .6,
                        thickness: .6,
                        indent: 56,
                        color: kSepLine),
                  _RowIn(
                    key: ValueKey('vr$i'),
                    child: _itemRow(i, items[i], cur, wname),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (_asking && items.isNotEmpty)
          const SizedBox(height: 6),
      ],
    );
  }

  Widget _itemRow(int i, VoiceItem it, String cur, String? wname) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final bad = it.needsPerson;
    final sub = <String>[
      t('type_${it.type}'),
      catLabel(it.cat),
      if (wname != null) wname,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x10, Sp.x12, Sp.x10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0].withValues(alpha: .13),
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Icon(catGlyph(it.cat) ?? CupertinoIcons.tag_fill, size: Fs.title, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        bad
                            ? t('voice_need_person')
                            : (it.note.isNotEmpty ? it.note : catLabel(it.cat)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.p15_5,
                            fontWeight: FontWeight.w700,
                            color: bad ? Sem.exp : p.text),
                      ),
                    ),
                    if (_asking) ...[
                      const SizedBox(width: 4),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _editItem(i),
                        child: Padding(
                          padding: const EdgeInsets.all(Sp.x3),
                          child: Icon(CupertinoIcons.pencil,
                              size: 14, color: p.mut),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (_asking)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _editNum(i),
              child: Padding(
                padding: const EdgeInsets.all(Sp.x3),
                child: Icon(CupertinoIcons.slider_horizontal_3, size: 15, color: p.mut),
              ),
            ),
          const SizedBox(width: 6),
          Text(
            '${signedNum(it.amt, signOf(it.type))} $cur'.trim(),
            style: TextStyle(
                fontSize: Fs.p15_5,
                fontWeight: FontWeight.w800,
                color: signOf(it.type) > 0 ? incText(p) : expText(p)),
          ),
          if (_asking)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _removeAt(i),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 6),
                child: Icon(CupertinoIcons.xmark, size: 15, color: p.mut),
              ),
            ),
        ],
      ),
    );
  }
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

/// دخول الصف: بيتزحلق لفوق وبيظهر (بدون حركة لو noAnim).
class _RowIn extends StatefulWidget {
  const _RowIn({super.key, required this.child});

  final Widget child;

  @override
  State<_RowIn> createState() => _RowInState();
}

class _RowInState extends State<_RowIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 260));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: e,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .16), end: Offset.zero)
            .animate(e),
        child: widget.child,
      ),
    );
  }
}

/// تعديل الرقم والمحفظة (السلايدر على الرقم).
class _NumEdit extends StatefulWidget {
  const _NumEdit({
    required this.amt,
    required this.cur,
    required this.wallets,
    required this.wallet,
    required this.onApply,
  });

  final num amt;
  final String cur;
  final List<Wallet> wallets;
  final String? wallet;
  final void Function(num amt, String? w) onApply;

  @override
  State<_NumEdit> createState() => _NumEditState();
}

class _NumEditState extends State<_NumEdit> {
  late final TextEditingController _c = TextEditingController(
      text: widget.amt == widget.amt.truncate()
          ? '${widget.amt.toInt()}'
          : '${widget.amt}');
  late String? _w = widget.wallet;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(t('amount'),
              style:
                  TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: Fs.p28, fontWeight: FontWeight.w800, color: p.text),
          decoration: InputDecoration(
            isDense: true,
            suffixText: widget.cur,
            filled: true,
            fillColor: p.inp,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Rd.l),
              borderSide: BorderSide(color: p.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Rd.l),
              borderSide: BorderSide(color: p.line),
            ),
          ),
        ),
        if (widget.wallets.length > 1) ...[
          const SizedBox(height: 14),
          Text(t('wallet'),
              style: TextStyle(
                  fontSize: Fs.sub, fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in widget.wallets)
                GestureDetector(
                  onTap: () => setState(() => _w = w.id),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x8),
                    decoration: BoxDecoration(
                      color: _w == w.id
                          ? a.acc[0].withValues(alpha: .16)
                          : p.inp,
                      borderRadius: BorderRadius.circular(Rd.m),
                    ),
                    child: Text(walletLabel(w.name),
                        style: TextStyle(
                            fontSize: Fs.p13_5,
                            fontWeight: FontWeight.w700,
                            color: _w == w.id ? a.acc[0] : p.text)),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            final v = parseAmount(_c.text);
            widget.onApply(v ?? widget.amt, _w);
            Navigator.pop(context);
          },
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accentFill(a.acc[0]),
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Text(t('ok'),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: Fs.bodyL)),
          ),
        ),
      ],
    );
  }
}

/// تعديل عملية في المراجعة: النوع والتصنيف (بيتعلّم منها)
class _ItemEdit extends StatefulWidget {
  final VoiceItem item;
  final void Function(String type, String cat) onApply;
  const _ItemEdit({required this.item, required this.onApply});

  @override
  State<_ItemEdit> createState() => _ItemEditState();
}

class _ItemEditState extends State<_ItemEdit> {
  late String _type = widget.item.type == 'income' ? 'income' : 'expense';
  late String _cat = widget.item.cat;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cats = _type == 'income' ? kIncomeCats : kExpenseCats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(widget.item.note.isNotEmpty ? widget.item.note : t('category'),
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Seg<String>(
          value: _type,
          onChanged: (v) => setState(() {
            _type = v;
            _cat = (v == 'income' ? kIncomeCats : kExpenseCats).first.$2;
          }),
          items: [('expense', t('type_expense')), ('income', t('type_income'))],
        ),
        const SizedBox(height: 12),
        Seg<String>(
          value: _cat,
          onChanged: (v) => setState(() => _cat = v),
          items: [for (final c in cats) (c.$2, catLabel(c.$2))],
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            widget.onApply(_type, _cat);
            Navigator.pop(context);
          },
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accentFill(a.acc[0]),
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Text(t('ok'),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: Fs.bodyL)),
          ),
        ),
        const SizedBox(height: 6),
        Center(child: Text(t('vm_learn_hint'), style: TextStyle(fontSize: Fs.small, color: p.mut))),
      ],
    );
  }
}

/// رسالة واحدة في الخيط: كلامه أو رد التطبيق.
class _Msg {
  _Msg.words(this.text, {this.items = const <VoiceItem>[]})
      : mine = true,
        sub = '';

  _Msg.reply(this.text, this.items, {this.sub = ''}) : mine = false;

  final bool mine;
  final String text;
  final List<VoiceItem> items;
  final String sub;
}

/// رسالة في الخيط: كلامه (رمادي يمين) أو رد التطبيق (لمسة أكسنت شمال).
class _Bubble extends StatelessWidget {
  const _Bubble({required this.m, required this.p, required this.cur});

  final _Msg m;
  final Pal p;
  final String cur;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = m.mine
        ? (dark ? const Color(0xFF3A3A3C) : const Color(0xFFE9E9EB))
        : a.acc[0].withValues(alpha: dark ? .22 : .13);
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
            top: 5, left: m.mine ? 44 : 0, right: m.mine ? 0 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(m.text,
                style: TextStyle(fontSize: Fs.body, height: 1.35, color: p.text)),
            if (m.sub.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Sp.x3),
                child: Text(m.sub,
                    style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
              ),
            for (final it in m.items)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(catGlyph(it.cat) ?? CupertinoIcons.tag_fill, size: Fs.small, color: Colors.white),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        it.note.isEmpty ? catLabel(it.cat) : it.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: Fs.small, color: p.mut),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(amtText(it.amt, cur),
                        style: TextStyle(
                            fontSize: Fs.small,
                            fontWeight: FontWeight.w700,
                            color: p.mut)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// نقط الكتابة: التطبيق بيكتب اللي سمعه.
class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (!noAnim) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 5, right: 44),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: a.acc[0].withValues(alpha: dark ? .22 : .13),
          borderRadius: BorderRadius.circular(17),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (c, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: Opacity(
                    opacity: noAnim
                        ? .55
                        : (.35 + .65 * (0.5 + 0.5 * math.sin(6.283 * (_c.value + i / 3.0)))),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                          color: a.acc[0], shape: BoxShape.circle),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
