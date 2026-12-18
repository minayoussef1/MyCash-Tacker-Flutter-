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
import '../core/theme/tokens.dart';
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
const bool _kPress231 = true;
const bool _kSpring231 = true;

const double _refBarH = 68; // (339) هندسة 217: الشريط 68 مش 64
const double _refPad = 10; // (345) 0 -> 10: حشو في آخر الشريط
const double _refRadius = 30; // (339) ركن 217
const double _refSide = 14; // (339) هامش 217 الجانبي
const double _refBottom = 8; // 8 + إنست النظام
const double _refBottomNoInset = 28; // 28 لما مفيش إنست

/// (339) مساحة الدوك تحت أي شاشة: هندسة 217/234 — الإنست + الهامش (8 أو 28)
/// + الشريط 68 + 10 + 16.
double dockClearance(double inset) {
  final bottomPad = inset > 0 ? _refBottom : _refBottomNoInset;
  return inset + bottomPad + _refBarH + 10 + 16;
}
// (345) كسر خفيف وقت الراحة: اسم التاب اللي تحت الكبسولة يبان مكسور جواها
// بدل ما يتغطى بسطح مسطح. 16/5 = انكسار بسيط (idx ≈ 1.03).
// (339) 234 كان 78/56 = 1.3929. على هندسة 217 الكبسولة 80.25 عند السكون
// (slot 74.25 + 6)، و1.3929 بتوصلها 111.8 وتخش على تاب الجنب. 1.10 بتوصلها
// 88.3 وتفضل بعيدة عن أيقونة الجنب.
const double _refTabScale = 1.2; // lerp(1, 1.2, pressProgress)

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
/// (380) الكبسولة بقت ورا الأيقونة بس: 30pt على قد الأيقونة المكبّرة (26 × 1.12
/// = 29.1) و1pt فاصل قبل النص. كانت 50 ومركزها مركز الشريط، فكانت بتغطي
/// النص — «الرئيسية» كان بيقع جوه الكبسولة ومقطوع في الدارك.
/// (380) الكبسولة = الأيقونة المكبّرة (26 × 1.12 = 29.12) + 5pt هوى على كل
/// ناحية = 39.12 ≈ 39. الرقم ده مربوط بـ_kSlotTop: مركز الكبسولة = مركز
/// الأيقونة، وقاعها لازم يفضل فوق النص (النص بيبدأ عند 51).
const double _kPillH = 56;
const double _dropH = _kFloat231 ? _kPillH : 50;
// (403) نص القطر بقى متحدّد المركز مع الشريط: الشريط 68 بنص قطر 30،
// والكبسولة 56 جواه (إنست 6)، فنص قطرها 30-6 = 24. الـ18 كان بيعمل
// ركن تاني جوه ركن الشريط فبيتقروا كبسولتين.
const double _dropR = _kFloat231 ? _refRadius - 6 : 18;

/// مقاسات 227 القديمة — بتتستخدم بس لو _kPress231 اتقفل.
/// (380) توزيع التاب عموديًا جوه الشريط (68):
/// 12.5 فوق + أيقونة 26 + 12.5 فاصل + نص 11 + 6 تحت = 68.
/// الكبسولة 39 ومركزها مركز الأيقونة (25.5)، فبتقعد 6..45، والنص بيبدأ عند
/// 51 — 6pt هوى. الأرقام دي مقاسة من الستيل مش مقدّرة.
const double _kIconGap = 5;

const double _dropHBig = 62;
const double _dropWBig = 34;
const double _dropWMax = 108;

/// (231) تحويل «إزاحة 14px» بتاعة المرجع إلى refractionIndex بتاع الباكدج.
/// المرجع بيزيح الإحداثي بمقدار refractionAmount * pressProgress مباشرة.
/// الباكدج بيحسب الإزاحة من Snell: |refr.xy| = sqrt(1 - 1/n²) وبيضربها في
/// travel = REFRACTION_DEPTH_LOGICAL_PX (70 في شيدره) × zoneT. يعني أقصى
/// إزاحة = 70 * sqrt(1 - 1/n²)، ومنها n = 1 / sqrt(1 - (a/70)²).

/// (230/231) تشخيص: أرقام الكبسولة زي ما هي في الكود، مش مكتوبة بالإيد.
String dockLensDiag() =>
    // (341) الحالة اللي بتقرر إذا كانت العدسة شغالة أصلًا — كانت بتتقفل
    // بصمت من غير ما حد يعرف ليه.
    'glass ${liquidGlass ? 'on' : 'off'} · '
    'shader ${glassShaderOk ? 'loaded' : 'MISSING'} · '
    'filter ${ImageFilter.isShaderFilterSupported ? 'ok' : 'NO'} · '
    'why ${glassFailReason.isEmpty ? '-' : glassFailReason} · '
    // (403) الكبسولة بقت تعبئة مصمتة تحت التابات، مفيش بلور فيها.
    'pill solid';

/// (230) هل سحب القطرة متفعّل في الكود؟ (مفتاحين const — مش حالة جهاز)
bool get dockDragEnabled => _AppDockState._kDropLens && _AppDockState._kDropDrag;


class AppDock extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;
  /// true وقت السكرول: بنطفي بلور الشريط لحد ما السحب يخلص
  final ValueListenable<bool>? scrolling;
  const AppDock({
    super.key,
    required this.index,
    required this.onTap,
    this.scrolling,
  });

  @override
  State<AppDock> createState() => _AppDockState();
}

class _AppDockState extends State<AppDock> with TickerProviderStateMixin {
  /// (231) مقاسات المرجع: شريط 64، ركن 32. القديم 68/30.
  static const double _barH = _kFloat231 ? _refBarH : 68;
  static const double _radius = _kFloat231 ? _refRadius : 30;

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
  // (339) الشريط بقى عدسة حقيقية بتكبّر اللي وراه (217)، والقطرة من 234
  // بتكسر اللي جوه الشريط. الطبقتين مع بعض زي ما مينا وصفهم.
  static const bool _kBarLens = true;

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
              // (406) مفيش زرار + خلاص: الشريط بقى بعرض المساحة كلها.
              final barW = box.maxWidth;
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
              // (341) لو العدسة مش شغالة (شادر مش متاح أو مش محمّل) الشريط
              // بيرجع لتعبئة 217 شبه المصمتة — بلور بلا انكسار كان بيبان
              // «زجاج ناقص» على الجهاز، وده اللي مينا شافه في الفيديو.
              final barGlass = (_kBarLens && lensOn)
                  ? _LensBar(radius: _radius, dark: dark)
                  : _GlassBar(
                        radius: _radius,
                        perf: perf,
                        dark: dark,
                        pal: p,
                        blurOn: false,
                      );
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
                          // (339) 290: التاب زرار باسم وحالة، والنص اللي جواه
                          // مستبعد عشان ما يتقريش مرتين.
                          child: Semantics(
                            button: true,
                            selected: i == (_dragging ? _hover : widget.index),
                            label: t(keys[i]),
                            excludeSemantics: true,
                            child: _Slot(
                              i: i,
                              label: t(keys[i]),
                              selected: i == (_dragging ? _hover : widget.index),
                              // (379) التاب المختار بلون الأكسنت في الوضعين:
                              // كان بيبقى أبيض في الداكن، فكان بيقرا رمادي
                              // على الشريط الغامق. لو الأزرق طلع عالي على
                              // الأسود، الحل درجة أهدى من نفس الأكسنت مش
                              // إلغاء الصبغة.
                              accent: a.acc[0],
                              onGlass: lensOn,
                              press: _kSpring231 ? _press.value : 0,
                              // (450) المختار بيتقري جوه العدسة بس.
                              hidden: lensOn && i == widget.index,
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
                      minW: _lensMinW(t, keys, context, slotW),
                      // (450) العدسة بتحمل وش التاب المختار جواها، والصف
                      // بيخفي نسخته (hidden فوق) — نسخة واحدة على الشاشة.
                      content: lensOn
                          ? IgnorePointer(
                              child: SizedBox(
                                width: slotW,
                                height: _barH,
                                child: _Slot(
                                  i: widget.index,
                                  label: t(keys[widget.index]),
                                  selected: true,
                                  accent: a.acc[0],
                                  onTap: () {},
                                  onGlass: true,
                                ),
                              ),
                            )
                          : null,
                      barW: barW,
                      slotW: slotW,
                      barH: _barH,
                      pad: pad,
                      dark: dark,
                      glass: lensOn,
                      accent: a.acc[0],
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
                    left: 0,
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
                      // (344) التعبئة تحت التابات دايمًا، والعدسة فوقهم لوحدها.
                      bubble: _kDropLens
                          ? capsule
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
                      tabs: tabsShifted,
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
                    // (403) كان ١٢ ضباب و١٢٪ فاتح: هالة رمادية واسعة على
                    // صفحة فاتحة. بقى ١٠ و١٠٪ زي توكن الظل الواحد.
                    // (407) إزاحة صفر كانت بتخلي الظل تحت الجسم المصمت
                    // بالكامل (مفيش هالة إلا من البلور). 3dp تحت + 12%
                    // عشان الشريط يبان طالع عن الصفحة الفاضية.
                    // (432) كان ضباب ١٠ وإزاحة ٣ و١٢٪: الظل بيقع كشريط
                    // رمادي حاد تحت الحرف الشمال. بقى ٢٦ ضباب بإزاحة ٦ و
                    // ٨٪، فالانحدار ناعم من غير حرف.
                    color: Colors.black.withValues(alpha: dark ? .30 : .08),
                    blurRadius: 26,
                    offset: const Offset(0, 6),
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
        // (403) جسم الشريط: تعبئة شبه مصمتة + حرف رفيع، تحت الزجاج دايمًا.
        // على الجهاز الشادر بيرسم طبقة شفافة من غير بلور، فالإعدادات كانت
        // بتتقري من ورا الشريط. القاعدة بقت: الزجاج بيزوّد على جسم مصمت،
        // مش هو الجسم. من غير شادر الشريط بيفضل شريط، مش خرقة في الصفحة.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              // (406) الجسم بيتغيّر مع الزجاج: مصمت 91% لما الزجاج مقفول
              // أو الشادر مش محمّل (عشان الشريط يفضل شريط لو الشادر رجّع
              // شفاف)، وخفيض 22% لما الزجاج شغال فعلًا عشان الانكسار يبان
              // والفرق بين on/off يبقى مرئي. الحرف الشعرة في الحالتين.
              color: lens
                  ? (dark ? const Color(0x4D000000) : const Color(0x38FFFFFF))
                  : (dark ? const Color(0xEB1C1C1E) : const Color(0xE8FFFFFF)),
              borderRadius: BorderRadius.circular(radius),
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
        // (407) طبقة المادة: الحرف الشعرة + لمعة الحرف العلوي.
        // ليه فوق الزجاج؟ لأن الشادر بيرسم جسمه وحرفه بنفسه، فحرف تحته
        // كان بيتغطى. وليه أصلًا؟ لأن الدوك واقف على الرئيسية اللي وراها
        // لون واحد: الزجاج فوق حقل ساكن بيعكس نفس اللون اللي بيبنيه، فمفيش
        // حاجة تتكسر. اللي بيقول «مادة» في الحالة دي أربع حاجات: الحرف،
        // اللمعة اللي فوق، فرق اللون عن الصفحة، والظل. التلاتة الأولى هنا.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: dark
                      ? const Color(0x3DFFFFFF)
                      : const Color(0x3D3C3C43),
                  // (407) 0.5 -> 0.8: عند جسم ٢٢٪ الخط الشعرة كان بيبان
                  // ٩٪ أغمق من الصفحة بس، مش كفاية يقرا كحرف.
                  width: 0.8,
                ),
              ),
            ),
          ),
        ),
        // لمعة الحرف العلوي: خط رفيع 1dp + تدرّج 12dp تحته. مش جزء من
        // الشادر، فبتبان حتى لو الشادر رجّع شفاف.
        Positioned(
          left: radius * .6,
          right: radius * .6,
          top: 0.5,
          height: 13,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(radius * .6),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .16 : .70),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // (216) في وضع الزجاج بنقص الفقاعة على حدود الشريط: ظلها (blur 18)
        // كان بيسيح على بره الشريط ويبان كأنه بقعة فوق الزجاج الشفاف.
        // (450) مع العدسة الكبسولة بتترسم فوق التابات: الشادر بيقرا اللي
        // تحته، فلو التابات فوقه مش هيشوفها أبدًا. من غير العدسة تفضل
        // تحتهم زي ما هي (تعبئة مسطحة).
        if (bubble != null && !lens)
          Positioned.fill(
            child: bubble!,
          ),
        // (403) التابات فوق الكبسولة دايمًا. الطبقة اللي كانت فوقهم (عدسة
        // القطرة) كانت بلور + صبغة أبيض ٤٢–٦٢٪، فبتغطّي الأيقونة والنص
        // المختارين وتخلّيهم لطخة. الكبسولة بقت تعبئة تحتهم، زي أبل.
        Positioned.fill(child: tabs),
        if (bubble != null && lens)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: bubble!,
            ),
          ),
      ],
    );
  }
}

/// مصفوفة تشبّع زي saturate() في CSS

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
/// (445) عدسة الفقاعة: نفس عدسة الشريط، بمقاس الكبسولة.
///
/// الانكسار هو اللي بيكسر اللي ورا الفقاعة. التكبير 1.0 عن قصد: التكبير
/// (كان 1.18) هو اللي كان بيعيد رسم أسماء التابات جوه الكبسولة فتتقري مرتين
/// وتتقطّع وانت بتسحب (٣٧٩). الفاصل اللوني صفر، والبلور صفر: اللي ورا
/// الفقاعة هو زجاج الشريط نفسه، وبلور زيادة عليه بيبقى لبن مش زجاج (٤٠٣).
@visibleForTesting
LiquidGlassStyle bubbleLensStyle(double radius, bool dark) => LiquidGlassStyle(
      shape: LiquidGlassShape.roundedRectangle(cornerRadius: radius),
      // (450) القطرة بتكبّر وبتكسر اللي جواها فعلاً: المحتوى المختار بيتحط
      // جوه العدسة كـ child، فالتكبير بقى حقيقي (١٫١٨) والانكسار باند ١٢
      // والفاصل اللوني ٠٫٦ — ده اللي بيخلي العين تقرا ماء مش زجاج مصنفر.
      refractionIndex: 1.12,
      refractionWidth: 12,
      magnification: 1.18,
      blur: 0,
      saturation: 1.06,
      dispersion: 0.35,
      color: dark ? const Color(0x331C1C1E) : const Color(0x2EFFFFFF),
      specular: LiquidGlassLight.specular(
        thickness: 0.9,
        sharpness: 0.35,
        angle: 39,
        spread: 1.0,
        intensity: 1.0,
      ),
      glow: LiquidGlassLight.glow(
        thickness: 12,
        angle: 90,
        spread: 0.55,
        intensity: 0.22,
      ),
    );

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
            // (339) التكبير ده هو اللي بيخلّي أيقونة الصفحة اللي ورا الشريط
            // تبان متكبّرة ومتشوّهة زي ما في صورة مينا. الباند اتوسّع من 18
            // لـ26 والتينت فضل 8% عشان اللي ورا يبان.
            // (344) من 1.35/26/1.12 إلى 1.15/12/1.0: التكبير كان بيعمل نص
            // مكرر ورا الشريط، والباند العريض كان بيوصّل الكسر للنص نفسه.
            // التينت اتزوّد من 8% لـ26% عشان اللي ورا يتهدّ شوية بدل ما
            // يتقري، والشريط يبقى له جسم.
            refractionIndex: 1.08,
            refractionWidth: 10,
            magnification: 1.0,
            // (229) كان البلور بيتقفل مع مفتاح «التمويه». (450) بقى دايمًا
            // شغال: شريط بتتقري الصفحة من وراه مش شريط — «الأخطاء الأخيرة»
            // كانت بتقع على «الرئيسية» في فيديو مينا. «التمويه» فضل بيتحكم
            // في محتوى الصفحة زي ما هو، مش في مادة الشريط نفسه.
            blur: 22.0,
            saturation: 1.05,
            dispersion: 0,
            // (219) الزجاج دايمًا شفاف: صبغة أبيض/أسود خفيفة جدًا بس، من غير
            // أي لون — خيار «ملوّن» في شاشة لون الزجاج مش بيوصل للدوك خلاص.
            // (344) 8% -> 26% أبيض (22% أسود): اللي ورا الشريط يتهدّ بدل ما
            // يتقري. قبل كده الشريط كان بيبان خرقة في الصفحة.
            // (408) وبعدها 26% -> 78% في وقت ما، وده اللي عمل الحيط: فوق
            // قايمة بتتحرك، 78% أبيض = جسم مصمت تقريبًا، والشادر شغال ومش
            // باين (فيديو مينا: الصفوف بتتقص على حرف الشريط بخط حاد).
            // رجع 45% فاتح / 60% غامق: مع جسم 22% تحته، البلور بيتقري
            // كبلور والنص اللي ورا بيسيح بدل ما يتقري.
            color: dark ? const Color(0x991C1C1E) : const Color(0x66FFFFFF),
            // (430) الحرف والتوهج اتظبطوا على وصف مينا لزجاج آبل: خط
            // انعكاس رفيع (thickness 0.9 بدل 2.0، شدة 1.0 بدل 1.6) وظل
            // ناعم تحت (شدة 0.22 بدل 0.6) — كان حلقة بيضا سميكة وهالة.
            specular: LiquidGlassLight.specular(
              thickness: 0.9,
              sharpness: 0.35,
              angle: 39,
              spread: 1.0,
              intensity: 1.0,
            ),
            glow: LiquidGlassLight.glow(
              thickness: 16,
              angle: 90,
              spread: 0.55,
              intensity: 0.22,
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
                    ? Colors.white.withValues(alpha: .16)
                    : Colors.black.withValues(alpha: .05),
                width: 0.5,
              ),
            ),
          ),
        ),
        // (430) الخط الأبيض 1.2px اللي كان فوق الحرف اتشال: هو اللي كان
        // بيبان كحلقة مضيئة سميكة حوالين الكبسولة. الحرف بقى خط الانعكاس
        // الرفيع بتاع الشادر + شعراية رمادية رفيعة تعرّفه على الخلفية.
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

  /// (450) التاب المختار بيتشال من الصف لما يكون جوه عدسة القطرة، عشان
  /// مايتقريش مرتين: مرة جوه العدسة ومرة تحتها.
  final bool hidden;
  const _Slot({
    required this.i,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.onGlass = false,
    this.press = 0,
    this.hidden = false,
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
      // (404) مسارات متجهة بنفس عائلة الرئيسية والترس: نفس الشبكة 24
      // ونفس السماكة 1.7، مش أقنعة PNG.
      // (405) التقارير أعمدة مصمتة في الحالتين: أعمدة بخط 1.7 كانت 754
      // بكسل مرسوم مقابل 1650 للترس، فكانت أفتح من نص جيرانها.
      case 1:
        return AppIcon.raw(kRepSolid, size: 26, color: c, filled: true);
      case 2:
        return AppIcon.raw(on ? kLogFilled : kLogOutline,
            size: 26, color: c, stroke: 1.7, filled: on);
      default:
        return AppIcon.raw(on ? kGearFilled : kGearOutline,
            size: 26, color: c, stroke: 1.7, filled: on);
    }
  }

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
      child: Opacity(
        opacity: widget.hidden ? 0 : 1,
        child: AnimatedScale(
        scale: _down && !noAnim ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Padding(
          // (380) العمود بيقعد 1.5pt فوق المركز: نازل النص العربي (زي «الرئيسية»)
          // بينزل تحت صندوقه، فالهوى تحت كان بيبان أقل من اللي فوق.
          padding: const EdgeInsets.only(bottom: Sp.x3),
          child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // (231) وقت الضغط: 1.12 → 1.2 (lerp(1, 1.2, pressProgress) في
            // المرجع). وهي ساكنة تفضل 1.12 زي ما هي بالظبط.
            if (_kPress231 && widget.press > .002)
              Transform.scale(
                scale: on
                    ? 1.12 + (_refTabScale - 1.12) * widget.press
                    : 1.0,
                child: _icon(on, c),
              )
            else
              AnimatedScale(
                scale: on && !noAnim ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                child: _icon(on, c),
              ),
            const SizedBox(height: _kIconGap),
            Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                // (339) 234 كان 11 بالإيد؛ التوكنز بقت إلزامية من 308.
                fontSize: Fs.cap,
                height: 1.0,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ],
          ),
        ),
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
    // (430) الاختيار بقى زجاج أفتح، مش لون: كان تدرّج أبيض .95/.72 + شريط
    // أبيض .90 على الحرف العلوي + تدرّج لون الأكسنت في الآخر (ده اللي كان
    // بيعمل المربع الأزرق الباهت والشريط الأفتح فوقه). دلوقتي طبقة أبيض
    // خفيفة (.18/.10) وحرف .22، واللون الأكسنت فضل على الأيقونة والاسم بس.
    final Color fillA = dark ? Colors.white.withValues(alpha: .14) : Colors.white.withValues(alpha: .18);
    final Color fillB = dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .10);
    final Color rim = dark ? Colors.white.withValues(alpha: .20) : Colors.white.withValues(alpha: .22);

    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Rd.pill),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [fillA, fillB],
        ),
        border: Border.all(color: rim, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .22 : .08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Rd.pill),
        child: const SizedBox.expand(),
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
/// (450) عرض الكبسولة: أوسع ليبل في الصف × التكبير + حشو، وبسقف خانة
/// ونص عشان ما تبلعش التاب اللي جنبها. المقاس ثابت مهما بدّل التاب، فمفيش
/// كبسولة بتكبر وتصغر مع الاختيار.
double _lensMinW(
  String Function(String) t,
  List<String> keys,
  BuildContext ctx,
  double slotW,
) {
  var widest = 0.0;
  for (final k in keys) {
    final tp = TextPainter(
      text: TextSpan(
        text: t(k),
        style: const TextStyle(fontSize: Fs.cap, fontWeight: FontWeight.w600),
      ),
      textDirection: Directionality.of(ctx),
      maxLines: 1,
    )..layout();
    if (tp.width > widest) widest = tp.width;
  }
  return math.min(slotW * 1.5, widest * 1.18 + 22);
}

class _DropLens extends StatelessWidget {
  /// (231) عرض الشريط، عرض التاب، ارتفاع الشريط، والحشو الداخلي.
  final double barW, slotW, barH, pad;
  final bool dark;
  /// (234) مفتاح الزجاج: بيحدد رسم الجسم بس (عدسة ولا تعبئة مسطّحة).
  /// الحركة كلها — السبرينج والضغط والتمطط والهندسة — واحدة في الحالتين.
  final bool glass;
  /// لون الأكسنت للتعبئة المسطّحة (زي accentColor.copy(alpha=.15) في المرجع).
  final Color accent;
  /// اللي الكبسولة بتسمعه: في 231 (cx + press + panel)، وفي القديم
  /// (move + grow + liquid).
  final Listenable listenable;
  final double Function() cxOf, pressOf, panelOf, velOf;
  final AnimationController liquid;

  /// (450) أوسع ليبل في الصف بمقاس التكبير: الكبسولة بتتقاس عليه، مش على
  /// التاب المختار، فمابتتغيّرش عرضها وهو بيبدّل ومابتزنقش «الإعدادات».
  final double minW;

  /// (450) وش التاب المختار: بيتحط جوه العدسة عشان يتكبّر ويتكسر، والصف
  /// بيخفي نسخته. من غير ده العدسة كانت بتصبغ اللي وراها بس.
  final Widget? content;
  const _DropLens({
    required this.barW,
    required this.slotW,
    required this.barH,
    required this.pad,
    required this.dark,
    required this.glass,
    required this.accent,
    required this.listenable,
    required this.cxOf,
    required this.pressOf,
    required this.panelOf,
    required this.velOf,
    required this.liquid,
    this.content,
    this.minW = 0,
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

  // (230) الصبغة زي ما هي بالظبط (alpha 6/255 ≈ 2.4%)، بس بقت const عشان
  // سطر التشخيص يقرا نفس الرقم بدل ما نكتبه بالإيد تاني.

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
            // (344) أصغر من الخانة بـ6pt بدل ما تساويها، عشان تبان كبسولة
            // جوه التاب مش غطا على التاب اللي جنبه.
            final w = _kFloat231
                ? math.max(slotW - 8, minW)
                : math.min(slotW + _dropWBig * t, _dropWMax);
            final h = _kFloat231 ? _dropH : _dropH + (_dropHBig - _dropH) * t;
            // (380) مركز الكبسولة = مركز الأيقونة مش مركز الشريط. التابات
            // عبارة عن عمود (أيقونة 26 + 3 + نص 11) متوسّط في الشريط، فمركز
            // الأيقونة أعلى من النص، والكبسولة لازم توقف فوق النص مش تحته.
            // (380) الكبسولة بقت مستطيل مدوّر حوالين الأيقونة والنص مع بعض
            // (زي رسم أبل)، فمركزها مركز الشريط زي العمود بالظبط.
            final edge = pad + 1;
            final left = math.max(edge, math.min(barW - w - edge, cx - w / 2));
            return Positioned(
              left: left,
              top: (barH - h) / 2,
              width: w,
              height: h,
              child: IgnorePointer(child: _body(t)),
            );
          },
        ),
      ],
    );
  }

  /// (231) جسم الكبسولة. وقت الراحة: سكريم مسطّح بس، مفيش عدسة ولا حرف ولا
  /// لمعة ولا فاصل لوني. كل البصريات بتبدأ مع الضغط.
  ///
  /// (234) الزجاج مقفول = نفس الكبسولة بالظبط (نفس السبرينج ونفس الضغط ونفس
  /// التمطط) بتعبئة مسطّحة 15% أكسنت — نفس background(accentColor.copy(alpha
  /// = 0.15f)) في الفرع التاني من FloatingBottomBar.kt بتاع المرجع. مفيش
  /// عدسة ومفيش سكريم ومفيش لمعة: الجسم ده هو الحاجة الوحيدة اللي بتتغيّر.
  Widget _body(double p) {
    // (379) مادة واحدة للكبسولة في الراحة والضغط: سطح مصنفر (بلور + صبغة)
    // وحرف رفيع على طبقة لوحده وظل ناعم من غير spread. مفيش عدسة انكسار
    // خالص: الانكسار كان بيعيد رسم صف التابات جوه الكبسولة، فالأسماء كانت
    // بتترسم مرتين وبتتقطّع وانت بتسحب.
    //
    // التمدد وقت الضغط بقى على الحرف والظل (أوضح وأسمك شوية)، مش على هندسة
    // الزجاج: تكبير الحرف لوحده كان هيفصله عن الجسم، وتكبير الزجاج هو
    // بالظبط اللي كان بيخلق التشقق.
    // (430) حرف رفيع: كان 1 + .5p بشدة .28+.22p — حلقة بيضا سميكة.
    // (432) على صفحة بيضا الشكل كان بيختفي: حرف ٠٫٧٥px بشدة ٢٠٪ مش بيتشاف.
    // الحرف بقى ١px بشدة ٣٠٪ رمادي فاتح (مش أبيض على أبيض)، والتعبئة بقت
    // رمادي ٥٪ بدل أبيض ١٦٪ — زجاج أغمق شوية من الشريط، مش لون.
    final rimA = .30 + .10 * p;
    final rimW = 1.0;
    // (403) مفيش ظل على الكبسولة: جوه شريط أبيض الظل بيتقري كوسخ مش كرفعة.
    // اللي بيعرّفها الصبغة والحرف.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_dropR),
        // (432) رفعة خفيفة: ظل ٨ ضباب ٦٪ بيفصل الكبسولة عن الشريط الأبيض
        // من غير ما يتقري كوسخ.
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .18 : .06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_dropR),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // (403) السطح: تعبئة مصمتة، من غير BackdropFilter. الكبسولة
            // بقت تحت الأيقونة والنص، فأي بلور هنا كان هيغطّيهم (وده اللي
            // كان بيعمل اللطخة الزرقا مكان الأيقونة). وفي نفس الوقت
            // «زجاج من غير بلور» ممنوع، فالتعبئة مصمتة مش شفافة.
            // (445) الزجاج شغال = عدسة انكسار مكان التعبئة المصمتة، بنفس
            // ستايل الشريط. الزجاج مقفول (أو الشادر مش متاح على الجهاز)
            // = التعبئة المصمتة زي ما هي، عشان الفقاعة ما تختفيش.
            if (glass)
              LiquidGlassLens(
                style: bubbleLensStyle(_dropR, dark),
                child: content,
              )
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  // (430) الاختيار زجاج مش لون: كان لمسة أكسنت ١٣٪ فاتح /
                  // ٢٢٪ غامق، وده اللي كان بيعمل المربع الأزرق الباهت.
                  // (432) أبيض ١٦٪ على شريط أبيض = مش باين. بقى رمادي ٥٪
                  // فاتح / أبيض ١٢٪ غامق، وده اللي بيعرّف الشكل.
                  color: dark
                      ? Colors.white.withValues(alpha: .12)
                      : Colors.black.withValues(alpha: .05),
                ),
              ),
            // الحرف على طبقة لوحده: رفيع، فاتح، وبيكبر شوية مع الضغط.
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_dropR),
                border: Border.all(
                  color: dark
                      ? Colors.white.withValues(alpha: rimA)
                      : Colors.black.withValues(alpha: .10 + .06 * p),
                  width: rimW,
                ),
              ),
            ),
            // لمعة داخلية تحت الحرف العلوي: بتدّي إحساس المادة، من غير
            // ما ترسم أي حاجة من اللي ورا.
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: .14 + .10 * p),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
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
