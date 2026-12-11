// الدوك نسخة v6.3 — من غير BackdropFilter خالص (تعبئة شبه معتمة تستر اللي تحت الشريط):
//  - فقاعة الاختيار ودايرة + بقوا من غير BackdropFilter (كانوا snapshot كامل
//    للباكدروب كل فريم، والبلور مش باين أصلاً تحت تعبئة شبه معتمة).
//  - الشريط من غير BackdropFilter خالص: تعبئة شبه معتمة (.92) تستر اللي تحتها
//    من غير أي blur في runtime (صفر تكلفة وقت السكرول).
//  - الشادر (shaders/dock_wave.frag) لسه موجود في الريبو لكن مش مستخدم هنا.
//
// الدوك نسخة v6 — مطابق لنسخة الـ HTML اللي في index.html:
//  - شريط زجاج واحد: blur + saturate + brightness، حرف رفيع، لمعة فوق، ظل تحته.
//  - أيقونات الـ HTML نفسها: مسارات SVG بتاعة الرئيسية والإعدادات، وأقنعة
//    nav_rep / nav_log اللي هي نفسها في الأصول بالظبط.
//  - فقاعة اختيار كبسولة (تاب + 18 عرض، + 14 ارتفاع، بحد أقصى 92×72) بتنزلق
//    .6s cubic-bezier(.34,1.4,.5,1) وبتتمطط زي نقطة مية لما تقف (keyframes liquid).
//  - زرار + دايرة لوحده بره الشريط (شمال في العربي، يمين في الإنجليزي).
//  - سحب الصباع بين التابات متشال في النسخة دي (البصمة بتجيب جينك)؛ الضغط بس.
//    (227) رجع تاني: سحب أفقي بين التابات + الكبسولة بتكبر مع السحب وترجع
//    تصغر لما تسيب (من غير أي فيبرا).
//    (228) الشريط نفسه بقى بلور عادي (_BlurBar) من غير انكسار، والكبسولة
//    نص قطرها 18 (سكويركل) مش دايرة — الانكسار بقى للقطرة بس.
// اللي مش ممكن في فلاتر: فلتر #dockLens (feTurbulence + feDisplacementMap).
// بندعمه اختياريًا بشادر شظية (shaders/dock_wave.frag) لو المشروع ضافه في
// pubspec؛ ولو مش موجود بيرجع للبلور والتشبّع عادي.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
// (231) SpringSimulation / SpringDescription — الحركة بقت سبرينج مش منحنى.
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/display_prefs.dart';

import '../core/models/models.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/sic_data.dart';

/// منحنى حركة الفقاعة القديم: cubic-bezier(.34, 1.4, .5, 1). بقى للرجوع بس
/// (_kSpring231 = false). في 231 الحركة سبرينج مش منحنى.
const Cubic _moveCurve = Cubic(0.34, 1.4, 0.5, 1);

// ===================== (231) أرقام SukiSU Nova =====================
// كل رقم هنا مقروء من كود الريبو المصدري بتاع SukiSU Nova (Compose + miuix)،
// مش من الفيديو. اللي اتحوّل للـ Flutter مكتوب جنبه في التقرير.
//
// مفتاح رجوع لكل جزء، سطر واحد لكل واحد:
//   _kFloat231  = false → الشريط القديم (68 ارتفاع، ركن 30، هوامش 14/8)
//   _kBarMat231 = false → خامة _BlurBar القديمة (50%/84% أبيض + حرف)
//   _kPress231  = false → القطرة القديمة (عدسة شغالة دايمًا، باند 4/6)
//   _kSpring231 = false → الحركة القديمة (_moveCurve + تمدد 700ms)
const bool _kFloat231 = true;
const bool _kBarMat231 = true;
const bool _kPress231 = true;
const bool _kSpring231 = true;

const double _refBarH = 64; // .height(64.dp)
const double _refPad = 4; // .padding(4.dp) → المحتوى 56
const double _refRadius = 32; // CircleShape على ارتفاع 64
const double _refSide = 28; // padding(start/end = 28.dp)
const double _refBottom = 8; // 8 + إنست النظام
const double _refBottomNoInset = 28; // 28 لما مفيش إنست
const double _refBlur = 4; // blur(4.dp) × blurScale
const double _refSat = 1.5; // vibrancy: saturation 1.5
const double _refTintA = .4; // surfaceContainer @ 0.4
const double _refShadow = 10; // dropShadow(radius = 10.dp)
const double _refScrim = .1; // سكريم أسود 10% وقت الراحة
/// (236) تعبئة الكبسولة لما الزجاج مقفول: رمادي هادي محايد، مش أكسنت.
///
/// الرقمين 0x1A = 10.2% في الاتنين (أسود فوق الفاتح، أبيض فوق الغامق) عشان
/// الحالة تبقى واحدة في الثيمين. الناتج فوق تعبئة الشريط (شوف _refTintANoBlur):
///   فاتح: كبسولة #E4E4E4 على شريط #FEFEFE → تباين 1.26:1
///   غامق: كبسولة #323232 على شريط #1A1A1A → تباين 1.35:1
/// يعني كبسولة باينة وهادية، من غير أي لون — مش أزرق ومش بتبان كأنها ظل.
const Color _refFlatLight = Color(0x1A000000);
const Color _refFlatDark = Color(0x1AFFFFFF);

/// (236) مفتاح رجوع: تكبير الضغط والتمطط بالسرعة في وضع الزجاج المقفول.
/// false = زي المرجع بالحرف: في الفرع غير الزجاجي مفيش layerBlock أصلاً،
/// فالكبسولة بتحافظ على مقاسها (عرض تاب × 56) وبتتحرك بس. true = ترجع
/// التكبير والتمطط زي وضع الزجاج.
const bool _kFlatPress236 = false;

/// (235) تعبئة الشريط لما مفيش بلور وراه (قوة التمويه = 0 أو مفيش فلتر).
///
/// الرقم محسوب مش مزوق: أسوأ حالة هي نص 11px (خط الصف في الليست) على أعلى
/// تباين متاح — أسود على 0xF2F2F7 في الفاتح، أبيض على أسود في الغامق — بعد
/// ما التعبئة تتكوّم فوقه. نسبة التباين المتبقية (WCAG contrast ratio) بين
/// النص والخلفية بعد التعبئة:
///   alpha 0.40 (الرقم القديم)    → 5.37 فاتح / 7.91 غامق = النص بيتقرا عادي
///   alpha 0.84 (_BlurBar القديم) → 1.43 / 1.73 = شبح باين
///   alpha 0.94 (ده)              → 1.14 / 1.20 = مفيش نص يتقرا
/// 0.94 هو أصغر رقم بيخلّي الاتنين تحت 1.20:1، وده حد إن الحرف 11px مبقى
/// بيتقري مش مجرد باهت.
const double _refTintANoBlur = .94;

/// (235) البلور بيفضل شغال وانت بتسكرول. قبل كده كان بيقف مع أول حركة
/// (shell.dart بيبلّغ بالسكرول) فالنص اللي ورا الشريط كان بيرجع حاد وواضح
/// لحظة الحركة ويرجع مموّه لما تقف — ده اللي مينا شافه. false = الرجوع
/// للسلوك القديم (بلور وقت السكون بس).
const bool _kScrollBlur235 = true;
const double _refBand = 10; // refractionHeight × pressProgress
const double _refAmount = 14; // refractionAmount × pressProgress
const double _refDisp = .5; // chromaticAberration
// (295) كان 78/56 = 1.393 — الفقاعة كانت بتتضخّم تحت الصباع. بقى 64/56 = 1.143.
const double _refPressScale = 64 / 56;
const double _refTabScale = 1.08; // (295) كان 1.2

/// (231) الحركة: spring(stiffness 1000, dampingRatio 1) يعني تخميد حرج،
/// مفيش أوفرشوت. دايمبنج = 2 * sqrt(k*m) * ratio.
final SpringDescription _kPosSpring =
    SpringDescription.withDampingRatio(mass: 1, stiffness: 1000, ratio: 1);
final SpringDescription _kPressSpring =
    SpringDescription.withDampingRatio(mass: 1, stiffness: 1000, ratio: 1);

/// (232) عتبة «وصلت» للسبرينج: 0.5px و40px/ث بدل 0.001px الافتراضية. السبرينج
/// بيفضل آخر ~0.2 ثانية بيتحرك أقل من نص بكسل، وده اللي كان بيخلي اللحظة كلها
/// تحس بطيئة. مش تغيير في الصلابة ولا في التخميد — الاتنين زي المرجع.
const Tolerance _kSettleTol = Tolerance(distance: .5, velocity: 40);

/// الرابر باند بتاع البانل: spring(1, 300, 0.5) — الوحيد المسموح له ينط.
final SpringDescription _kPanelSpring =
    SpringDescription.withDampingRatio(mass: 1, stiffness: 300, ratio: .5);

/// (231) مقاسات الكبسولة: في 231 هي عرض تاب واحد × 56 بالظبط، نص القطر 28،
/// والتكبير وقت الضغط بيجي من _refPressScale مش من مقاس تاني.
const double _dropH = _kFloat231 ? 56 : 50;
const double _dropR = _kFloat231 ? 28 : 18;

/// مقاسات 227 القديمة — بتتستخدم بس لو _kPress231 اتقفل.
const double _dropHBig = 62;
const double _dropWBig = 34;
const double _dropWMax = 108;

/// (231) تحويل «إزاحة 14px» بتاعة المرجع إلى refractionIndex بتاع الباكدج.
/// المرجع بيزيح الإحداثي بمقدار refractionAmount * pressProgress مباشرة.
/// الباكدج بيحسب الإزاحة من Snell: |refr.xy| = sqrt(1 - 1/n²) وبيضربها في
/// travel = REFRACTION_DEPTH_LOGICAL_PX (70 في شيدره) × zoneT. يعني أقصى
/// إزاحة = 70 * sqrt(1 - 1/n²)، ومنها n = 1 / sqrt(1 - (a/70)²).
double _idxFor(double amountPx) {
  final a = amountPx.clamp(0.0, 69.0) / 70.0;
  return 1 / math.sqrt(1 - a * a);
}

/// (230/231) تشخيص: أرقام الكبسولة زي ما هي في الكود، مش مكتوبة بالإيد.
String dockLensDiag() =>
    'band ${_refBand.toStringAsFixed(0)}dp×p · '
    'amount ${_refAmount.toStringAsFixed(0)}dp×p '
    '(idx ${_idxFor(_refAmount).toStringAsFixed(3)}) · '
    'disp ${_refDisp.toStringAsFixed(2)} · '
    'scrim ${(_refScrim * 100).round()}% · '
    'press×${_refPressScale.toStringAsFixed(3)}';

/// (230) هل سحب القطرة متفعّل في الكود؟ (مفتاحين const — مش حالة جهاز)
bool get dockDragEnabled => _AppDockState._kDropLens && _AppDockState._kDropDrag;

/// أيقونة الزرار + زي الـ SVG في الـ HTML (stroke-width 2.4)
const String _kPlusPath = r'<path d="M12 5v14M5 12h14"/>';

class AppDock extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onFab;
  /// true وقت السكرول: بنطفي بلور الشريط لحد ما السحب يخلص
  final ValueListenable<bool>? scrolling;
  const AppDock({
    super.key,
    required this.index,
    required this.onTap,
    required this.onFab,
    this.scrolling,
  });

  @override
  State<AppDock> createState() => _AppDockState();
}

class _AppDockState extends State<AppDock> with TickerProviderStateMixin {
  /// (231) مقاسات المرجع: شريط 64، ركن 32. القديم 68/30.
  static const double _barH = _kFloat231 ? _refBarH : 68;
  static const double _radius = _kFloat231 ? _refRadius : 30;
  static const double _fabD = 58;
  static const double _gap = 10;

  /// (223) مفتاح الرجوع: true = قطرة زجاج (عدسة)، false = فقاعة 219 المطليّة
  /// بالظبط زي ما كانت. لو العدسة مش نضيفة على الجهاز، خليها false وخلاص.
  static const bool _kDropLens = true;

  /// (227) مفتاح الرجوع للسحب: false = القطرة كبسولة ساكنة على التاب من غير
  /// سحب ولا تكبير (شكل 227 الأول). true = سحب الصباع بين التابات + تكبير
  /// القطرة وهي مسحوبة.
  static const bool _kDropDrag = true;

  /// (228) مفتاح رجوع الشريط: false = بلور عادي (BackdropFilter) من غير أي
  /// انكسار — الشكل اللي مينا طلبه. true = لينس 216 اللي كان (انكسار على
  /// الحرف). القطرة مش بتتأثر بالمفتاح ده.
  static const bool _kBarLens = false;

  /// أنيميشن التمطط (0.7s) — بيشتغل عند الوقوف على تاب
  late final AnimationController _liquid = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  /// (227) تكبير/تصغير القطرة مع السحب.
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: noAnim ? Duration.zero : const Duration(milliseconds: 180),
  );

  /// (227) انزلاق القطرة بين التابات (نفس منحنى الفقاعة القديمة .6s back-out).
  /// بقى متحكم فيه يدويًا بدل AnimatedPositioned عشان الحجم يتغيّر مع السحب
  /// من غير ما الأنيميشن الضمني يحاول يعمل أنيميشن للحجم كمان.
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: noAnim ? Duration.zero : const Duration(milliseconds: 600),
    value: 1,
  );

  /// (231) pressProgress من 0 لـ 1 بسبرينج حرج. هو اللي بيشغّل كل بصريات
  /// الكبسولة: وهو صفر مفيش عدسة ولا لمعة ولا فاصل لوني، سكريم بس.
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 0,
  );

  /// (231) مركز الكبسولة بالبكسل، بسبرينج 1000/1 (مفيش أوفرشوت). unbounded
  /// عشان القيمة بكسل مش 0..1.
  late final AnimationController _cx = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// (231) الرابر باند بتاع البانل: بيتجمّع مع السحب ويرجع لصفر بسبرينج
  /// 300/0.5، وبأقصى إزاحة 4px للشريط نفسه.
  late final AnimationController _panel = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// (232) سرعة السحب بالبكسل/ثانية. بتتستخدم مرتين: تشويه الكبسولة، وكرسعة
  /// ابتدائية للسبرينج وقت السيب (المرجع بيعمل كده ضمنيًا لأن Animatable بتاعة
  /// الموضع بتفضل شغالة أثناء السحب؛ إحنا كنا بنصفّر السرعة كل فريم).
  double _dragVpx = 0;
  double _lastDragX = 0;
  DateTime _lastDragT = DateTime.now();

  /// (232) هدف الكبسولة الحالي، و«في نص الطريق» (عشان فك الضغط يتعلّق على
  /// الوصول مش على نهاية الأنيميشن).
  double _cxTarget = 0;
  bool _settling = false;

  // (227) حالة السحب: مركز القطرة (from -> to بمنحنى _moveCurve)، ومقاسات
  // الشريط اللي بتتحسب في build، والتاب اللي تحت الصباع.
  double _fromCx = -1, _toCx = -1;
  double _slotW = 0, _barW = 0, _pad = 0;
  bool _dragging = false;
  int _hover = 0;

  bool get _dragOn => _kDropLens && _kDropDrag;

  @override
  void initState() {
    super.initState();
    // (231) زي release() في المرجع: الضغط بيفضل شغال لحد ما الكبسولة توصل
    // مكانها، وبعدها بيفك لوحده.
    _cx.addStatusListener((st) {
      if (st == AnimationStatus.completed) {
        _settling = false;
        if (!_dragging) _pressTo(0);
      }
    });
    // (232) فك الضغط لحظة الوصول الفعلي، مش بعد ما الأنيميشن «يخلص» رسميًا.
    _cx.addListener(_onCxTick);
  }

  @override
  void dispose() {
    dragActive = false;
    _liquid.dispose();
    _grow.dispose();
    _move.dispose();
    _press.dispose();
    _cx.dispose();
    _panel.dispose();
    super.dispose();
  }

  /// (231) ضغط/فك بسبرينج حرج (1000/1).
  void _pressTo(double v) {
    if (!_kSpring231) return;
    if (noAnim) {
      _press.value = v;
      return;
    }
    _press.animateWith(
        SpringSimulation(_kPressSpring, _press.value, v, _press.velocity));
  }

  /// (232) المرجع بيفك ضغط الكبسولة لما تكون فاضل مسافة 2.5% من مدى التابات
  /// (٣ تابات) = 7.5% من عرض تاب واحد. مش عند نهاية الأنيميشن: قبلها كان
  /// الضغط بيفضل شغال لحد ما السبرينج يوصل 0.001px، وده كان بيطوّل اللحظة.
  void _onCxTick() {
    if (!_kSpring231 || !_settling || _slotW <= 0) return;
    if ((_cx.value - _cxTarget).abs() <= .075 * _slotW) {
      _settling = false;
      if (!_dragging) _pressTo(0);
    }
  }

  /// (231) إزاحة البانل: 4px كحد أقصى، بمنحنى easeOut زي المرجع.
  double get _panelOffset {
    if (!_kSpring231 || _barW <= 0) return 0;
    final f = (_panel.value / _barW).clamp(-1.0, 1.0).toDouble();
    return 4 * f.sign * Curves.easeOut.transform(f.abs());
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  /// الشريط بقى 4 تابات بس (الـ + بره)، فترتيبهم بيتعكس في العربي.
  int _vis(int tab) => _rtl ? 3 - tab : tab;

  void _select(int i, {bool click = true, double v0 = 0}) {
    if (i == widget.index) {
      _pop();
      // ضغطة على التاب المفتوح أصلًا بتوصل للشل عشان يلفّ الشاشة لفوق (175)
      widget.onTap(i);
      return;
    }
    // (227) click:false من السحب — مفيش فيبرا جديدة في الدوك.
    if (click) HapticFeedback.selectionClick();
    _pop();
    // (231) زي activateTab في المرجع: الضغط بيبدأ قبل الحركة وبيفك لما توصل.
    _pressTo(1);
    _slideTo(i, v0: v0);
    widget.onTap(i);
  }

  /// مركز القطرة الحالي (نفس حساب الانزلاق).
  double get _cxNow => _kSpring231
      ? _cx.value
      : _fromCx +
          (_toCx - _fromCx) *
              _moveCurve.transform(_move.value.clamp(0.0, 1.0).toDouble());

  /// (227) انزلاق القطرة لمركز التاب i. (231) بسبرينج 1000/1 بدل المنحنى.
  /// (232) v0 = سرعة السيب بالبكسل/ثانية.
  void _slideTo(int i, {double v0 = 0}) {
    if (_slotW <= 0) return;
    final target = _pad + _slotW * (_vis(i) + 0.5);
    if (_kSpring231) {
      _cxTarget = target;
      _settling = true;
      if (noAnim) {
        _cx.value = target;
        _settling = false;
        _pressTo(0);
        return;
      }
      // لو السرعة بتشاور بعيد عن الهدف بنصفّرها، عشان الكبسولة ما ترتدش لورا.
      var v = v0;
      if (v != 0 && (target - _cx.value) * v < 0) v = 0;
      _cx.animateWith(SpringSimulation(
        _kPosSpring,
        _cx.value,
        target,
        v,
        snapToEnd: true,
        tolerance: _kSettleTol,
      ));
      return;
    }
    _fromCx = _toCx < 0 ? target : _cxNow;
    _toCx = target;
    _move.forward(from: 0);
  }

  /// (227) التاب اللي تحت إحداثي الصباع x (بإحداثيات الشريط).
  int _tabAt(double x) {
    if (_slotW <= 0) return widget.index;
    final v = ((x - _pad) / _slotW).floor().clamp(0, 3).toInt();
    return _rtl ? 3 - v : v;
  }

  void _dragStart(DragStartDetails d) {
    if (!_dragOn || _slotW <= 0) return;
    // (230) أثر فعلي للكولباك (مش الحالة): بيتقرا في كارت التشخيص.
    dragStartCount++;
    dragActive = true;
    lastDragAt = DateTime.now();
    final x = d.localPosition.dx.clamp(0.0, _barW).toDouble();
    setState(() {
      _dragging = true;
      _hover = _tabAt(x);
    });
    // القطرة بتلزق في الصباع فورًا (مفيش انزلاق أثناء السحب).
    _fromCx = _toCx = x;
    _move.value = 1;
    if (_kSpring231) {
      _cx.stop();
      _cx.value = x;
      _lastDragX = x;
      _lastDragT = DateTime.now();
      _dragVpx = 0;
      _settling = false;
      _pressTo(1);
    } else {
      _grow.forward();
    }
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    dragUpdateCount++;
    lastDragAt = DateTime.now();
    final x = d.localPosition.dx.clamp(0.0, _barW).toDouble();
    setState(() {
      _hover = _tabAt(x);
    });
    _fromCx = _toCx = x;
    if (_kSpring231) {
      // (232) سرعة بالبكسل/ثانية، متوسطة عشان ما ترفّش.
      final now = DateTime.now();
      final dt = now.difference(_lastDragT).inMicroseconds / 1e6;
      if (dt > .001) {
        final inst = (x - _lastDragX) / dt;
        _dragVpx = _dragVpx * .6 + inst * .4;
      }
      _lastDragX = x;
      _lastDragT = now;
      _cx.value = x;
      _panel.value =
          (_panel.value + (d.primaryDelta ?? d.delta.dx)).clamp(-_barW, _barW).toDouble();
    }
  }

  void _dragEnd() {
    if (!_dragging) return;
    dragEndCount++;
    dragActive = false;
    lastDragAt = DateTime.now();
    final tab = _hover;
    // (232) سرعة الصباع وقت السيب بتدخل السبرينج كسرعة ابتدائية، فالكبسولة
    // بتتحرك من أول فريم بدل ما تبدأ من صفر.
    final v0 = _kSpring231 ? _dragVpx : 0.0;
    setState(() => _dragging = false);
    if (_kSpring231) {
      // الضغط بيفضل شغال لحد ما الكبسولة توصل (زي release() في المرجع)؛
      // الـ listener اللي في initState هو اللي بيفكّه.
      _panel.animateWith(
          SpringSimulation(_kPanelSpring, _panel.value, 0, _panel.velocity));
    } else {
      _grow.reverse();
    }
    // نفس التاب: القطرة ترجع لمكانها بس. تاب تاني: نختاره من غير فيبرا.
    if (tab == widget.index) {
      _slideTo(tab, v0: v0);
    } else {
      _select(tab, click: false, v0: v0);
    }
    _dragVpx = 0;
  }

  void _pop() {
    if (!mounted || noAnim) return;
    _liquid.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final perf = a.perf;
    final dark = p.brightness == Brightness.dark;
    const keys = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];

    // (231) الهامش السفلي = 8 + إنست النظام، و28 لو مفيش إنست (زي المرجع).
    // الـ SafeArea تحت بتضيف الإنست نفسه، فإحنا بنزود 8 فوقه بس.
    final insetB = MediaQuery.paddingOf(context).bottom;
    final sidePad = _kFloat231 ? _refSide : 14.0;
    final bottomPad =
        _kFloat231 ? (insetB > 0 ? _refBottom : _refBottomNoInset) : 8.0;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, bottomPad),
        child: SizedBox(
          height: _barH + 10,
          child: LayoutBuilder(
            builder: (context, box) {
              final barW = box.maxWidth - _fabD - _gap;
              // (231) الكبسولة بتقعد في المساحة الداخلية للشريط بعد حشو 4.
              final pad = _kFloat231 ? _refPad : 0.0;
              final slotW = (barW - pad * 2) / 4;
              final bw = math.min(slotW + 6, 92.0);
              final bh = math.min(_barH - 8, 72.0);
              final cx = pad + slotW * (_vis(widget.index) + 0.5);
              // بنحشر الفقاعة جوه الشريط 2px عشان ما تطلعش بره الحرف المدوّر
              final left = math.max(2.0, math.min(barW - bw - 2, cx - bw / 2));
              // (227) مقاسات الشريط بتتخزن للسحب (_tabAt / _slideTo)، ومركز
              // القطرة الساكن بيتزامن مع التاب من غير ما نلمس الكنترولر في
              // نص الـ build: لو الشريط اتقاس أول مرة أو اتغير عرضه (دوران/
              // تاب اتغيّر من بره) بنحدّث المركز والكنترولر واقف على 1.
              _slotW = slotW;
              _barW = barW;
              _pad = pad;
              if (_toCx < 0) {
                _fromCx = _toCx = cx;
                if (_kSpring231) _cx.value = cx;
              } else if (!_dragging &&
                  !_settling &&
                  !(_kSpring231 ? _cx.isAnimating : _move.isAnimating) &&
                  ((_kSpring231 ? _cx.value : _toCx) - cx).abs() > .5) {
                // دوران أو تغيير تاب من بره: بنزامن المركز من غير أنيميشن.
                _fromCx = _toCx = cx;
                if (_kSpring231) _cx.value = cx;
              }

              // (189) بلور حقيقي تحت الشريط لما يكون مسموح (مش أداء منخفض و
              // التمويه مش مقفول) ومش في نص سكرول: المحتوى اللي وراه بيبقى
              // مموّه ناعم بدل ما يبان شارب من تحت تعبئة شفافة (الشبح اللي كان
              // بيبان كأنه خط/كتابة غريبة فوق الشريط).
              final canBlur = perf != Perf.low && blurScale > 0;
              // (213) زجاج سائل حقيقي: شادر انكسار بيقرا اللي ورا الشريط ويعرضه
              // متموّه ومقوّس على الحرف. بيشتغل على Impeller بس
              // (isShaderFilterSupported)، وبيتقفل من مفتاح «زجاج الدوك» أو
              // لو الأداء منخفض — ووقتها الشريط القديم بالظبط زي ما هو.
              // (215) البوابة بقت على ٣ شروط + شرط رابع: الشادر لازم يكون
              // اتحمّل فعلًا (glassShaderOk). من غير الشرط ده الباكدج بترجع
              // زجاج مثلّج (frost + tint من غير انكسار) وده اللي بيبان كأنه
              // شريط رمادي مموّه — نفس الشكل اللي اتشاف على الجهاز.
              // (229) الزجاج مفتاح مستقل عن التمويه: «قفل التمويه» مبيقفلش
              // الزجاج، و«قفل الزجاج» مبيقفلش البلور.
              // (233) مفتاح الدوك لوحده: الدوك هو السطح الوحيد اللي مينا
              // عايز الزجاج فيه، فبقى ليه مفتاح مستقل عن باقي الأسطح.
              final glassOn = kGlassDock && liquidGlass;
              final lensOn = glassOn &&
                  glassShaderOk &&
                  ImageFilter.isShaderFilterSupported;
              // (228) الشريط نفسه بلور عادي: مفيش شادر انكسار على الشريط.
              // القطرة بس (الساكنة والمسحوبة) هي اللي بتنكسر.
              // (229) مفتاحين مستقلين: «الزجاج السائل» = الانكسار بس،
              // و«التمويه» = البلور بس. الشريط بيفضل بلور عادي في الحالتين
              // (زجاج شغال أو مقفول) — اللي بيتغيّر مع الزجاج هو القطرة
              // والقوايم والشيتات. لو التمويه مقفول، مفيش بلور خالص.
              // (231) خامة المرجع: سطح @ 0.4 + بلور 4×blurScale + تشبّع 1.5.
              // أفتح بكتير من 50/84% بتاعتنا، وده اللي بيدّي العدسة حاجة
              // تكسرها. بتشتغل بس لما الزجاج شغال فعلًا؛ غير كده الشكل القديم
              // بالظبط.
              final Widget? refBar = (_kBarMat231 && lensOn && perf != Perf.low)
                  ? (widget.scrolling == null
                      ? _RefBar(
                          radius: _radius,
                          dark: dark,
                          surface: p.panel,
                          blurOn: canBlur,
                        )
                      : ValueListenableBuilder<bool>(
                          valueListenable: widget.scrolling!,
                          builder: (context, scrolling, _) => _RefBar(
                            radius: _radius,
                            dark: dark,
                            surface: p.panel,
                            // (235) البلور بيفضل شغال وقت السكرول.
                            blurOn: canBlur && (_kScrollBlur235 || !scrolling),
                          ),
                        ))
                  : null;
              final barGlass = (_kBarLens && lensOn)
                  ? _LensBar(radius: _radius, dark: dark)
                  : (refBar ??
                      (perf == Perf.low
                          ? _GlassBar(
                              radius: _radius,
                              perf: perf,
                              dark: dark,
                              pal: p,
                              blurOn: false,
                            )
                          : (widget.scrolling == null
                              ? _BlurBar(
                                  radius: _radius,
                                  dark: dark,
                                  blurOn: canBlur,
                                )
                              : ValueListenableBuilder<bool>(
                                  valueListenable: widget.scrolling!,
                                  builder: (context, scrolling, _) => _BlurBar(
                                    radius: _radius,
                                    dark: dark,
                                    blurOn: canBlur &&
                                        (_kScrollBlur235 || !scrolling),
                                  ),
                                ))));
              // (227) سحب الصباع بين التابات رجع. الضغط على تاب لسه شغال
              // (onTap على كل سلوت): مناور السحب بيكسب بس بعد 18px حركة
              // أفقية، فأي ضغطة عادية بتفضل ضغطة.
              final tabs = GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: _dragOn ? _dragStart : null,
                onHorizontalDragUpdate: _dragOn ? _dragUpdate : null,
                onHorizontalDragEnd: _dragOn ? (_) => _dragEnd() : null,
                onHorizontalDragCancel: _dragOn ? _dragEnd : null,
                child: AnimatedBuilder(
                  animation: _press,
                  builder: (context, _) => Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          // (290) قارئ الشاشة: التاب زرار باسم وحالة، والنص
                          // اللي جواه مستبعد عشان ما يتقريش مرتين.
                          child: Semantics(
                            button: true,
                            selected: i == (_dragging ? _hover : widget.index),
                            label: t(keys[i]),
                            excludeSemantics: true,
                            child: _Slot(
                            i: i,
                            label: t(keys[i]),
                            selected: i == (_dragging ? _hover : widget.index),
                            // (238) الأكسنت في الوضعين: كان `dark ? أبيض :
                            // الأكسنت`، فالعنصر المختار في الدارك كان بيطلع
                            // أبيض على كبسولة رمادية بدل ما يتلوّن زي اللايت.
                            accent: a.acc[0],
                            onGlass: lensOn,
                            press: _kSpring231 ? _press.value : 0,
                            onTap: () => _select(i),
                          ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
              // (231) البانل بيروح مع الصباع لحد 4px ويرجع بسبرينج.
              final tabsShifted = _kSpring231
                  ? AnimatedBuilder(
                      animation: _panel,
                      builder: (context, child) => Transform.translate(
                          offset: Offset(_panelOffset, 0), child: child),
                      child: tabs,
                    )
                  : tabs;

              // (234) كبسولة واحدة للوضعين: هي هي widget، اللي بيتغيّر رسم
              // الجسم جوّاها (عدسة أو تعبئة مسطّحة). بتتحط تحت التابات لما
              // تكون تعبئة (عشان الأيقونات ما تتصبغش) وفوقهم لما تكون عدسة
              // (عشان تقرا الأيقونات وتكسرها). الحركة من نفس السبرينج دايمًا.
              final Widget? capsule = _kDropLens
                  ? _DropLens(
                      barW: barW,
                      slotW: slotW,
                      barH: _barH,
                      pad: pad,
                      dark: dark,
                      glass: lensOn,
                      listenable: Listenable.merge(_kSpring231
                          ? <Listenable>[_cx, _press, _panel]
                          : <Listenable>[_move, _grow, _liquid]),
                      cxOf: () => _cxNow,
                      pressOf: () => _kSpring231
                          ? _press.value
                          : Curves.easeOutCubic.transform(
                              _grow.value.clamp(0.0, 1.0).toDouble()),
                      panelOf: () => _panelOffset,
                      velOf: () =>
                          _slotW <= 0 ? 0.0 : _dragVpx / _slotW / 10,
                      liquid: _liquid,
                    )
                  : null;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // 1) الزجاج + الفقاعة + التابات جوه نفس الشريط
                  Positioned(
                    left: _rtl ? _fabD + _gap : 0,
                    top: 0,
                    width: barW,
                    height: _barH,
                    child: _BarShell(
                      radius: _radius,
                      perf: perf,
                      dark: dark,
                      pal: p,
                      lens: _kBarLens && lensOn,
                      glass: barGlass,
                      // (234) الزجاج مقفول = نفس الكبسولة، تعبئة مسطّحة تحت
                      // التابات. _Bubble فضلت للرجوع بس (_kDropLens = false).
                      bubble: _kDropLens
                          ? (lensOn ? null : capsule)
                          : _Bubble(
                              tab: widget.index,
                              left: left,
                              width: bw,
                              height: bh,
                              top: (_barH - bh) / 2,
                              perf: perf,
                              dark: dark,
                              accent: a.acc[0],
                              liquid: _liquid,
                            ),
                      // (227) كبسولة زجاج: ساكنة بمقاس التاب، وبتكبر مع
                      // السحب وبتلزق في الصباع، وترجع تصغر لما يسيب.
                      drop: (lensOn && _kDropLens) ? capsule : null,
                      tabs: tabsShifted,
                    ),
                  ),
                  // 2) زرار الإضافة: دايرة لوحدها بره الشريط (شمال في العربي)
                  Positioned(
                    left: _rtl ? 0 : barW + _gap,
                    top: (_barH - _fabD) / 2,
                    width: _fabD,
                    height: _fabD,
                    child: Semantics(
                      button: true,
                      label: t('add_tx'),
                      child: _PlusCircle(
                      onTap: widget.onFab,
                      perf: perf,
                      dark: dark,
                      accent: a.acc[0],
                      accent2: a.acc.length > 1 ? a.acc[1] : a.acc[0],
                    ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// هيكل الشريط: ظل → زجاج (blur مرة واحدة) → فقاعة → أيقونات فوقها.
class _BarShell extends StatelessWidget {
  final double radius;
  final Perf perf;
  final bool dark;
  final Pal pal;
  final Widget glass, tabs;
  /// (220) الفقاعة المطليّة — بتبقى null في وضع الزجاج.
  final Widget? bubble;
  /// (220) عدسة القطرة — بترسم فوق التابات، وبتبقى null في الـfallback.
  final Widget? drop;
  /// (213) الزجاج من الشادر: الشادر بيقفل طبقة الـ repaint بنفسه، فمن غير
  /// RepaintBoundary حواليه (كان بيعزل الباكدروب عن الشادر).
  final bool lens;
  const _BarShell({
    required this.radius,
    required this.perf,
    required this.dark,
    required this.pal,
    required this.glass,
    required this.tabs,
    this.bubble,
    this.drop,
    this.lens = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                // (231) ظل المرجع: 10dp، أسود 10% فاتح / 20% غامق، من غير
                // إزاحة (Shadow(radius = 10.dp) في Compose إزاحته صفر).
                if (_kFloat231)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? .2 : .1),
                    blurRadius: _refShadow,
                    offset: Offset.zero,
                  )
                else
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? .55 : .12),
                    blurRadius: dark ? 30 : 34,
                    spreadRadius: -8,
                    offset: Offset(0, dark ? 10 : 14),
                  ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: lens
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: glass,
                )
              : RepaintBoundary(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: glass,
                  ),
                ),
        ),
        // (216) في وضع الزجاج بنقص الفقاعة على حدود الشريط: ظلها (blur 18)
        // كان بيسيح على بره الشريط ويبان كأنه بقعة فوق الزجاج الشفاف.
        if (bubble != null)
          Positioned.fill(
            child: lens
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: bubble!,
                  )
                : bubble!,
          ),
        Positioned.fill(child: tabs),
        // (220) القطرة فوق التابات: العدسة بتقرا الأيقونة والنص اللي تحتها
        // فبتكبّرهم وبتكسرهم على حرفها — وده الفرق الأساسي عن 217/219.
        // (228) IgnorePointer على الطبقة كلها: القطرة شفافة للمس مهما كان
        // اللي جواها، فالضغط والسحب بيروحوا للتابات تحتها.
        if (drop != null)
          Positioned.fill(child: IgnorePointer(child: drop!)),
      ],
    );
  }
}

/// (228) شريط ببلور عادي: BackdropFilter على اللي وراه + صبغة خفيفة (عشان
/// البلور يبان، مش سطح مصمت) + حرف رفيع + لمعة فوق. من غير أي شادر انكسار.
/// البلور بيتقفل مع «إيقاف التمويه»/الأداء المنخفض زي 189.
class _BlurBar extends StatelessWidget {
  final double radius;
  final bool dark;
  final bool blurOn;
  const _BlurBar({required this.radius, required this.dark, this.blurOn = false});

  @override
  Widget build(BuildContext context) {
    // من غير بلور، اللي ورا الشريط بيبان حاد — فنرفع الصبغة عشان التابات
    // تفضل مقروءة (نفس فكرة الشيتات في 226).
    // (295) الشريط بقى زجاج أشفّ زي الفقاعة: .50 كان بيغطي اللي وراه.
    final a = blurOn ? .30 : _refTintANoBlur; // (235) .84 كان بيسيب شبح
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? const Color(0xFF14141A).withValues(alpha: a)
            : Colors.white.withValues(alpha: a),
        borderRadius: BorderRadius.circular(radius),
        // (295) نفس حرف الفقاعة: خط أبيض رفيع بدل الخط الأسود الخفيف.
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? .30 : .65),
          width: 1.4,
        ),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          height: 1.2,
          margin: EdgeInsets.symmetric(horizontal: radius),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: dark ? .34 : .90),
                Colors.white.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
    if (!blurOn) return content;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18 * blurScale, sigmaY: 18 * blurScale),
      child: content,
    );
  }
}

/// (231) شريط المرجع: سطح @ 0.4 + بلور 4×blurScale + تشبّع 1.5، من غير حرف
/// مرسوم (اللمعة بس، 0.75). أفتح بكتير من _BlurBar (50%/84%) وده مقصود:
/// العدسة محتاجة محتوى تكسره.
class _RefBar extends StatelessWidget {
  final double radius;
  final bool dark;
  final Color surface;
  final bool blurOn;
  const _RefBar({
    required this.radius,
    required this.dark,
    required this.surface,
    this.blurOn = false,
  });

  @override
  Widget build(BuildContext context) {
    // (235) مفيش بلور وراه = تعبئة تكفي تستر النص (شوف _refTintANoBlur).
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: surface.withValues(alpha: blurOn ? _refTintA : _refTintANoBlur),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          height: 1.2,
          margin: EdgeInsets.symmetric(horizontal: radius),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: .75),
                Colors.white.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
    if (!blurOn) return content;
    // التشبّع جوه سلسلة الباكدروب زي colorControls في miuix: البلور الأول
    // وبعده مصفوفة التشبّع.
    return BackdropFilter(
      filter: ImageFilter.compose(
        outer: ColorFilter.matrix(_satMatrix(_refSat)),
        inner: ImageFilter.blur(
            sigmaX: _refBlur * blurScale, sigmaY: _refBlur * blurScale),
      ),
      child: content,
    );
  }
}

/// الزجاج نفسه: تعبئة (شبه معتمة شوية عشان الصفوف ما تبانش) + لمعة فوق + حرف.
class _GlassBar extends StatelessWidget {
  final double radius;
  final Perf perf;
  final bool dark;
  final Pal pal;
  final bool blurOn;
  const _GlassBar({required this.radius, required this.perf, required this.dark, required this.pal, this.blurOn = false});

  @override
  Widget build(BuildContext context) {
    // التعبئة: مرتفعة عشان صفوف الليست ما تبانش من ورا الشريط
    final base = switch (perf) {
      Perf.low => dark ? const Color(0xFF1C1C1F) : Colors.white,
      _ => dark
          ? const Color(0xFF1C1C1F).withValues(alpha: .92)
          : Colors.white.withValues(alpha: .92),
    };
    final rim = dark
        ? Colors.white.withValues(alpha: perf == Perf.low ? .16 : .30)
        : Colors.white.withValues(alpha: perf == Perf.low ? .60 : .95);

    final content = DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // لمعة من فوق زي radial-gradient(circle 160px at 50% -40%)
          if (perf != Perf.low)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.25),
                  radius: 1.15,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .20 : .70),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, 1],
                ),
              ),
            ),
          // تدرّج خفيف 150deg زي الـ CSS
          if (perf != Perf.low)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .10 : .30),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, .75],
                ),
              ),
            ),
          // حرف: 1px + لمعة داخلية على الحرف العلوي
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: rim, width: 1),
            ),
          ),
          if (perf != Perf.low)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 1.5,
                margin: EdgeInsets.symmetric(horizontal: radius),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0),
                      Colors.white.withValues(alpha: dark ? .45 : .95),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    // البلور تحت التعبئة: اللي ورا الشريط يتموّه، والتعبئة فوقه تظبط اللون.
    if (!blurOn) return content;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10 * blurScale, sigmaY: 10 * blurScale),
      child: content,
    );
  }
}

/// (213) الزجاج السائل الحقيقي: عدسة شادر بتحني اللي ورا الشريط على الحرف
/// وتعمل حرف مضيء وظل تلامس. الشكل والحرف والتوهج من الستايل؛ التعبئة
/// والتدرجات القديمة مش موجودة هنا لأن الانكسار هو اللي بيعمل الشغل.
/// من غير child: العدسة بترسم الزجاج بس، والفقاعة والتابات بيتحطوا فوقها في
/// _BarShell زي ما هما.
class _LensBar extends StatelessWidget {
  final double radius;
  final bool dark;
  const _LensBar({required this.radius, required this.dark});

  @override
  Widget build(BuildContext context) {
    // (216) بعد اللي اتشاف على الجهاز: الانكسار كان قوي والباند عريض لدرجة
    // إن ألوان اللي ورا الشريط اتلخبطت في الأطراف (باند أحمر في الآخر،
    // ولطخة زرقا في الحرف التحتاني). التعديل:
    //  - refractionIndex 1.45 -> 1.2: انحناء باين عند الحرف من غير ما يشدّ
    //    الألوان جوه الشريط.
    //  - refractionWidth 34 -> 18: الباند بقى عند الحرف بس، والنص بيسيب
    //    اللي وراه زي ما هو.
    //  - dispersion 3.2 -> 0: الفاصل اللوني (أحمر/أزرق) هو نص اللطخات
    //    الملونة. بيقف خالص، ولو عايزينه يرجع بيبقى 1.5 مش 3.2.
    //  - blur 2.2 -> 2.0، والصبغة 10% -> 8% أبيض (أقل رمادي).
    //  - الحرف المضيء والخط الرفيع زي ما هما (طلب: حرف ثابت وواضح).
    return Stack(
      fit: StackFit.expand,
      children: [
        LiquidGlassLens(
          style: LiquidGlassStyle(
            shape: LiquidGlassShape.roundedRectangle(cornerRadius: radius),
            refractionIndex: 1.2,
            refractionWidth: 18,
            // (229) بلور اللينس بيتقفل مع مفتاح «التمويه» — التمويه مفتاح
            // مستقل عن الزجاج، و«مفيش تمويه» معناها مفيش بلور في أي حاجة.
            blur: blurScale > 0 ? 2.0 : 0,
            saturation: 1.12,
            dispersion: 0,
            // (219) الزجاج دايمًا شفاف: صبغة أبيض/أسود خفيفة جدًا بس، من غير
            // أي لون — خيار «ملوّن» في شاشة لون الزجاج مش بيوصل للدوك خلاص.
            color: dark ? const Color(0x140C0C10) : const Color(0x14FFFFFF),
            specular: LiquidGlassLight.specular(
              thickness: 2.0,
              sharpness: 0.55,
              angle: 39,
              spread: 0.95,
              intensity: 1.6,
            ),
            glow: LiquidGlassLight.glow(
              thickness: 12,
              angle: 90,
              spread: 0.55,
              intensity: 0.6,
            ),
          ),
        ),
        // حرف واضح فوق الشادر: شادر الزجاج بياخد لون اللي وراه، فبيختفي على
        // خلفية بيضا أو سودا. الخط الرفيع ده هو اللي بيعرّف حدود الشريط في
        // الحالتين (رمادي غامق شوية في الفاتح، أبيض في الداكن) + لمعة رفيعة
        // فوق زي شريط آيفون.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: dark
                    ? Colors.white.withValues(alpha: .22)
                    : Colors.black.withValues(alpha: .07),
                width: 1,
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 1.2,
              margin: EdgeInsets.symmetric(horizontal: radius),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: dark ? .38 : .92),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// تاب: أيقونة الـ HTML + الاسم. المختار لونه أكسنت وبيقف شوية أكبر (1.12).
class _Slot extends StatefulWidget {
  final int i;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  /// (215) على الزجاج الشفاف لون p.mut بيبان باهت جدًا فوق اللي ورا الشريط،
  /// فبنستخدم نص أغمق شوية للتابات اللي مش مختارة. الشريط القديم زي ما هو.
  final bool onGlass;
  /// (231) pressProgress من الدوك: الأيقونة بتوصل 1.2 عند الضغط الكامل.
  final double press;
  const _Slot({
    required this.i,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.onGlass = false,
    this.press = 0,
  });

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  bool _down = false;

  Widget _icon(bool on, Color c) {
    switch (widget.i) {
      case 0:
        return AppIcon.raw(on ? kHomeFilled : kHomeOutline,
            size: 26, color: c, stroke: 1.7, filled: on);
      case 1:
        return PngIcon('nav_rep', size: 26, color: c);
      case 2:
        return PngIcon('nav_log', size: 26, color: c);
      default:
        return AppIcon.raw(on ? kGearFilled : kGearOutline,
            size: 26, color: c, stroke: 1.7, filled: on);
    }
  }

  Duration get _dur => Duration(milliseconds: noAnim ? 0 : 220);

  Widget _press(bool on, Widget child) => _kPress231 && widget.press > .002
      ? Transform.scale(
          scale: on ? 1.12 + (_refTabScale - 1.12) * widget.press : 1.0,
          child: child)
      : AnimatedScale(
          scale: on && !noAnim ? 1.12 : 1.0,
          duration: _dur,
          curve: Curves.easeOut,
          child: child,
        );

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final on = widget.selected;
    final c = on
        ? widget.accent
        : (widget.onGlass ? p.text.withValues(alpha: .82) : p.mut);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !noAnim ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // (252) التاب الجديد بيكبر ويمتلي لون التطبيق في ٢٢٠ مللي، واللي
            // قبله بيرجع رمادي واسمه بيبهت — نفس المدة على الحجم واللون والاسم.
            _press(
              on,
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: c),
                duration: _dur,
                builder: (ctx, cc, __) => AnimatedCrossFade(
                  firstChild: _icon(false, cc ?? c),
                  secondChild: _icon(true, cc ?? c),
                  crossFadeState:
                      on ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  duration: _dur,
                  sizeCurve: Curves.easeOut,
                ),
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: _dur,
              style: TextStyle(
                fontSize: 11,
                height: 1.0,
                fontWeight: FontWeight.w600,
                color: c,
              ),
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الفقاعة: كبسولة ورا التاب المختار، بتنزلق .6s back-out وبتتمطط لما تقف.
/// من غير فلتر (v6.2): أبيض واضح في الزجاج، وأكسنت خفيف في الأداء المنخفض
/// زي fallback الـ HTML نفسه.
class _Bubble extends StatelessWidget {
  final int tab;
  final double left, top, width, height;
  /// مش بيغيّر شكل الفقاعة (نفس الشكل في High/Mid/Low) — سايبه للتوافق
  final Perf perf;
  final bool dark;
  final Color accent;
  final AnimationController liquid;
  const _Bubble({
    required this.tab,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.perf,
    required this.dark,
    required this.accent,
    required this.liquid,
  });

  @override
  Widget build(BuildContext context) {
    // نفس شكل الكبسولة في كل مستويات الأداء (البلور اللي كان بيفرق اتشال في
    // v6.2، فالمنخفض بقى يقدر يستخدم نفس التدرّج والحرف واللمعة)
    final Color fillA = dark ? Colors.white.withValues(alpha: .16) : Colors.white.withValues(alpha: .95);
    final Color fillB = dark ? Colors.white.withValues(alpha: .06) : Colors.white.withValues(alpha: .72);
    final Color rim = dark ? Colors.white.withValues(alpha: .34) : Colors.white.withValues(alpha: .90);

    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [fillA, fillB],
        ),
        border: Border.all(color: rim, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .30 : .14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // inset 0 1px 1px rgba(255,255,255,.55)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 1.2,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withValues(alpha: dark ? .40 : .90),
                ),
              ),
            ),
            // inset 0 -6px 12px rgba(120,150,255,.2)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: height * .38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      accent.withValues(alpha: dark ? .20 : .16),
                      accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        AnimatedPositioned(
          duration: const Duration(milliseconds: 600),
          curve: _moveCurve,
          left: left,
          top: top,
          width: width,
          height: height,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: liquid,
              builder: (context, child) {
                final s = _liquidScale(liquid.value);
                return Transform.scale(scaleX: s.$1, scaleY: s.$2, child: child);
              },
              child: body,
            ),
          ),
        ),
      ],
    );
  }
}

/// (220) قطرة الزجاج: عدسة حقيقية فوق التابات (كبسولة من 227).
///
/// مش فقاعة مطليّة: الشادر بيقرا الأيقونة والنص اللي تحتها في نفس الطبقة،
/// بيكبّرهم ([LiquidGlassStyle.magnification]) وبيكسرهم على الحرف
/// (refractionIndex / refractionWidth) مع فاصل لوني رفيع (dispersion) وحرف
/// لامع رفيع — نفس فكرة الفيديو المرجعي.
///
/// (227) الشكل بقى كبسولة: ساكنة = عرض تاب واحد بالظبط × 50، ومسحوبة =
/// عرض التاب + 34 (بحد أقصى 108) × 62، وجوّه الشريط من غير بروز.
/// (228) نص القطر 18 (سكويركل زي الودجت) مش نص الارتفاع: جناب مستقيمة
/// وطرفين مدوّرين — مينا: «مش دايرة، عايزها بحواف مدوّرة زي الودجت».
/// بترسم فوق التابات عشان تقرا الأيقونات، و`IgnorePointer` عشان الضغط
/// والسحب يفضلوا على التابات.
class _DropLens extends StatelessWidget {
  /// (231) عرض الشريط، عرض التاب، ارتفاع الشريط، والحشو الداخلي.
  final double barW, slotW, barH, pad;
  final bool dark;
  /// (234) مفتاح الزجاج: بيحدد رسم الجسم بس (عدسة ولا تعبئة مسطّحة).
  /// الحركة كلها — السبرينج والضغط والتمطط والهندسة — واحدة في الحالتين.
  final bool glass;
  /// اللي الكبسولة بتسمعه: في 231 (cx + press + panel)، وفي القديم
  /// (move + grow + liquid).
  final Listenable listenable;
  final double Function() cxOf, pressOf, panelOf, velOf;
  final AnimationController liquid;
  const _DropLens({
    required this.barW,
    required this.slotW,
    required this.barH,
    required this.pad,
    required this.dark,
    required this.glass,
    required this.listenable,
    required this.cxOf,
    required this.pressOf,
    required this.panelOf,
    required this.velOf,
    required this.liquid,
  });

  // بارامترات العدسة — كلها في مكان واحد للتظبيط من غير لمس الجسم.
  // (223) بعد اللي اتشاف على الجهاز: القطرة كانت حلقة زرقا سميكة والنص
  // تحتها مبقى مقروء. السبب: dispersion عالي (حلقة قوس قزح + شبح أزرق على
  // الأيقونة والنص) + تكبير 1.18 (النص بيتضاعف) + باند كسر 22px (نص نصف
  // القطر، فبيوصل للنص) + بلور 0.6 (العدسة كانت بتضبب بدل ما تكبّر).
  // الرجوع بقى لعدسة هادية زي الشريط: كسر رفيع عند الحرف بس، من غير فاصل
  // لوني، من غير بلور، ومن غير تكبير خالص (1.0).
  // (227) بقى فيها حالتين: ساكنة = باند 4px من غير فاصل لوني خالص (هدوء)،
  // ومسحوبة = باند 6px + فاصل 0.8 (اللينس الكامل زي الصورة اللي بعتها).
  static const double _mag = 1.0; // 1.18 -> 1.0 (من غير تكبير: النص حاد)
  static const double _refrIdx = 1.2; // 1.6 -> 1.2 (نفس قوة كسر الشريط)
  static const double _refrW = 6; // 22 -> 8 -> 6 (باند رفيع عند الحرف)
  static const double _refrWRest = 4; // ساكنة: أرفع، فتبان هادية
  static const double _disp = 0.8; // 2.5 -> 0 -> 0.8 (بس وقت السحب)
  static const double _blur = 0; // 0.6 -> 0 (العدسة بتكبّر مش بتضبب)

  // (230) الصبغة زي ما هي بالظبط (alpha 6/255 ≈ 2.4%)، بس بقت const عشان
  // سطر التشخيص يقرا نفس الرقم بدل ما نكتبه بالإيد تاني.
  static const Color _tintLight = Color(0x06FFFFFF);
  static const Color _tintDark = Color(0x060C0C10);

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: listenable,
          builder: (context, _) {
            final t = pressOf();
            final cx = cxOf() + panelOf();
            // (231) الكبسولة = عرض تاب واحد بالظبط × 56، مش بتكبر في العرض.
            final w = _kFloat231
                ? slotW
                : math.min(slotW + _dropWBig * t, _dropWMax);
            final h = _kFloat231 ? _dropH : _dropH + (_dropHBig - _dropH) * t;
            final edge = pad + 1;
            final left = math.max(edge, math.min(barW - w - edge, cx - w / 2));
            double sx, sy;
            if (!glass && !_kFlatPress236) {
              // (236) المرجع: في الفرع غير الزجاجي مفيش layerBlock — لا
              // تكبير ضغط ولا تمطط بالسرعة. الكبسولة بمقاسها وبتتحرك بس.
              sx = 1;
              sy = 1;
            } else if (_kFloat231) {
              // (231) تكبير الضغط 1.393 (78/56) × تشويه السرعة، زي layerBlock
              // في المرجع: بتتمطط في اتجاه الحركة وتتضغط في العمودي.
              final sc = 1 + (_refPressScale - 1) * t;
              final v = velOf();
              sx = sc / (1 - (v * .75).clamp(-.2, .2));
              sy = sc * (1 - (v * .25).clamp(-.2, .2));
            } else {
              final sq = _liquidScale(liquid.value);
              sx = sq.$1;
              sy = sq.$2;
            }
            return Positioned(
              left: left,
              top: (barH - h) / 2,
              width: w,
              height: h,
              child: IgnorePointer(
                child: Transform.scale(
                  scaleX: sx,
                  scaleY: sy,
                  child: _body(t),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// (231) جسم الكبسولة. وقت الراحة: سكريم مسطّح بس، مفيش عدسة ولا حرف ولا
  /// لمعة ولا فاصل لوني. كل البصريات بتبدأ مع الضغط.
  ///
  /// (234) الزجاج مقفول = نفس الكبسولة (نفس السبرينج ونفس اتباع الصباع) بس
  /// بتعبئة مسطّحة بدل العدسة: مفيش عدسة ومفيش سكريم ومفيش لمعة.
  ///
  /// (236) التكبير والتمطط بيتشالوا في الوضع ده (شوف _kFlatPress236) — ده
  /// اللي المرجع بيعمله في فرعه غير الزجاجي: مفيش layerBlock خالص، فمفيش
  /// تكبير ضغط ولا تمطط بالسرعة. والتعبئة بقت رمادي محايد بدل أكسنت 15%:
  /// ده انحراف مقصود عن المرجع (المرجع بيلوّنها accentColor 15%) لأن مينا
  /// شافها زرقا ومش واقعية وطلب رمادي.
  Widget _body(double p) {
    if (!glass) {
      // (236) رمادي محايد بدل الأكسنت: المرجع بيلوّنها accentColor 15%،
      // ومينا شافها زرقا ومش واقعية وطلب رمادي — ده الفرق الوحيد عن المرجع.
      return DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? _refFlatDark : _refFlatLight,
          borderRadius: BorderRadius.circular(_dropR),
        ),
      );
    }
    if (!_kPress231) return _lens(p);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? Colors.white : Colors.black)
                .withValues(alpha: _refScrim * (1 - p)),
            borderRadius: BorderRadius.circular(_dropR),
          ),
        ),
        if (p > .002) Positioned.fill(child: _lensPressed(p)),
      ],
    );
  }

  /// (231) عدسة الضغط: باند 10×p، إزاحة 14×p (بتتحوّل لـ index)، فاصل 0.5×p،
  /// لمعة شفافيتها = p، من غير صبغة (السكريم هو اللي بيرسم الجسم).
  Widget _lensPressed(double p) {
    return LiquidGlassLens(
      style: LiquidGlassStyle(
        shape: LiquidGlassShape.roundedRectangle(cornerRadius: _dropR),
        refractionIndex: _idxFor(_refAmount * p),
        refractionWidth: _refBand * p,
        // depthEffect في المرجع بيلوي النص كمان؛ هنا التكبير البسيط هو أقرب
        // حاجة ليه في الباكدج.
        magnification: 1 + .02 * p,
        dispersion: _refDisp * p,
        saturation: 1.08,
        blur: 0,
        color: const Color(0x00000000),
        specular: LiquidGlassLight.specular(
          thickness: 1,
          sharpness: .72,
          angle: 39,
          spread: .95,
          intensity: 2 * p,
        ),
        glow: LiquidGlassLight.glow(
          thickness: 5,
          angle: 90,
          spread: .5,
          intensity: .28 * p,
        ),
      ),
    );
  }

  /// العدسة نفسها: نص القطر = نص الارتفاع، فجنابها مستقيمة وطرفيها مدوّرين.
  Widget _lens(double t) {
    return LiquidGlassLens(
      style: LiquidGlassStyle(
        shape: LiquidGlassShape.roundedRectangle(cornerRadius: _dropR),
        refractionIndex: _refrIdx,
        refractionWidth: _refrWRest + (_refrW - _refrWRest) * t,
        magnification: _mag,
        dispersion: _disp * t,
        saturation: 1.08,
        blur: _blur,
        // صبغة شبه صفر: القطرة عدسة مش زجاج ملوّن. (223) 6% بدل 10% لأن
        // القطرة فوق الشريط، فبتقرا زجاج فوق زجاج وبتتقلب لبن.
        color: dark ? _tintDark : _tintLight,
        specular: const LiquidGlassLight.specular(
          thickness: 1.6,
          sharpness: 0.72,
          angle: 39,
          spread: 0.95,
          intensity: 1.9,
        ),
        glow: const LiquidGlassLight.glow(
          thickness: 5,
          angle: 90,
          spread: 0.5,
          intensity: 0.28,
        ),
      ),
    );
  }
}

/// زرار + : دايرة لوحدها بره الشريط، شمال في العربي ويمين في الإنجليزي.
class _PlusCircle extends StatefulWidget {
  final VoidCallback onTap;
  final Perf perf;
  final bool dark;
  final Color accent, accent2;
  const _PlusCircle({
    required this.onTap,
    required this.perf,
    required this.dark,
    required this.accent,
    required this.accent2,
  });

  @override
  State<_PlusCircle> createState() => _PlusCircleState();
}

class _PlusCircleState extends State<_PlusCircle> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final glassy = widget.perf != Perf.low;
    final fill = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.accent.withValues(alpha: glassy ? .94 : 1),
            widget.accent2.withValues(alpha: glassy ? .82 : 1),
          ],
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !noAnim ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ظل الأكسنت زي 0 10px 22px rgba(acc,.42)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: glassy
                    ? [
                        BoxShadow(
                          color: widget.accent.withValues(alpha: .42),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ]
                    : null,
              ),
            ),
            ClipOval(child: fill),
            // حرف زجاج
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: widget.dark ? .30 : .65),
                  width: 1.4,
                ),
              ),
            ),
            // inset 0 2px 3px rgba(255,255,255,.45)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 1.4,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withValues(alpha: .45),
                ),
              ),
            ),
            Center(
              child: AppIcon.raw(_kPlusPath, size: 26, color: Colors.white, stroke: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// نفس keyframes liquid: 1 -> 1.18/.86 -> .95/1.07 -> 1.03/.98 -> 1
(double, double) _liquidScale(double v) {
  if (v <= 0) return (1, 1);
  if (v < 0.22) {
    final k = v / 0.22;
    return (1 + 0.18 * k, 1 - 0.14 * k);
  }
  if (v < 0.52) {
    final k = (v - 0.22) / 0.30;
    return (1.18 + (0.95 - 1.18) * k, 0.86 + (1.07 - 0.86) * k);
  }
  if (v < 0.78) {
    final k = (v - 0.52) / 0.26;
    return (0.95 + (1.03 - 0.95) * k, 1.07 + (0.98 - 1.07) * k);
  }
  final k = (v - 0.78) / 0.22;
  return (1.03 + (1 - 1.03) * k, 0.98 + (1 - 0.98) * k);
}

/// (231) مصفوفة تشبّع زي saturate() في CSS (4×5، 20 قيمة) — نفس أرقام
/// luminance بتاعة CSS، وبتتستخدم في _RefBar جوه سلسلة الباكدروب.
List<double> _satMatrix(double s) {
  final r = (1 - s) * .213;
  final g = (1 - s) * .715;
  final b = (1 - s) * .072;
  return <double>[
    r + s, g, b, 0, 0, //
    r, g + s, b, 0, 0, //
    r, g, b + s, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}
