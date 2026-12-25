// (461) كارت الصوت على الرئيسية — ترتيب من تحت لفوق زي ما وصفه:
//   ١ المايك والموجة تحت (اللي صباعه بيلمسه)
//   ٢ فوقه النص وهو بيتكتب
//   ٣ فوقه الصفوف المرقّمة
//   ٤ فوقهم العدد وأزرار الحفظ/الإلغاء
// والكارت بيكبر لفوق مع كل واحد فيهم.
//
// التلات ترتيبات (variant) كلها نفس الهيكل، وبيختلفوا في: شكل الحد العلوي،
// شكل الصفوف، ومكان الحفظ/الإلغاء. بيتقلبوا بضغطة مطوّلة على العدد.
import 'dart:async';

import 'package:flutter/cupertino.dart'
    show CupertinoAlertDialog, CupertinoDialogAction, CupertinoIcons;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/logic/voice_batch.dart';
import '../core/logic/voice_logic.dart';
import '../core/models/cats.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import 'stack_menu.dart'
    show kAppleSpring, kVoiceCardMotion, showIosAlert, IosAlertAction;
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import '../core/theme/app_icons.dart' show AppIcon, kFuelPumpArt;
import 'app_icons.dart';
import 'cat_picker.dart' show catColorOf;
import 'category_symbols.dart'
    show categoryChipRadius, categorySymbolOf;
import 'field_dec.dart';
import 'ios_list.dart';
import 'voice_composer.dart';
import '../core/voice/tts.dart' show TtsItem;
import 'tx_actions.dart' show saySaved;
import '../core/theme/sys.dart';

/// (467) ارتفاع حقلين التحرير اللي بيفتحوا تحت الصف (٤٠ لكل حقل + حشو).
const double kVoiceEditH = 90;

/// (463) ارتفاع صف العملية بالفاصل — سقف الكارت بيتحسب بيه عشان القص يقع
/// على حد صف مش في نصه. (464) الصف بقى فيه مربّع ٢٩ زي القايمة: ٢٩ + ٧.٥×٢
/// + ٠.٥ فاصل = ٤٤.٥. اتقاس من الستيل ١٣١px @3x ≈ ٤٣.٧.
const double kVoiceRowH = 44.5;

/// (464) الصف المفتوح و«إضافة عملية» مبنيين ومركونين: الأب طلب يتظبط الصف
/// لوحده الأول. لما يتوافق على الصف، العلم ده بيتشال ويتفتحوا.
/// (467) الصف بيفتح للتحرير: تعديل المبلغ والاسم قبل الحفظ.



/// (458) الكارت مفتوح ولا لأ. بيترسم **جوه** الرئيسية تحت كارت الرصيد.
final voiceCardOpen = StateProvider<bool>((_) => false);

/// (461) شكل الحد العلوي والصفوف وأزرار الحفظ.
final voiceCardVariant = StateProvider<int>((_) => 1);

class VoiceCard extends ConsumerStatefulWidget {
  /// (456) محرك بديل للاختبار — التطبيق بيسيبه فاضي.
  final VoiceEngine? engine;

  /// (465) نفس الفكرة لما الكارت بيترسم من الرئيسية نفسها (الحركة): الستيلز
  /// بتحط محرك هنا بدل ما تلف الشاشة كلها. التطبيق بيسيبه null.
  static VoiceEngine? debugEngine;


  /// (458) بيتقفل من بره (الصف جوه قايمة الرئيسية).
  final VoidCallback? onClose;

  /// (458) الترتيب.
  final int? variant;

  /// (468) أقصى ارتفاع متاح للكارت من المكان اللي هو واقف فيه. الرئيسية
  /// بتحسبه (المساحة فوق الكيبورد) والكارت بيسيب القايمة تعطي وتِسكرول
  /// بدل ما يطلع بره الشاشة من فوق. null = من غير سقف.
  final double? maxHeight;
  const VoiceCard(
      {super.key, this.engine, this.onClose, this.variant, this.maxHeight});

  @override
  ConsumerState<VoiceCard> createState() => _VoiceCardState();
}

class _VoiceCardState extends ConsumerState<VoiceCard> {
  String? _note;
  String _said = '';
  List<VoiceItem> _items = const [];

  /// (464) العملية اللي فتحت تفاصيلها (فهرس في _items) — صف واحد بس مفتوح.
  int? _open;

  /// (465) الكارت بيتقفل بحركة (بينزل ويخف) بدل ما يختفي في فريم واحد.
  bool _closing = false;

  /// (467) مفتاح الصف المفتوح: السكرول بيتظبط عليه عشان ما يطلعش بره الشاشة.
  final GlobalKey _openKey = GlobalKey();

  /// (477) الصف المكشوف بالسحب (واحد بس).
  int? _revealed;

  /// (468) آخر سقف ارتفاع اتبنى بيه الكارت.
  double _lastMax = -1;

  /// (468) مؤقت ضبط السكرول على الصف المفتوح بعد ما الكارت يستقر.
  Timer? _keepTimer;

  /// (468) سكرول منطقة الصفوف، و«فيه سكرول فعلاً» بيتقاس منه.
  final ScrollController _rowsC = ScrollController();
  bool _rowsOverflow = false;

  /// (468) الصف المقصوص فوق دلوقتي. القايمة مقلوبة: pixels صفر = مفيش سكرول،
  /// وأول ما تتزح = فيه عمليات أقدم فوق الحافة. (470) الحافة السفلية بقت
  /// بتنتهي عند آخر صف كامل، فمحتاجة تدرّج.
  bool _cutTop = false;

  /// (467/468) خلّي الصف المفتوح باين جوه منطقة الصفوف: الصف وسطر حقوله
  /// بيتوسّطوا المنطقة، فاللي بيتقص يبقى من الصفوف التانية مش من الصف نفسه.
  ///
  /// (468) وبيتنادى مرتين: مرة بعد الفريم على طول، ومرة بعد ما الكارت يخلص
  /// يتقلّص للكيبورد (AnimatedSize ٢٤٠ms). من غير التانية الحساب بيتم على
  /// المقاس القديم، والشاشة بتصغر بعده فيفضل الصف مقصوص من فوق.
  void _keepOpenVisible() {
    if (_open == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToOpen());
    _keepTimer?.cancel();
    _keepTimer = Timer(const Duration(milliseconds: 280), _scrollToOpen);
  }

  /// (468) بيقيس هل القايمة أطول من المنطقة اللي بتعرضها، وأي حافة بتقص.
  void _measureOverflow() {
    if (!mounted || !_rowsC.hasClients) return;
    final pos = _rowsC.position;
    final over = pos.maxScrollExtent > .5;
    final top = over && pos.pixels < pos.maxScrollExtent - .5;
    if (over != _rowsOverflow || top != _cutTop) {
      setState(() {
        _rowsOverflow = over;
        _cutTop = top;
      });
    }
  }

  void _scrollToOpen() {
    _measureOverflow();
    if (!mounted || _open == null) return;
    final c = _openKey.currentContext;
    if (c == null) return;
    Scrollable.ensureVisible(c,
        alignment: .5,
        duration: Mot.appear,
        curve: Curves.easeOutCubic);
  }

  /// (464) عمليات اتضافت بالإيد: بتفضل في الكارت بعد ما الكلام الجديد يتفهم.
  List<VoiceItem> _manual = <VoiceItem>[];

  int get _v => widget.variant ?? ref.watch(voiceCardVariant);


  List<VoiceItem> _parse(String text) {
    final d = ref.read(appProvider);
    Map<String, dynamic>? asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : null;
    final r = parseVoice(text, d.wallets, d.settings.lang,
        learned: asMap(d.rest['vlearn']), learnedW: asMap(d.rest['vlearnW']));
    return r?.items ?? const <VoiceItem>[];
  }

  /// (474) بصمة العملية: بيميّز الصف اللي اتشال لو رجع في تفسير جديد.
  String _sig(VoiceItem v) =>
      '${v.type}|${v.cat}|${v.amt}|${v.note}|${v.needsPerson}';

  /// (474) كل العمليات اللي اتشالت من الكارت، بعددها.
  final Map<String, int> _dropped = {};

  /// (474) نفس _parse بس من غير اللي اتشال بالإيد.
  List<VoiceItem> _parseVisible(String text) {
    final left = Map<String, int>.from(_dropped);
    final out = <VoiceItem>[];
    for (final it in _parse(text)) {
      final k = _sig(it);
      final n = left[k] ?? 0;
      if (n > 0) {
        left[k] = n - 1;
        continue;
      }
      out.add(it);
    }
    return out;
  }

  void _onText(String text) {
    if (!mounted) return;
    setState(() {
      _said = text;
      // (464) اللي اتضاف بالإيد بيتحفظ مكانه؛ الكلام الجديد بيتحط قبله.
      _items = [..._parseVisible(text), ..._manual];
      _note = null;
    });
  }

  /// (464) «إضافة عملية»: نفس الصف، بيتضاف فاضي وبيتفتح على طول يتملا.
  void _addEmpty() {
    final it = const VoiceItem('expense', '', 0, '', manual: true);
    setState(() {
      _manual = [..._manual, it];
      _items = [..._items, it];
      _open = _items.length - 1;
    });
  }

  /// (464) تعديل صف: بيغيّر الصف نفسه في مكانه (مش نسخة تانية).
  void _setItem(int i, VoiceItem v) {
    if (i < 0 || i >= _items.length) return;
    setState(() {
      final next = [..._items];
      next[i] = v;
      _items = next;
      final mStart = _items.length - _manual.length;
      if (i >= mStart) {
        final m = [..._manual];
        m[i - mStart] = v;
        _manual = m;
      }
    });
  }

  /// (459) الإلغاء بيسأل قبل ما يرمي: مفيش كلمة واحدة تضيّع المسودة.
  Future<void> _close() async {
    if (_items.isNotEmpty) {
      final t = AppScope.of(context).tr.t;
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(t('voice_discard_t')),
          content: Text(t('add_leave_s')),
          actions: [
            CupertinoDialogAction(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('add_stay'))),
            CupertinoDialogAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t('voice_discard_ok'))),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    if (mounted) setState(() => _closing = true);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    final f = widget.onClose;
    if (f != null) {
      f();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _done(String text) async {
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    final items = text.trim().isEmpty ? _items : _parseVisible(text);
    final ok = saveableItems(items);
    if (ok.isEmpty) {
      setState(() => _note = t('voice_not_entry'));
      return;
    }
    // (449) سلفة من غير اسم مش بتتحفظ — الكارت بيقول كده بدل ما يحفظ ناقص.
    if (ok.length < items.length) {
      setState(() => _note = t('voice_need_person'));
      return;
    }
    final wid = d.rest['lastW']?.toString() ?? '';
    ref.read(appProvider.notifier).addTxs(
          txsFromVoice(items, walletId: wid, now: DateTime.now()),
        );
    // (465) بعد الحفظ مفيش مسودة تتأكد عليها: بنفضّيها قبل ما نقفل، وإلا
    // سؤال «إلغاء الحفظ؟» بيطلع بعد ما الحفظ خلص.
    setState(() {
      _items = const [];
      _manual = <VoiceItem>[];
      _open = null;
    });
    // (553) نفس بوابة الحفظ الصوتي المشتركة — الكارت مش استثناء.
    final said = await saySaved(context, ref, [
      for (final it in ok) TtsItem(it.type, it.cat, it.amt, name: it.note)
    ]);
    if (!mounted) return;
    if (said != null) {
      await showIosAlert<void>(
        context,
        title: Text(t('saved'), style: TextStyle(color: AppScope.of(context).pal.text)),
        content: Text(said, style: TextStyle(color: AppScope.of(context).pal.mut)),
        actions: [IosAlertAction(t('ok'), null, bold: true)],
      );
      if (!mounted) return;
    }
    _close();
  }

  @override
  void initState() {
    super.initState();
    _rowsC.addListener(_measureOverflow);
  }

  @override
  void dispose() {
    _keepTimer?.cancel();
    _rowsC.dispose();
    for (final c in [..._amtC.values, ..._nameC.values]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final count = saveableItems(_items).length;
    // (468) المساحة اتغيّرت (كيبورد طلعت/نزلت) والصف مفتوح: رجّع ظبّط
    // السكرول عليه بعد الفريم.
    final mh = widget.maxHeight ?? 0;
    if (mh != _lastMax) {
      _lastMax = mh;
      _keepOpenVisible();
    }
    // (468) القياس بعد كل بناء: عدد الصفوف بيتغيّر مع الكلام، والقايمة
    // بتتحط في الشجرة بعد أول فريم. القياس نفسه ما بيعملش setState غير لما
    // النتيجة تتغيّر، فمفيش لفّة.
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureOverflow());
    // (483) أي ضغطة برّه الصف المكشوف (خلفية الكارت، الحد، الجملة) بتقفله —
    // زي صفوف النظام. الصفوف نفسها ليها معالجتها وبتكسب الضغطة.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (_revealed != null) setState(() => _revealed = null);
      },
      child: IgnorePointer(
      ignoring: _closing,
      child: AnimatedSlide(
        offset: _closing ? const Offset(0, .05) : Offset.zero,
        duration: kVoiceCardMotion,
        curve: kAppleSpring(kVoiceCardMotion),
        child: AnimatedOpacity(
          opacity: _closing ? 0 : 1,
          duration: kVoiceCardMotion,
          child: Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom + Sp.x8),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: widget.maxHeight ?? double.infinity),
      child: Container(
        key: const ValueKey('voice-card'),
        // (483) قصّ المحتوى على شكل الكارت: ظل زرار الحفظ والمايك كان
        // بيطلع برّه الحرف السفلي ويبان نقطة زرقا على الشريط الرمادي.
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          // (471) سطح الكارت بيفضل أبيض: الرمادي المجمّع هو صفحة الرئيسية
          // اللي وراه، والكارت هو القسم الأبيض اللي فوقها. لما الكارت نفسه
          // بقى رمادي زي الصفحة اختفى حوافه خلاص (اتشاف في الستيل).
          color: iosSurfaceOf(p),
          borderRadius: BorderRadius.circular(Rd.xl),
          boxShadow: [
            // (472) ظلين: واحد محيط (من غير إزاحة) بيدي حد للكارت فوق صف
            // أبيض، وواحد بإزاحة لتحت بيدي العمق. الظل اللي بإزاحة لوحده
            // مابيبانش على الحافة العلوية — اتقاس على البكسل.
            BoxShadow(
              color: Colors.black.withValues(alpha: .10),
              blurRadius: 22,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: .16),
              blurRadius: 34,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        // النمو لفوق: الحد العلوي بيمتد والكارت بيطول من تحت لفوق.
        child: AnimatedSize(
          duration: kVoiceCardMotion,
          curve: kAppleSpring(kVoiceCardMotion),
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ٤ (فوق): العدد والأزرار
              _top(a, p, t, count),
              // ٣: الصفوف المرقّمة
              if (_items.isNotEmpty)
                // (468) والقايمة بتعطي لو المكان ضاق (الكيبورد طلعت): بتسكرول
                // جوه الكارت والصف المفتوح بيفضل باين، بدل ما الكارت يطلع
                // بره الشاشة من فوق.
                Flexible(
                  fit: FlexFit.loose,
                  child: LayoutBuilder(builder: (lc, lcons) {
                  // (463) السقف ٥ صفوف بالظبط: خمس عمليات بتبان كلها زي ما هي
                  // (الحالة اللي هو باصص عليها)، واللي بعدها بيسكرول جوه الكارت
                  // والمايك ثابت.
                  // (467) والصف مفتوح، السقف بيزيد بارتفاع حقوله عشان
                  // الصف المفتوح يفضل باين زي ما هو — الكارت بيعلى مش بيسكرول.
                  final natural = kVoiceRowH * 5 +
                      (_open != null ? kVoiceEditH : 0) +
                      (_v == 3 ? Sp.x6 : 0);
                  // (470) لو المكان ضاق (الكيبورد طلعت) المنطقة بتنتهي عند
                  // آخر صف كامل، مش في نص صف: الصف المقصوص النص كان بيبان
                  // زي عيب قص مش زي «فيه كلام تحت». لو السقف الطبيعي على
                  // قده، المنطقة بتفضل زي ما هي بالحرف.
                  final avail = lcons.maxHeight;
                  final pad = _v == 3 ? Sp.x6 : 0.0;
                  final block = _open != null ? kVoiceRowH + kVoiceEditH : 0.0;
                  final h = natural <= avail
                      ? natural
                      : block +
                          ((avail - block - pad) / kVoiceRowH)
                                  .floor()
                                  .clamp(0, 5) *
                              kVoiceRowH +
                          pad;
                  return SizedBox(
                  height: h,
                  child: Stack(children: [
                    NotificationListener<ScrollStartNotification>(
                      // (480) نفس السجل: أول حركة سكرول بتقفل الصف المكشوف.
                      onNotification: (n) {
                        if (n.depth == 0 && _revealed != null) {
                          setState(() => _revealed = null);
                        }
                        return false;
                      },
                      child: SingleChildScrollView(
                        key: const ValueKey('voice-card-rows'),
                        controller: _rowsC,
                        reverse: true,
                        child: _v == 3
                            ? _rowsGrouped(a, p, t)
                            : _rowsList(a, p, t),
                      ),
                    ),
                    // (463) scroll edge effect بالنمط الـsoft (آبل، HIG › Scroll
                    // views › Scroll edge effects): المحتوى بيمرّ تحت الشريط
                    // بتدرّج، فبيبان إن فوقه كلام — بدل ما الصف الأول يختفي
                    // من غير أي أثر.
                    // (468) الشرط بقى «فيه سكرول فعلاً» مش «أكتر من خمسة»:
                    // الكيبورد بتقصّر المنطقة، فبيفضل صف مقصوص من فوق حتى
                    // مع خمس عمليات، والتدرّج هو اللي بيقول إن فوقه كلام.
                    if (_cutTop)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: Sp.x20,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          key: const ValueKey('voice-card-edge'),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                iosSurfaceOf(p),
                                iosSurfaceOf(p).withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]));
                  }),
                ),
              // ٢ و١: النص والمايك (الكومبوزر بيرسمهم بالترتيب ده)
              VoiceComposer(
                autoStart: true,
                bare: true,
                micBar: true,
                // (462) الحفظ جنب المايك تحت: كل ما يحكي أكتر، الزرار
                // مايبعدش عن صباعه.
                micTrailing: _saveButton(a, p, t),
                engine: widget.engine ?? VoiceCard.debugEngine,
                onText: _onText,
                items: _parse,
                note: _note,
                onDone: _done,
                onCancel: _close,
              ),
            ],
          ),
        ),
      ),
          ),
        ),
      ),
      ),
      ),
    );
  }

  /// الحد العلوي: العدد + مكان الحفظ/الإلغاء حسب الترتيب.
  Widget _top(AppScope a, Pal p, String Function(String) t, int count) {
    // (462) مفيش جملة في الحد العلوي: العدد بس، وفاضي لو مفيش عمليات.
    final countText = count == 0 ? '' : opsCountLabel(count, prefix: '');
    // (461) الضغطة المطوّلة على العدد بتقلب الترتيب — مفتاح تجربة مؤقت.
    Widget counter({TextStyle? style}) => GestureDetector(
          key: const ValueKey('voice-card-variant'),
          behavior: HitTestBehavior.opaque,
          onLongPress: () {
            final v = ref.read(voiceCardVariant);
            ref.read(voiceCardVariant.notifier).state = v >= 3 ? 1 : v + 1;
            setState(() {});
          },
          child: Text(countText,
              style: style ??
                  TextStyle(fontSize: Fs.small, color: p.mut)),
        );

    if (_v == 2) {
      // ٢: شارة العدد على الحد، و✓ دايرة على اليمين و✕ على الشمال.
      return Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x10, Sp.x8, Sp.x10, Sp.x2),
        child: Row(children: [
          GestureDetector(
            key: const ValueKey('voice-card-close'),
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: Padding(
              padding: const EdgeInsets.all(Sp.x6),
              child: Icon(CupertinoIcons.xmark, size: 17, color: p.mut),
            ),
          ),
          const SizedBox(width: Sp.x4),
          counter(),
          const Spacer(),
        ]),
      );
    }

    if (_v == 3) {
      // ٣: نفس هيدر ١ — «إلغاء» نص صغير هادي على اليمين والعدد في النص.
      // (465) الشريط الرمادي العريض اتشال: بيقرا كزرار معطّل على iOS.
      // اللي بيفرّق ٣ عن ١ بقى الصفوف بس (مجموعة inset بفواصل).
      // (479) على أكبر حجم خط العدد بينزل سطر لوحده تحت «إلغاء» و«+»:
      // رقم مقصوص مش بيقول حاجة، والهيدر يطول أحسن ما الرقم يتقص.
      final big = MediaQuery.textScalerOf(context).scale(1) > 1.25;
      final closeBtn = ConstrainedBox(
        key: const ValueKey('voice-card-close'),
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _close,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
              child: Text(t('cancel'),
                  maxLines: 1,
                  style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
            ),
          ),
        ),
      );
      return Column(children: [
        Padding(
          // (479) على النص الكبير الحشو بيقل عشان «إلغاء» تفضل جوّه الكارت.
          padding: EdgeInsets.fromLTRB(
              big ? Sp.x6 : Sp.x14, 0, big ? Sp.x6 : Sp.x14, 0),
          child: big
              ? Row(children: [
                  closeBtn,
                  const Spacer(),
                  _addIcon(a, t),
                ])
              : Row(children: [
                  closeBtn,
                  Expanded(
                    child: Center(
                      child:
                          FittedBox(fit: BoxFit.scaleDown, child: counter()),
                    ),
                  ),
                  _addIcon(a, t),
                ]),
        ),
        if (big)
          Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x6),
            child: Center(child: counter()),
          ),
        Divider(height: 1, thickness: .5, color: p.line),
      ]);
    }

    // ١: «إلغاء» نص هادي على الشمال، العدد في النص، «حفظ» بالأكسنت على اليمين.
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, 0),
        child: Row(children: [
          // (473) «إلغاء»: الكلمة زي ما هي، ومنطقة اللمس ٤٤×٤٤ حواليها.
          // الحشو الرأسي اتشال من الهيدر عشان الكارت ما يطولش بالصندوق.
          // (479) ٤٤×٤٤ على الأقل، وبتكبر مع النص الكبير بدل ما تتقص.
          ConstrainedBox(
            key: const ValueKey('voice-card-close'),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: Center(
                child: Text(t('cancel'),
                    style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
              ),
            ),
          ),
          // (479) العدد في النص بيلف في المساحة اللي بين الزرارين وبيصغّر
          // بدل ما يخبط في «إلغاء» على أكبر حجم خط.
          Expanded(
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: counter()),
            ),
          ),
        ]),
      ),
      Divider(height: 1, thickness: .5, color: p.line),
    ]);
  }

  /// (462) زرار الحفظ في صف المايك. بارز (أكسنت معبّى) والإلغاء فوق هادي.
  Widget _saveButton(AppScope a, Pal p, String Function(String) t) {
    // (463) مفيش حاجة تتحفظ = الزرار مقفول (رمادي، مش بيتداس) — مش زرار
    // أكسنت حي على كارت فاضي.
    final live = saveableItems(_items).isNotEmpty;
    return Semantics(
      button: true,
      enabled: live,
      label: t('save'),
      child: PressDim(
        key: const ValueKey('voice-card-save'),
        onTap: live ? () => _done(_said) : null,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: live ? a.acc[0] : p.inp,
            borderRadius: BorderRadius.circular(Rd.pill),
          ),
          // (479) الكلمة بتصغّر جوّه الكبسولة بدل ما تتقص على أكبر حجم خط.
          // (479) كلمة الزرار بتكبر لحد حد معقول وبتقف عنده: الكبسولة
          // بتفضل كبسولة على أكبر حجم خط، والكلمة ما بتتقصّش.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.4,
            child: Text(t('save'),
                maxLines: 1,
                style: TextStyle(
                    fontSize: Fs.bodyS,
                    fontWeight: FontWeight.w700,
                    color: live ? Colors.white : p.mut)),
          ),
        ),
      ),
    );
  }

  Widget _rowsList(AppScope a, Pal p, String Function(String) t) {
    final rows = <Widget>[];
    for (var i = 0; i < _items.length; i++) {
      rows.add(_row(a, p, t, i, _items[i]));
      if (_v == 1 && i != _items.length - 1)
        rows.add(Divider(height: 1, thickness: .5, color: p.line));
    }
    return Column(children: rows);
  }

  /// (464) أيقونة الصف: من مفردات التطبيق نفسها (CatMark/catGlyph). السلفة
  /// بتعتمد على الشخص، فأيقونتها شخص — هي اللي بتفرّقها عن المصروف.
  Widget _rowIcon(AppScope a, Pal p, VoiceItem it) {
    final debt = it.type == 'loan' || it.type == 'borrow';
    final income = it.type == 'income';
    // (465) الرمز من مفردات التطبيق، والقرار بالنوع الأول:
    //   دخل   = فلوس داخلة (سهم جاي، أخضر)
    //   سلفة  = الشخص، لأنه اللي بيفرّقها
    //   بنزين = مضخة مرسومة (التطبيق بيرسم اللي Cupertino ماعندهاش، زي الشوكة)
    //   غير كده = رمز الفئة من categorySymbolOf (نفس مصدر القوايم)
    final fuel = isFuelText('${it.note} ${it.cat}');
    final Widget glyph = income
        ? const Icon(CupertinoIcons.arrow_down_left,
            size: Ic.glyph, color: Colors.white)
        : debt
            ? const Icon(CupertinoIcons.person_2_fill,
                size: Ic.glyph, color: Colors.white)
            : fuel
                ? AppIcon.raw(kFuelPumpArt,
                    size: 16, color: Colors.white, filled: true)
                : isFoodCat(it.cat)
                    ? CatMark(it.cat, size: 16, color: Colors.white)
                    : Icon(categorySymbolOf(it.cat),
                        size: Ic.glyph, color: Colors.white);
    final Color col = income
        ? Sys.incomeLight
        : debt
            ? a.acc[0]
            : (it.cat.isEmpty ? p.mut : catColorOf(it.cat));
    return Container(
      width: Ic.tile,
      height: Ic.tile,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: col,
        borderRadius: BorderRadius.circular(categoryChipRadius),
      ),
      child: glyph,
    );
  }

  Widget _row(AppScope a, Pal p, String Function(String) t, int i, VoiceItem it) {
    final debt = it.type == 'loan' || it.type == 'borrow';
    final sub = debt
        ? it.note
        : (it.note.isNotEmpty ? it.note : catLabel(it.cat));
    final open = _open == i;
    final line = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7.5),
      child: Row(children: [
        // (464) الرقم فضل زي ما هو؛ الأيقونة جنبه هي اللي بتقرا الصف بنظرة.
        SizedBox(
          width: 12,
          child: Text('${i + 1}',
              style: TextStyle(
                  fontSize: Fs.cap,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: p.mut)),
        ),
        const SizedBox(width: Sp.x8),
        _rowIcon(a, p, it),
        const SizedBox(width: Sp.x10),
        // (464) كلمته هو العنوان، واسم النوع جنبه رمادي — والمبلغ آخر الصف
        // بمسافة تفصله عنهم.
        Expanded(
          child: Row(children: [
            Flexible(
              child: Text(sub.isEmpty ? t('type_${it.type}') : sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w600,
                      color: p.text)),
            ),
            if (sub.isNotEmpty) ...[
              const SizedBox(width: Sp.x6),
              Text(t('type_${it.type}'),
                  style: TextStyle(fontSize: Fs.small, color: p.mut)),
            ],
          ]),
        ),
        const SizedBox(width: Sp.x10),
        // (464) الصف الفاضي بيعرض اسم الحقل بدل صفر.
        it.amt == 0
            ? Text(t('amount'),
                style: TextStyle(fontSize: Fs.bodyS, color: p.mut))
            : Text(fmtNum(it.amt),
                style: TextStyle(
                    fontSize: Fs.bodyS,
                    fontWeight: FontWeight.w700,
                    color: p.text)),
        const SizedBox(width: Sp.x6),
        // (469) لغة الشيفرون بتاعة آبل: مطوي بيشاور على آخر السطر، ومفتوح
        // بيشاور لتحت. في RTL آخر السطر على الشمال، فالشيفرون بيتقلب معاه
        // (chevron_forward في الحزمة مش بيتقلب لوحده — اتأكدت من البكسل).
        Icon(
            open
                ? CupertinoIcons.chevron_down
                : (Directionality.of(context) == TextDirection.rtl
                    ? CupertinoIcons.chevron_left
                    : CupertinoIcons.chevron_right),
            size: 12,
            color: p.mut),
      ]),
    );
    return Column(key: open ? _openKey : null, children: [
      // (474) VoiceOver: نفس القراية (رقم، فئة، نوع، مبلغ) وبعدها الحالة
      // وبعدها إن الصف بيتفتح للتعديل — الشيفرون مش المكان الوحيد للمعلومة.
      Semantics(
        hint: t('voice_row_hint'),
        expanded: open,
        // (480) السحب بيفتح التعديل كمان، فالقارئ بيلاقي الفعلين — نفس
        // اللي بيعمله السجل: أفعال السحب بتتقرا كأفعال على الصف.
        customSemanticsActions: {
          CustomSemanticsAction(label: t('delete')): () => _deleteRow(i),
          CustomSemanticsAction(label: t('edit')): () => _openForEdit(i),
        },
        child: _SwipeRow(
          // (477) صف واحد مكشوف في الكارت: أي صف بيتكشف بيقفل اللي قبله.
          open: _revealed == i,
          onReveal: () => setState(() => _revealed = i),
          onClose: () {
            if (_revealed == i) setState(() => _revealed = null);
          },
          // (480) نفس أكشنات السجل بالحرف: «حذف» أحمر على الحرف الشمال
          // بيتكشّف بالسحب لليمين، و«تعديل» بلون الأكسنت على الحرف اليمين
          // بيتكشّف بالسحب للشمال — نفس العرض ٨٨ ونفس الأيقونة والكلمة.
          delete: _SwipeAction(
            icon: CupertinoIcons.trash,
            label: t('delete'),
            color: Sem.exp,
            onTap: () => _deleteRow(i),
          ),
          edit: _SwipeAction(
            icon: CupertinoIcons.pencil,
            label: t('edit'),
            color: a.acc[0],
            onTap: () => _openForEdit(i),
          ),
          child: GestureDetector(
            key: ValueKey('voice-row-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (open) {
                setState(() => _open = null);
              } else {
                _openForEdit(i);
              }
            },
            child: line,
          ),
        ),
      ),
      if (open) _detail(a, p, t, i, it),
    ]);
  }

  /// (467) الصف بيفتح في مكانه على حقلين: المبلغ والاسم. مفيش شاشة تانية
  /// ومفيش خروج من الكارت — القايمة حواليه زي ما هي.
  Widget _detail(AppScope a, Pal p, String Function(String) t, int i,
      VoiceItem it) {
    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x10),
      child: Column(children: [
        _field(p, t('amount'),
            key: 'voice-field-amount',
            controller: _ctl(i),
            numeric: true,
            onChanged: (v) => _editAmt(i, v)),
        _field(p, t('set_name'),
            key: 'voice-field-name',
            controller: _nameCtl(i),
            onChanged: (v) => _editName(i, v)),
      ]),
    );
  }

  /// (480) فتح الصف للتعديل في مكانه. دي نفس الحالة اللي بيوصلها الضغط على
  /// الصف، وفعل «تعديل» في السحب بينادي على نفس الدالة — يعني طريق واحد بس.
  void _openForEdit(int i) {
    setState(() {
      // (480) زي السجل: أي فعل على صف تاني بيقفل الشريط المكشوف الأول.
      _revealed = null;
      _open = i;
    });
    _keepOpenVisible();
  }

  /// (477) حذف صف بالسحب — نفس سلوك السجل: مفيش تأكيد، الصف بيمشي
  /// والقايمة بتترقّم والقفل على الحفظ بيتحسب من جديد. لو كان آخر صف
  /// الكارت بيرجع فاضي والحفظ بيتقفل.
  void _deleteRow(int i) {
    if (i < 0 || i >= _items.length) return;
    setState(() {
      final removed = _items[i];
      final mStart = _items.length - _manual.length;
      if (i >= mStart) {
        _manual = [..._manual]..removeAt(i - mStart);
      } else {
        final k = _sig(removed);
        _dropped[k] = (_dropped[k] ?? 0) + 1;
      }
      _items = [..._items]..removeAt(i);
      _open = null;
      _revealed = null;
      final old = [..._amtC.values, ..._nameC.values];
      _amtC.clear();
      _nameC.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final c in old) {
          c.dispose();
        }
      });
    });
  }

  /// حقل واحد من حقول التحرير: الاسم على اليمين والقيمة في خانة على الشمال.
  Widget _field(
    Pal p,
    String label, {
    required String key,
    required TextEditingController controller,
    bool numeric = false,
    required void Function(String) onChanged,
  }) =>
      SizedBox(
        height: 40,
        child: Row(children: [
          Text(label, style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
          const SizedBox(width: Sp.x12),
          // (467) الحقل نفسه بيتشال في خانة بلون الإدخال — من غير الخانة
          // النص بيبان زي أي نص تاني ومحدش يعرف إنه بيتحرّر.
          Expanded(
            child: Container(
              height: 34,
              // (469) في RTL النص بيمسك من اليمين جنب اسم الحقل، والكاريت
              // معاه — مش ملزوق في الشمال بسيب فراغ.
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: Sp.x10),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.s),
              ),
              // (473) VoiceOver: الحقل من غير اسم بيتقري «حقل نص» وبس.
              child: Semantics(
                label: label,
                child: TextField(
                key: ValueKey(key),
                controller: controller,
                textAlign: TextAlign.start,
                keyboardType:
                    numeric ? TextInputType.number : TextInputType.text,
                // (512) تجميع الأرقام حيّ في الحقول الرقمية بس.
                inputFormatters:
                    numeric ? const [NumberGroupFormatter()] : null,
                onChanged: onChanged,
                style: TextStyle(
                    fontSize: Fs.bodyS,
                    fontWeight: FontWeight.w700,
                    color: p.text),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: numeric ? '0' : '',
                  hintStyle: TextStyle(fontSize: Fs.bodyS, color: p.mut),
                ),
                ),
              ),
            ),
          ),
        ]),
      );

  final Map<int, TextEditingController> _amtC = {};
  final Map<int, TextEditingController> _nameC = {};

  // (475) الحقل بيتحرّر بأرقام صافية (1234) مش بالعرض المنسّق (1,234):
  // الفاصلة في حقل رقمي بتتشمّع قدام المستخدم وبتلخبط المؤشر.
  TextEditingController _ctl(int i) => _amtC.putIfAbsent(
        i,
        () => TextEditingController(
            text: _items[i].amt == 0 ? '' : _rawNum(_items[i].amt)),
      );

  String _rawNum(num v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toString();

  TextEditingController _nameCtl(int i) =>
      _nameC.putIfAbsent(i, () => TextEditingController(text: _items[i].note));

  void _editAmt(int i, String v) {
    final clean = v.replaceAll(',', '').replaceAll(' ', '');
    final n = num.tryParse(clean) ?? 0;
    final it = _items[i];
    _setItem(i, VoiceItem(it.type, it.cat, n, it.note,
        needsPerson: it.needsPerson, manual: it.manual));
  }

  void _editName(int i, String v) {
    final it = _items[i];
    _setItem(i, VoiceItem(it.type, it.cat, it.amt, v.trim(),
        needsPerson: false, manual: it.manual));
  }

  Widget _addIcon(AppScope a, String Function(String) t) => Semantics(
        button: true,
        label: t('add_tx'),
        child: GestureDetector(
          key: const ValueKey('voice-card-add-icon'),
          behavior: HitTestBehavior.opaque,
          onTap: _addEmpty,
          // (473) منطقة لمس ٤٤×٤٤ زي أي زر في iOS. الأيقونة نفسها ٢٠
          // ومكانها ما اتغيّرش؛ اللي كبر هو الصندوق اللي بيتلمس.
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Icon(CupertinoIcons.add, size: 20, color: a.acc[0]),
            ),
          ),
        ),
      );

  Widget _rowsGrouped(AppScope a, Pal p, String Function(String) t) => Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x12, 0, Sp.x12, Sp.x6),
        child: Container(
          key: const ValueKey('voice-card-group'),
          decoration: BoxDecoration(
            // (471) الخلايا بيضا على الرمادي، مش رمادي على رمادي.
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(Rd.l),
          ),
          child: Column(children: [
            for (var i = 0; i < _items.length; i++) ...[
              _row(a, p, t, i, _items[i]),
              // (464) نفس فاصل IosGroup الموجود: بيبدأ من أول الكلمة مش من
              // الحرف، وبنفس لونه.
              Divider(
                  height: 1,
                  thickness: .5,
                  indent: 73,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0x73545458)
                      : const Color(0x213C3C43)),
            ],
          ]),
        ),
      );
}


/// (480) أكشن واحد على حرف الصف: أيقونة وكلمة ولون وفعل — نفس شكل السجل.
class _SwipeAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SwipeAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

/// (480) سحب-للكشف على طريقة شاشة السجل، على الاتجاهين:
/// - سحب لليمين بيكشّف «حذف» على الحرف الشمال (الحرف التابع في RTL).
/// - سحب للشمال بيكشّف «تعديل» على الحرف اليمين (الحرف السابق).
/// - السحب الكامل بينفّذ فعل الحرف على طول، من غير تأكيد.
/// - عرض الأكشن ٨٨ ثابت، الكشف الكامل عند ١.٢٥× العرض أو قذفة ٩٠٠، والحسم
///   عند نص العرض أو قذفة ٥٠٠، وبعد الكشف ٢٢٪ من زيادة السحب بس.
/// - صف واحد مكشوف في الكارت؛ أي صف تاني بيتكشّف بيقفل اللي قبله (نفس
///   إشعار السجل بالظبط).
class _SwipeRow extends StatefulWidget {
  final Widget child;
  final bool open;
  final VoidCallback onReveal;
  final VoidCallback onClose;
  final _SwipeAction delete;
  final _SwipeAction edit;
  const _SwipeRow({
    required this.child,
    required this.open,
    required this.onReveal,
    required this.onClose,
    required this.delete,
    required this.edit,
  });

  @override
  State<_SwipeRow> createState() => _SwipeRowState();
}

class _SwipeRowState extends State<_SwipeRow> {
  /// عرض الأكشن الواحد، زي السجل بالحرف.
  static const double _w = 88;

  /// موجب = «حذف» مكشوف على الشمال، سالب = «تعديل» مكشوف على اليمين.
  double _dx = 0;
  double _raw = 0;
  bool _drag = false;

  @override
  void didUpdateWidget(covariant _SwipeRow old) {
    super.didUpdateWidget(old);
    // (480) صف تاني اتكشّف: ده بيرجع مكانه بأنيميشن الـAnimatedContainer.
    if (old.open && !widget.open && !_drag) setState(() => _dx = 0);
  }

  double _resist(double next) {
    if (next > _w) return _w + (next - _w) * .22;
    if (next < -_w) return -_w + (next + _w) * .22;
    return next;
  }

  /// (483) الجهة اللي السحب بدأ منها. صف مفتوح على «حذف» بيتسحب لورا
  /// فيقفل — مش يقلب على «تعديل». ده سلوك صفوف النظام.
  double _startDx = 0;

  void _start(DragStartDetails d) {
    _startDx = _dx;
    _raw = 0;
  }

  void _update(DragUpdateDetails d) {
    setState(() {
      _drag = true;
      _raw += d.delta.dx;
      var next = _resist((_startDx + _raw).clamp(-_w * 3, _w * 3));
      // (483) من صف مفتوح: الاتجاه المضاد بيقفل بس، ما بيعدّيش الصفر.
      if (_startDx > 0 && next < 0) next = 0;
      if (_startDx < 0 && next > 0) next = 0;
      _dx = next;
    });
  }

  void _end(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final raw = _raw;
    _raw = 0;
    setState(() => _drag = false);
    if (_dx > 0) {
      // (483) القذفة بتتحسب باتجاهها: قذفة للورا = يقفل. قبل كده أي قذفة
      // أسرع من ٥٠٠ كانت بتفتح تاني، فالصف كان بيفضل مفتوح مهما سحبت لورا.
      final back = v < -300;
      if (!back && (raw >= _w * 1.25 || (v > 900 && _dx >= _w * .72))) {
        widget.delete.onTap();
        return;
      }
      if (!back && (_dx > _w * .5 || v > 500)) {
        setState(() => _dx = _w);
        widget.onReveal();
      } else {
        setState(() => _dx = 0);
        widget.onClose();
      }
      return;
    }
    if (_dx < 0) {
      // (483) ونفس الحاجة على الناحية التانية: قذفة لقدام = يقفل.
      final back = v > 300;
      if (!back && (raw <= -_w * 1.25 || (v < -900 && _dx <= -_w * .72))) {
        setState(() => _dx = 0);
        widget.onClose();
        widget.edit.onTap();
        return;
      }
      if (!back && (_dx < -_w * .5 || v < -500)) {
        setState(() => _dx = -_w);
        widget.onReveal();
      } else {
        setState(() => _dx = 0);
        widget.onClose();
      }
      return;
    }
    setState(() => _dx = 0);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final strip = _dx.abs().clamp(0.0, _w);

    // (480) الضغطة بتتحلل زي السجل: على شريط الأكشن المكشوف = الفعل، على
    // الصف = يقفل. الصف نفسه بيتزح برّه مربعه فمش بياخد الضغطة دي.
    void onTapUp(TapUpDetails d) {
      if (_dx == 0) return;
      final size = context.size;
      final revealed = _dx > 0
          ? d.localPosition.dx <= _w
          : (size != null && d.localPosition.dx >= size.width - _w);
      if (!revealed) {
        setState(() => _dx = 0);
        widget.onClose();
        return;
      }
      final action = _dx > 0 ? widget.delete : widget.edit;
      setState(() => _dx = 0);
      widget.onClose();
      action.onTap();
    }

    Widget button(_SwipeAction a, String key) => Container(
          key: ValueKey(key),
          width: _w,
          color: a.color,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(a.icon, color: Colors.white, size: 20),
              const SizedBox(height: Sp.x3),
              Text(a.label,
                  maxLines: 1,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: Fs.cap,
                      height: 1)),
            ],
          ),
        );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: onTapUp,
      child: ClipRect(
        child: Stack(
          children: [
            AnimatedContainer(
              duration: _drag ? Duration.zero : kVoiceCardMotion,
              curve: kAppleSpring(kVoiceCardMotion),
              transform: Matrix4.translationValues(_dx, 0, 0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: _start,
                onHorizontalDragUpdate: _update,
                onHorizontalDragEnd: _end,
                onHorizontalDragCancel: () {
                  setState(() {
                    _drag = false;
                    _dx = 0;
                  });
                  widget.onClose();
                },
                // (477) وهو مكشوف، الضغطة على الصف بتقفله بدل ما تفتح التعديل.
                onTap: _dx != 0
                    ? () {
                        setState(() => _dx = 0);
                        widget.onClose();
                      }
                    : null,
                child: ColoredBox(
                  color: p.card ?? Colors.transparent,
                  child: IgnorePointer(
                    ignoring: _dx.abs() > 1,
                    child: widget.child,
                  ),
                ),
              ),
            ),
            // (480) «حذف» على الحرف الشمال، بيتكشّف بالسحب لليمين.
            if (strip > 0 && _dx > 0)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: button(widget.delete, 'voice-swipe-delete'),
                ),
              ),
            // (480) «تعديل» على الحرف اليمين، بيتكشّف بالسحب للشمال.
            if (strip > 0 && _dx < 0)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: button(widget.edit, 'voice-swipe-edit'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
