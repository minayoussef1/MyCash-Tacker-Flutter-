import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ios_list.dart';

import '../core/logic/home_prefs.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/css_color.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';

/// مدة حركة الشيت (379): كانت في sheet_blur.dart اللي اتشال مع آخر بقايا
/// البلور المتجمّد.
// (414) 340 -> 420: الزنبرك محتاج وقت أطول شوية من التباطؤ العادي.
// (414) 340 -> 420: الزنبرك محتاج وقت أطول شوية من التباطؤ العادي.
const kSheetMotion = Mot.big;

/// (531ax) سبرينج آبل المقاس لشيت iOS: response ٠٫٣٤٤١٤٤٢٣٢٦s وζ = ١
/// (mass 3، stiffness 1000، damping 500). التخميد حرج: مفيش أوفرشوت.
/// الشكل المقفول لسبرينج حرج التخميد من ٠ لـ١:
///   x(t) = 1 - e^(-ωt) (1 + ωt) ، ω = 2π / response
/// ومنعمله normalize عشان x(نهاية المدة) = ١ بالظبط.
class AppleSpring extends Curve {
  const AppleSpring(this.response);
  final Duration response;

  static const double _response = 0.3441442326;
  static double get _w => 2 * 3.141592653589793 / _response;

  static double _raw(double seconds) {
    final s = _w * seconds;
    return 1 - math.exp(-s) * (1 + s);
  }

  @override
  double transformInternal(double t) {
    final end = _raw(response.inMicroseconds / 1e6);
    if (end <= 0) return t;
    return (_raw(t * response.inMicroseconds / 1e6) / end).clamp(0.0, 1.0);
  }
}

/// (531ay) كارت الصوت: سطح صغير فوق الرئيسية، فالـresponse أقصر من الشيت.
/// ٠٫٢٤: السبرينج محمّل من الأول، بيوصل ٩٠٪ في ~١٢٠ms، فبيحسّ زي الـ١٨٠
/// easeOutCubic القديم بالظبط، بس النمو والظهور بيخلصوا مع بعض.
const kVoiceCardMotion = Duration(milliseconds: 240);

/// ستاك المحافظ: حركة مكان، مش ظهور — سايبينها ٢٨٠.
const kStackMotion = Duration(milliseconds: 280);

/// نفس السبرينج على مدة الراوت المشتركة.
final Curve kSheetSpring = AppleSpring(kSheetMotion);

/// (531ay) مصنع واحد لكل الحركات: نفس الشكل المقفول، response مختلف لكل
/// سطح. الشيت ٠٫٣٤٤ (مقاس آبل)، والكارت الصغير والستاك ٠٫٢٨.
Curve kAppleSpring(Duration response) => AppleSpring(response);

/// تعتيم قايمة الضغط المطوّل (379): 42% زي ما كان قبل 379 بالحرف. القايمة
/// مش شيت — الشيت بقى من غير تعتيم، والقايمة لسه بتعتّم وراها عشان تفضل
/// باينة إنها فوق الشاشة.
const kSheetBarrier = .42;

const kStkSwatches = [
  '#3b82f6', '#6366f1', '#10b981', '#06b6d4', '#f43f5e', '#f59e0b',
  '#8b5cf6', '#84cc16', '#0ea5e9', '#f472b6', '#14b8a6', '#111827'
];
const kHeroGrads = [
  'linear-gradient(135deg,#8a6cff,#2f6dff)',
  'linear-gradient(135deg,#10b981,#06b6d4)',
  'linear-gradient(135deg,#f43f5e,#fb7185)',
  'linear-gradient(135deg,#f59e0b,#f97316)',
  'linear-gradient(135deg,#0ea5e9,#22d3ee)',
  'linear-gradient(135deg,#84cc16,#22c55e)',
  'linear-gradient(135deg,#111827,#374151)',
  'linear-gradient(135deg,#ec4899,#8b5cf6)',
];
/// أجزاء الكارت اللي اتنفذت لحد دلوقتي (الباقي بيتضاف مع الديون والفواتير)
const kHeroParts = ['pill'];

/// (357) الشيت العايم على طريقة iOS 26: مسافة 8pt من الجناب والقاع، ونصف قطر
/// 36 بأربع زوايا، وسط زجاجي. لما يوصل الارتفاع الكامل بيرجع ملزوق على الحواف
/// (مسافة 0) بنصف قطر 38 فوق، والسطح يبقى مصمت.
/// الأرقام من قياس آبل: inset 8 للشيت المتوسط، radius = deviceCorner - inset
/// بحد أدنى 32، والارتفاع الكامل inset 0 بأقطار 38/44.
const kSheetFloatInset = 8.0;
const kSheetFloatRadius = 36.0;
const kSheetFullRadius = 38.0;

/// (359) الافتراضي بقى الحشو: 8pt من الجناب والقاع بالحرف، ومش بيتأثر
/// بالزوم — التحويل (scale) كان بيزحّ المسافة مع زوم الواجهة (9.2pt عند 1.15).
/// `--dart-define=MYCASH_SHEET_SCALE=scale` بيرجّع موديل آبل (تحويل موحّد على
/// الشيت ومحتواه، والنص بيصغّر 4%) للمقارنة.
const kSheetScaleMode =
    String.fromEnvironment('MYCASH_SHEET_SCALE') == 'scale';

/// الشيت النصفي على طريقة iOS (181): بيفتح على ~55% من ارتفاع الشاشة مع مقبض
/// سحب — الشريط اللي فوق يتشدّ لفوق فيكبّر لـ92%، ولتحت فيرجع/يقفل، والضغط بره
/// يقفل زي ما كان. كل الشيتات في التطبيق بتعدي من هنا، فأي شاشة بتاخد الشكل ده
/// تلقائيًا.
///
/// (186) راوت مخصوص بدل showModalBottomSheet عشان الدخول يبقى حركة واحدة
/// متزامنة زي iOS: الشيت بيطلع من تحت بمقدار ارتفاعه هو بمنحنى easeOut (354).
/// (379) مفيش بلور متجمّد للصفحة، ولا تصغير للشاشة اللي ورا، ولا تعتيم في
/// الحاجز: الشيت بيفرّق بسطحه وظله. القفل عكس الفتح بالظبط، وnoAnim بيخلي كل
/// المدد صفر.
///
/// compact: شيت صغير بيتقاس على محتواه (من غير ارتفاع ثابت 55%)، بنفس المقبض
/// وبسحبة لتحت بيقفل. للشيتات القصيرة (قيمة واحدة، عجلة، قايمة قصيرة).
/// الشيتات الطويلة (الفورمات) سيبها على الوضع الافتراضي.
/// (284) canClose/onBlocked: شيت فيه بيانات لسه ما اتحفظتش. لما canClose ترجع
/// false، السحبة لتحت ولمسة الحاجز وزرار الرجوع كلهم بيمروا من هنا، فمفيش
/// طريق يقفل الشيت بالسكوت ويضيّع اللي اتكتب.
Future<T?> showAppSheet<T>(BuildContext context, Widget child,
    {bool compact = false,
    bool startFull = false,
    bool fitContent = false,
    bool Function()? canClose,
    VoidCallback? onBlocked,
    bool bare = false,
    // (529n) الشيت الافتراضي خلفية مجمّعة (رمادي في الفاتح، أسود في الداكن)
    // والكروت أبيض فوقها — زي iOS بالحرف. الشيت الأبيض كان بيخلي الكارت الأبيض
    // غير مرئي، فصف «حذف» كان بيبان كنص أحمر عايم.
    bool grouped = true,
    bool scrim = true,
    String? sheetTitle}) {
  // (379) مفيش بلور متجمّد للخلفية، ولا تصغير للشاشة، ولا تعتيم ثابت:
  // iOS 26 بيسيب الشاشة اللي ورا زي ما هي، والشيت بيفرّق بسطحه وظله.
  final dur = noAnim ? Duration.zero : kSheetMotion;
  // (188) الراوت المخصوص مش بيوفر ستايل نص ولا Material لمحتواه، فالنص جواه
  // كان بيقع على ستايل الفريمورك الافتراضي (أصفر بتحديد مزدوج وحجم كبير كسر
  // التخطيط). بنلتقط ستايل النص والأيقونات من سياق الشاشة اللي بتفتح الشيت
  // (محلول بالكامل) ونزرعه في جذر الراوت مع Material شفاف: كل شيت بيرث خط
  // وألوان التطبيق زي ما showModalBottomSheet كانت بتعمل.
  // (438) درجة التعتيم: أغمق شوية في الداكن عشان الأسود على أسود ما بيبانش.
  final dimBehind =
      Theme.of(context).brightness == Brightness.dark ? .32 : .20;
  final baseText = DefaultTextStyle.of(context)
      .style
      .copyWith(decoration: TextDecoration.none);
  final icons = IconTheme.of(context);

  late final PageRouteBuilder<T?> route;
  route = PageRouteBuilder<T?>(
    opaque: false,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    // التعتيم هنا في الحاجز: الراوت بيرسم الحاجز تحت محتواه دايمًا، فمستحيل
    // يغطي الشيت مهما حصل. بلور شغال = تعتيم خفيف (~0.10 زي iOS)، بلور مقفول
    // = تعتيم أوضح (0.30) عشان الشيت يفضل مميز.
    // (336) الموك: الصفحة ورا الشيت بتعتّم 42% وتتبلور 2px، وتظهر في
    // 0.28s ease. التعتيم في الحاجز والبلور جوه المحتوى، والاتنين ثابتين
    // طول ما الشيت مفتوح (مفيش إعادة حساب كل فريم).
    barrierColor: Colors.transparent,
    transitionDuration: dur,
    reverseTransitionDuration: dur,
    // (414) بلور متدرّج على اللي ورا الشيت: بيطلع مع حركة الشيت نفسها
    // (0 -> 3px) ويرجع صفر وهو بيقفل، فالعمق بيبقى زي iOS. البلور جوّه
    // الراوت الشفاف، فبيبلور الصفحة اللي تحته مش الشيت. IgnorePointer
    // عشان لمسة الحاجز اللي بتقفل الشيت تفضل شغالة زي ما هي.
    pageBuilder: (ctx, anim, __) => Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: AnimatedBuilder(
            animation: anim,
            builder: (c, _) {
              final k = Curves.easeOut.transform(anim.value.clamp(0.0, 1.0));
              if (k <= .001) return const SizedBox.shrink();
              // (530) scrim:false لشيت الكيبورد — الشيت اللي تحته هو اللي
              // المفروض يتشال، مش يتعمّى هو نفسه.
              if (!scrim) return const SizedBox.shrink();
              // (438) تعتيم اللي ورا الشيت: UIKit بيعتّم كل الدرجات
              // افتراضيًا (smallestUndimmedDetentIdentifier = nil)، وآبل
              // بتسميه «dimming view» في WWDC21. النسبة رقمي أنا — مش
              // مقاسة من آبل.
              // (440) تعتيم بس، من غير بلور على اللي ورا الشيت: آبل بتعتّم
              // الخلفية، والبلور شغل الخامة نفسها (سطح الشيت الزجاجي) — مش
              // شغل اللي وراه. البلور القديم هنا كان بيتلغي لما blurScale
              // تبقى صفر، ومفتاح التمويه في الإعدادات لسه بيلعب على سطح
              // الشيت والكارت والدوك والهود، فمفيش تحكم بقى من غير وظيفة.
              // (530) بلور ناعم زي آيفون: بلور خفيف (٥) + طبقة بيضاء شفافة،
              // مش بلور تقيل. التكلفة على الجهاز بتفضل صغيرة لأن البلور
              // ثابت طول ما الشيت مفتوح (مفيش إعادة حساب كل فريم)، والتعتيم
              // الأسود اتخفّض لأنه بقى معاه طبقة بيضاء.
              final scrimBox = ColoredBox(
                key: const Key('sheetScrim'),
                color: Color.fromRGBO(0, 0, 0, dimBehind * k * .55),
                // (530) طبقة بيضاء شفافة فوق التعتيم: ده اللي بيدي
                // الإحساس الناعم بتاع آيفون بدل البلور التقيل.
                child: ColoredBox(
                    color: Colors.white.withValues(alpha: .14 * k)),
              );
              // (542) مفتاح التمويه بيقفل ده كمان — كان شغّال دايمًا، وهو
              // اللي مينا شافه بيضبّب ورا شيت «إضافة عملية» والتمويه مقفول.
              if (!blurOn) return scrimBox;
              return BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 5 * k, sigmaY: 5 * k),
                child: scrimBox,
              );
            },
          ),
        ),
        PopScope(
      // canClose == null: الشيت زي ما كان، بيقفل بأي لمسة.
      canPop: canClose == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || canClose == null) return;
        if (canClose()) {
          Navigator.of(ctx).pop();
        } else {
          onBlocked?.call();
        }
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: DefaultTextStyle(
            style: baseText,
            child: IconTheme(
              data: icons,
              child: Material(
                type: MaterialType.transparency,
                // (322) bare: نفس الراوت بلا _HalfSheet — للشيتات اللي عندها
                // كونتينر وارتفاع بتاعها (شيت الإضافة وشيت الـPIN)، فبتغيّر
                // الراوت بس ومفيش أي حاجة في شكلها بتتغيّر.
                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(0, 1), end: Offset.zero)
                      // (414) آبل بتطلع الشيت بزنبرك فيه أوفرشوت بسيط، مش
                      // بمنحنى تباطؤ عادي. 420ms وCubic(0.2, 1.04, 0.3, 1)
                      // = حركة سريعة في الأول، تعدّي 4% فوق مكانها وتستقر.
                      // الخروج بيفضل easeInCubic زي ما كان.
                      .animate(CurvedAnimation(
                          parent: anim,
                          curve: kSheetSpring,
                          reverseCurve: kSheetSpring)),
                  child: bare
                      ? child
                      : _HalfSheet(
                          compact: compact,
                          startFull: startFull,
                          fitContent: fitContent,
                          grouped: grouped,
                          sheetTitle: sheetTitle,
                          child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
      ],
    ),
    // (379) الحاجز شفاف: التعتيم في بارير الراوت، والبلور بقى في الصفحة
    // نفسها فوق (414).
    transitionsBuilder: (ctx, anim, sec, page) => page,
  );
  return Navigator.of(context).push<T?>(route);
}

/// جسم الشيت النصفي: ارتفاعه 55% من الشاشة، وبيتشدّ من شريط المقبض لفوق (92%)
/// أو لتحت (يرجع للنص، ولو اتشدّ كفاية يقفل). الارتفاع بيتقاس من المساحة
/// المتاحة بعد الكيبورد فمش بيحصل overflow والفورم مفتوحة.
class _HalfSheet extends StatefulWidget {
  final Widget child;
  final bool compact;

  /// (327) خلفية مجمّعة للشيت (شيت الإضافة): الكروت أبيض والسطح رمادي فاتح.
  final bool grouped;

  /// (251) يفتح على ٩٢٪ على طول بدل ٥٥٪: للفورم الطويلة (شيت الإضافة) اللي
  /// محتاجة الشاشة كلها من أول لحظة، وبرضه بتنزل بالنص الأول وبعدين بتقفل.
  final bool startFull;

  /// (505) يفتح على قد محتواه بدل ٥٥٪ ثابتة: max(ارتفاع المحتوى، ٥٥٪).
  /// بيتقاس بعد أول فريم (الارتفاع الطبيعي للطفل جوّه السكرول)، فالشيت
  /// بيفتح على ٥٥٪ وينمو في ٢٢٠ms لو محتواه أطول. بيتفعّل للشيت اللي
  /// محتواه معروف وثابت، زي شيت الحساب.
  final bool fitContent;

  /// (506) عنوان الشيت نفسه — بيستخدم كاسم الرجوع («‹ محفظة جديدة») لما
  /// محتوى الشيت يتبدّل لخطوة جوه نفس الشيت.
  final String? sheetTitle;
  const _HalfSheet(
      {required this.child,
      this.compact = false,
      this.startFull = false,
      this.fitContent = false,
      this.grouped = true,
      this.sheetTitle});

  @override
  State<_HalfSheet> createState() => _HalfSheetState();
}

class _HalfSheetState extends State<_HalfSheet>
    with SingleTickerProviderStateMixin {
  static const double _half = 0.55, _full = 0.92, _min = 0.40;
  double _frac = _half;
  double _from = _half, _to = _half;

  /// (505) مفتاح على المحتوى الطبيعي جوّه السكرول، لقياس ارتفاعه الحقيقي.
  final GlobalKey _contentKey = GlobalKey();
  /// شريط المقبض (٥ + ٨ فوق + ١٤ تحت) + حشو أسفل السكرول ٢٢.
  static const double _chrome = 27 + 22;
  bool _fitAsked = false;

  /// (506) الخطوة الجوّه: محتوى بيملأ الشيت بدل الفورم، ونفس الشيت بيرجع
  /// للأصل. مفيش شيت تاني فوقه (HIG Sheets: «Display only one sheet at a
  /// time»). _savedOffset هو موضع السكرول قبل ما نبدّل، وبيرجع زي ما كان.
  final ScrollController _sc = ScrollController();
  /// (530) خانة سفلية مثبّتة جوه الشيت (الكيبورد). الشيت هو اللي بيرسمها،
  /// فبتفضل ملزوقة في حرفه السفلي والفورم بيسكرول في المساحة اللي فوقها،
  /// ومفيش أي حاجة من الفورم بتترسم تحتها.
  final ValueNotifier<Widget?> _bottom = ValueNotifier<Widget?>(null);
  Widget? _step;
  String _stepTitle = '';
  double _savedOffset = 0;
  Completer<dynamic>? _pending;
  late final AnimationController _ac = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : kSheetMotion);

  @override
  void initState() {
    super.initState();
    if (widget.startFull) {
      _frac = _full;
      _from = _full;
      _to = _full;
    }
    _ac.addListener(() => setState(
        () => _frac = _from + (_to - _from) * kSheetSpring.transform(_ac.value)));
    // (505) الشيت اللي محتواه معروف بيفتح على قده: أول فريم بيرسم على
    // ٥٥٪، وبعدها بنقيس المحتوى الطبيعي وننمو لـ max(المحتوى، ٥٥٪) — بس
    // لو المحتوى أطول. مفيش سكرول مخفي والزرار بيبان.
    if (widget.fitContent) _measureFit();
  }

  /// (505) يقيس المحتوى الطبيعي وينمو لـ max(المحتوى، ٥٥٪).
  /// (506) بيتنادى تاني بعد تبديل المحتوى، عشان الشيت يتبع حجم الخطوة الجديدة.
  void _measureFit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _fitAsked) return;
      final box = _contentKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      _fitAsked = true;
      final mq = MediaQuery.of(context);
      final h = mq.size.height - mq.viewInsets.bottom;
      if (h <= 0) return;
      final need = (box.size.height + _chrome) / h;
      final target = need.clamp(_half, _full);
      if (target > _frac + .002) _snapTo(target);
    });
  }

  /// (506) تبديل محتوى الشيت لخطوة، وحفظ موضع السكرول قبلها.
  void _pushStep(String title, Widget child, Completer<dynamic> done) {
    if (_step == null) _savedOffset = _sc.hasClients ? _sc.offset : 0;
    setState(() {
      _step = child;
      _stepTitle = title;
      _pending = done;
      _fitAsked = false;
    });
    if (widget.fitContent) _measureFit();
  }

  /// (506) رجوع للفورم: نفس الشيت، ونفس موضع السكرول اللي كان قبل الخطوة.
  void _popStep([dynamic result]) {
    final p = _pending;
    setState(() {
      _step = null;
      _stepTitle = '';
      _pending = null;
      _fitAsked = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_sc.hasClients) {
        final max = _sc.position.maxScrollExtent;
        _sc.jumpTo(_savedOffset.clamp(0.0, max));
      }
      if (widget.fitContent) _measureFit();
    });
    if (p != null && !p.isCompleted) p.complete(result);
  }

  @override
  void dispose() {
    final p = _pending;
    if (p != null && !p.isCompleted) p.complete(null);
    _sc.dispose();
    _ac.dispose();
    _bottom.dispose();
    super.dispose();
  }

  void _snapTo(double target) {
    _from = _frac;
    _to = target;
    _ac.forward(from: 0);
  }

  void _onDragUpdate(DragUpdateDetails d, double h) {
    final delta = (d.primaryDelta ?? 0) / h;
    final next = _frac - delta;
    // (414) رابر باند تحت أصغر ارتفاع: الشيت بيفضل يتبع الصباع بمقاومة
    // (35% من الحركة) بدل ما يقف حاد عند الحد. ده اللي آبل بتعمله.
    setState(() => _frac = next < _min ? _min - (_min - next) * .35 : next.clamp(_min, _full));
  }

  /// (375) شد الشيت من جوه القايمة.
  ///
  /// iOS: لو القايمة في أولها والسحب لتحت، الشيت هو اللي بيتحرك والقايمة
  /// بتفضل مكانها؛ وفي أي موضع تاني القايمة هي اللي بتاخد السحب. القايمة
  /// هنا بتقفل حافتها العلوية (شوف `_SheetTopLockedPhysics`) فبتبعت
  /// OverscrollNotification بالسحب الزيادة، والشيت بيحوّلها لحركة.
  bool _sheetDragging = false;

  bool _onListScroll(ScrollNotification n, double h) {
    // الشريط الأفقي جوّه القايمة بيلعب لوحده: أي إشعار مش رأسي بيتساب.
    if (n.metrics.axis != Axis.vertical) return false;
    if (!mounted) return false;
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0 &&
        n.metrics.pixels <= n.metrics.minScrollExtent) {
      _sheetDragging = true;
      final next = (_frac + n.overscroll / h).clamp(_min, _full);
      setState(() => _frac = next);
      // القايمة ما بتتحركش: الـphysics بتمنع البكسل من إنه ينزل تحت الصفر.
      return true;
    }
    if (n is ScrollEndNotification && _sheetDragging) {
      _sheetDragging = false;
      _onDragEnd(DragEndDetails(
          primaryVelocity: n.dragDetails?.primaryVelocity ?? 0));
      return true;
    }
    return false;
  }

  /// الحشو بره السكرول زي ما كان بالحرف (375): أي نقل للحشو جوّه الـ
  /// SingleChildScrollView بيخلّيه يسكرول مع المحتوى، وده تغيير بصري.
  Widget _listBody(double h, Widget child, EdgeInsetsGeometry pad) {
    return Padding(
      padding: pad,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onListScroll(n, h),
        child: SingleChildScrollView(
          controller: _sc,
          physics: const _SheetTopLockedPhysics(parent: BouncingScrollPhysics()),
          child: KeyedSubtree(
            key: _contentKey,
            child: SheetStepScope(
              push: _pushStep,
              pop: _popStep,
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  /// (506) جسم الشيت: الفورم الأصلي، أو الخطوة الجوّه لو فيه خطوة مفتوحة.
  ///
  /// الفورم بيفضل في الشجرة (Offstage) واقف على حالته: لو شلناه، الـState
  /// بتتمسح واللي المستخدم كتبه في الفورم بيروح لما يرجع من المنتقي.
  /// (530) الخانة السفلية: مفيش حاجة = صفر ارتفاع.
  Widget _bottomSlot() => ValueListenableBuilder<Widget?>(
        valueListenable: _bottom,
        builder: (c, w, _) => w ?? const SizedBox.shrink(),
      );

  /// (530) رأس الخطوة مثبّت فوق السكرول مش جوّاه: سهم الرجوع مكانه
  /// ثابت مهما سكرول المحتوى، وضغطته مابتتنافسش مع سحب السكرول في
  /// الـgesture arena — ده كان سبب إن السهم ما استجابش في التِست.
  Widget _pinnedHeader() {
    final step = _step;
    if (step == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x12),
      child: SheetStepHeader(
        title: _stepTitle,
        backLabel: widget.sheetTitle ?? '',
        onBack: () => _popStep(),
      ),
    );
  }

  Widget _body() {
    final step = _step;
    return SheetBottomSlot(
        notifier: _bottom,
        snapFull: () => _snapTo(_full),
        child: _stepBody(step));
  }

  Widget _stepBody(Widget? step) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Offstage(offstage: step != null, child: widget.child),
        // (530) الرأس نفسه بقى مثبّت فوق السكرول في _pinnedHeader.
        if (step != null) step,
      ],
    );
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v < -250) {
      _snapTo(_full);
      return;
    }
    if (v > 250) {
      if (_frac > _half + .02) {
        _snapTo(_half);
      } else {
        Navigator.of(context).maybePop();
      }
      return;
    }
    if (_frac < (_half + _min) / 2) {
      Navigator.of(context).maybePop();
      return;
    }
    _snapTo(_frac > (_full + _half) / 2 ? _full : _half);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final mq = MediaQuery.of(context);
    final h = mq.size.height - mq.viewInsets.bottom;
    if (widget.compact) {
      // (357) الشيت الصغير عايم برضه: نفس المسافة ونفس نصف القطر.
      return Padding(
        padding: const EdgeInsets.fromLTRB(
            kSheetFloatInset, 0, kSheetFloatInset, kSheetFloatInset),
        child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: h * _full - kSheetFloatInset),
        // (226) سطح الشيت الزجاجي (أو المصمت القديم لو الزجاج مقفول).
        child: GlassSheetSurface(
          radius: kSheetFloatRadius,
          bottomRadius: kSheetFloatRadius,
          grouped: widget.grouped,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 250) Navigator.of(context).maybePop();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, Sp.x8, 0, Sp.x14),
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.mut.withValues(alpha: .35),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
              _pinnedHeader(),
              Flexible(
                child: _listBody(h, _body(),
                    const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, 22)),
              ),
              _bottomSlot(),
            ],
          ),
        ),
      ),
      );
    }
    // (357) المسافة ونصف القطر بيتدرّجوا مع الارتفاع: 8pt و36 عند النص،
    // وصفر و38 عند الكامل (زي آبل: الشيت الكامل بيرجع ملزوق ومصمت).
    final t = ((_frac - _half) / (_full - _half)).clamp(0.0, 1.0);
    final inset = kSheetFloatInset * (1 - t);
    final topR = kSheetFloatRadius + (kSheetFullRadius - kSheetFloatRadius) * t;
    final botR = kSheetFloatRadius * (1 - t);
    final surface = SizedBox(
      height: h * _frac,
      // (226) سطح الشيت الزجاجي: بلور + صبغة أتقل من القوايم عشان الفورم
      // يفضل مقروء. الزجاج مقفول = نفس السطح المصمت القديم بالحرف.
      child: GlassSheetSurface(
        radius: topR,
        bottomRadius: botR,
        opaque: t >= .999,
        grouped: widget.grouped,
        child: Column(
          children: [
            // شريط السحب: المقبض والمنطقة حواليه (opaque عشان كل الشريط يستجيب)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (d) => _onDragUpdate(d, h),
              onVerticalDragEnd: _onDragEnd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, Sp.x8, 0, Sp.x14),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: p.mut.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
            _pinnedHeader(),
            Expanded(
              child: _listBody(h, _body(),
                  const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, 22)),
            ),
            _bottomSlot(),
          ],
        ),
      ),
    );
    if (kSheetScaleMode && t < .999) {
      // موديل آبل الحرفي: تحويل موحّد على الشيت ومحتواه.
      // inset = 8*(1-percentFullHeight)، scale = 1 - 2*inset/naturalWidth.
      final sc = (1 - 2 * kSheetFloatInset / mq.size.width).clamp(0.0, 1.0);
      return Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: Transform.scale(
          scale: sc + (1 - sc) * t,
          alignment: Alignment.bottomCenter,
          child: surface,
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, inset),
      child: surface,
    );
  }
}

/// زر في دايالوج iOS (174): الاسم + القيمة اللي بترجع، destructive بيحمرّه،
/// وbold بيغمّقه (زر التأكيد الأساسي في iOS بيبقى Bold).
/// (416) فشل محتاج قرار المستخدم: أليرت بزر واحد بيعمل حاجة، مش توست
/// بيختفي. الزر بيعمل اللي مكتوب عليه بالظبط — لو مش قادر يعيد المحاولة
/// من النقطة دي، الاسم بيقول اللي بيعمله فعلًا.
Future<void> showFailureAlert(
  BuildContext c, {
  required String title,
  required String message,
  required String actionLabel,
  required VoidCallback onAction,
  String? cancelLabel,
}) {
  final pal = AppScope.of(c).pal;
  return showIosAlert<void>(
    c,
    title: Text(title, style: TextStyle(color: pal.text)),
    content: Text(message, style: TextStyle(color: pal.mut)),
    actions: [
      if (cancelLabel != null) IosAlertAction(cancelLabel, null),
      IosAlertAction(actionLabel, () {
        onAction();
      }, bold: true),
    ],
  );
}

class IosAlertAction<T> {
  final String label;
  final T? value;
  final bool destructive;
  final bool bold;
  const IosAlertAction(this.label, this.value,
      {this.destructive = false, this.bold = false});
}

/// دايالوج iOS مركزي (174): كارت صغير مدوّر في نص الشاشة على خلفية معتمة
/// (showCupertinoDialog بتعمل الـ dim لوحدها)، بأزرار ملونة بستايل iOS.
/// بيرجع قيمة الزر اللي اتضغط، أو null لو اتقفل من غير اختيار.
/// (226) الزجاج شغال = أليرت زجاجي بنفس لوح القوايم (showGlassAlert)، وكل
/// نداءاته التسعة بتستفيد من غير أي تغيير في مكانها. مقفول = أليرت النظام.
Future<T?> showIosAlert<T>(BuildContext context,
    {Widget? title,
    required Widget content,
    required List<IosAlertAction<T>> actions}) {
  // (233) أليرت الزجاج بقى مقفول: كل أليرت كان بيفتح لينس 270 فوق التطبيق
  // كله (باكدروب + شادر) وبيعيده كل فريم وانت بتحركه. kGlassAlerts = true
  // بيرجّعه بالحرف.
  if (kGlassAlerts && glassUiOn(context)) {
    return showGlassAlert<T>(context,
        title: title,
        content: content,
        actions: [
          for (final act in actions)
            GlassAlertAction(act.label, act.value,
                red: act.destructive, bold: act.bold),
        ]);
  }
  return showCupertinoDialog<T>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: title,
      content: content,
      actions: [
        for (final act in actions)
          CupertinoDialogAction(
            isDestructiveAction: act.destructive,
            isDefaultAction: act.bold,
            onPressed: () => Navigator.pop(ctx, act.value),
            child: Text(act.label),
          ),
      ],
    ),
  );
}

class MenuRow {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool red;
  const MenuRow(this.label, this.icon, this.onTap, {this.red = false});
}

/// null في القايمة = فاصل بين مجموعتين (239): كل مجموعة لوح لوحده بمسافة
/// 8 بينهم، والمجموعة الأولى بتاخد عنوان اختياري (اسم الكارت) فوقها بسطر
/// شعرة — تشريح قايمة iOS بالظبط زي الماكيت اللي مينا اختاره.
/// (493) القايمة بقت قايمة آبل الحقيقية: ملزوقة في الزرار اللي فتحتها،
/// من غير تعتيم للخلفية، بخامة زجاجية (نفس عدسة الدوك) وحواف مدورة كبيرة،
/// وبتظهر بحركة سبرينج صغيرة من الزرار.
///
/// المصدر: HIG «Menus» — «Prefer displaying a menu near the content it
/// controls.»؛ وWWDC20 «iOS Pickers, Menus, and Actions» — «the menu appears
/// right next to where you tapped»، «it doesn't dim the background».
///
/// [anchor] مستطيل الزرار في إحداثيات الشاشة (بتجيبه من GlobalKey)،
/// و[at] نقطة اللمس لقوايم الضغط المطوّل. الاتنين فاضيين = أعلى الشاشة.
Future<void> showMenuDialog(
    BuildContext context, Widget? preview, List<MenuRow?> rows,
    {String? header, Rect? anchor, Offset? at}) {
  // (239) تقسيم الصفوف على الفواصل: كل مجموعة لوح مستقل.
  final groups = <List<MenuRow>>[];
  var cur = <MenuRow>[];
  for (final r in rows) {
    if (r == null) {
      if (cur.isNotEmpty) {
        groups.add(cur);
        cur = <MenuRow>[];
      }
    } else {
      cur.add(r);
    }
  }
  if (cur.isNotEmpty) groups.add(cur);

  // (530) القوايم مابقتش زجاج خالص: مينا اختار قايمة آبل القياسية — سطح
  // مصمت وظل خفيف، ومفيش أي حاجة ورا القايمة تتقري. الزجاج كان بيبان
  // «زجاج مكسور» والمحتوى بيتقري من وراه، فالقرار: مصمت دايمًا.
  const bool glass = false;
  final anchorRect = anchor ??
      (at == null ? null : Rect.fromLTWH(at.dx, at.dy, 0, 0));
  final mq = MediaQuery.of(context);
  final safe = mq.padding;
  // القايمة بتكبر من الحرف اللي جنب الزرار: تحت الزرار = من فوق يمين،
  // فوق الزرار = من تحت يمين.
  final below = anchorRect == null || anchorRect.center.dy < mq.size.height / 2;
  final dur = noAnim ? Duration.zero : Mot.appear;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    // (493) مفيش تعتيم: القايمة بتفرّق بسطحها وظلها وظل الزجاج.
    barrierColor: Colors.transparent,
    transitionDuration: dur,
    pageBuilder: (ctx, anim, sec) => CustomSingleChildLayout(
      delegate: _MenuPlacement(anchorRect, safe),
      child: Material(
        color: Colors.transparent,
        child: _MenuBody(
          key: const ValueKey('app-menu-body'),
          glass: glass,
          preview: preview,
          groups: groups,
          header: header,
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, sec, child) {
      final curve = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      final fade = CurvedAnimation(parent: anim, curve: Curves.easeOut);
      return Opacity(
        opacity: fade.value,
        child: ScaleTransition(
          scale: Tween<double>(begin: .92, end: 1).animate(curve),
          alignment: below ? Alignment.topRight : Alignment.bottomRight,
          child: child,
        ),
      );
    },
  );
}

/// موضع القايمة: ملزوقة في الزرار، هامش ٨ من حدود الشاشة، ولو مفيش مساحة
/// تحته تطلع فوقه.
class _MenuPlacement extends SingleChildLayoutDelegate {
  final Rect? anchor;
  final EdgeInsets safe;
  const _MenuPlacement(this.anchor, this.safe);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => BoxConstraints.loose(
      Size(c.maxWidth - 16 < 260 ? c.maxWidth - 16 : 260, c.maxHeight));

  @override
  Offset getPositionForChild(Size size, Size child) {
    const m = 8.0;
    final a = anchor;
    double x;
    double y;
    if (a == null) {
      x = size.width - child.width - m;
      y = safe.top + 56;
    } else {
      // RTL: القايمة بتتحاذى مع حرف الزرار اليمين، زي UIMenu. لو طلعت برة
      // الشاشة بتتقلب فتتحاذى مع حرفه الشمال (UIMenu بيعمل كده) بدل ما تتقص.
      x = a.right - child.width;
      if (x < m) x = a.left;
      if (x + child.width > size.width - m) x = size.width - m - child.width;
      if (x < m) x = m;
      final belowY = a.bottom + m;
      final aboveY = a.top - m - child.height;
      if (belowY + child.height <= size.height - safe.bottom - m) {
        y = belowY;
      } else if (aboveY >= safe.top + m) {
        y = aboveY;
      } else {
        y = size.height - safe.bottom - m - child.height;
        if (y < safe.top + m) y = safe.top + m;
      }
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_MenuPlacement old) =>
      old.anchor != anchor || old.safe != safe;
}

/// (493) صفوف القايمة بمقاس UIMenu: صف ٤٤، الأيقونة ٢٠ على حرف البداية
/// وملزوقة في النص، والفاصل شعرة بتبدأ من عند النص مش من حرف اللوح.
/// الأرقام دي تنفيذ للشكل الموصوف، مش مقاسة من آبل.
class _MenuBody extends StatelessWidget {
  final bool glass;
  final Widget? preview;
  final List<List<MenuRow>> groups;
  final String? header;
  const _MenuBody({
    super.key,
    required this.glass,
    required this.preview,
    required this.groups,
    required this.header,
  });

  /// لون الفاصل: خفيف جدًا زي فاصل UIMenu، مش خط الصفوف العادي.
  static Color _sep(Pal p) => p.brightness == Brightness.dark
      ? const Color(0x24FFFFFF)
      : const Color(0x1F3C3C43);

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final ctx = context;
    final h = header;
    Widget rowOf(MenuRow r) => PressHighlight(
          onTap: () {
            Navigator.pop(ctx);
            r.onTap();
          },
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
              child: Row(
                children: [
                  Icon(r.icon, size: 20, color: r.red ? Sem.exp : p.mut),
                  const SizedBox(width: Sp.x12),
                  Expanded(
                    child: Text(r.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w400,
                            color: r.red ? Sem.exp : p.text)),
                  ),
                ],
              ),
            ),
          ),
        );
    // الفاصل شعرة بتبدأ من عند النص (١٦ من حرف البداية) ومش بتروح للطرف.
    Widget sep() => Container(
          height: .5,
          margin: const EdgeInsetsDirectional.only(start: Sp.x16),
          color: _sep(p),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (preview != null) ...[
          SizedBox(width: 210, height: 120, child: preview),
          const SizedBox(height: 14),
        ],
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _MenuPanel(
            glass: glass,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // (493) العنوان caption صغير رمادي فوق المجموعة، من غير
                  // فاصل تحته (الفاصل كان بيتكرر مع فاصل أول صف).
                  if (i == 0 && h != null && h.isNotEmpty)
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                          Sp.x16, 8, Sp.x16, 4),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(h,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: Fs.cap,
                                fontWeight: FontWeight.w400,
                                color: p.mut)),
                      ),
                    ),
                  for (var j = 0; j < groups[i].length; j++) ...[
                    if (j > 0) sep(),
                    rowOf(groups[i][j]),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// قايمة الضغط المطوّل على كارت في الستاك
void showCardMenu(
  BuildContext context,
  WidgetRef ref, {
  required int sid,
  required int idx,
  required String key,
  required String name,
  required Widget preview,
  VoidCallback? onEdit,
  required Map<String, String> swapOptions,
  required List<(String, String)> stackCards,
}) {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  showMenuDialog(context, preview, [
    if (onEdit != null) MenuRow('${t('menu_edit')} “$name”', CupertinoIcons.info_circle, onEdit),
    MenuRow('${t('menu_hide')} “$name”', CupertinoIcons.minus_circle,
        () => n.stkHide(sid, key)),
    MenuRow('${t('menu_swap')} “$name”', CupertinoIcons.arrow_left_right, () {
      showAppSheet(
        context,
        _PickList(
          title: t('swap_with'),
          empty: t('no_cards'),
          items: [for (final e in swapOptions.entries) (e.key, e.value)],
          onPick: (k) => n.stkSwap(sid, idx, k),
        ),
      );
    }),
    null,
    MenuRow(t('menu_color'), CupertinoIcons.paintbrush, () {
      showAppSheet(
        context,
        ColorPickSheet(
          title: t('menu_color'),
          swatches: kStkSwatches,
          gradient: false,
          onPick: (css) => n.stkSetColor(sid, key, css),
          onDefault: () => n.stkSetColor(sid, key, null),
        ),
      );
    }),
    MenuRow(t('menu_edit_stack'), CupertinoIcons.square_stack_3d_up, () {
      showAppSheet(
        context,
        _PickList(
          title: t('menu_edit_stack'),
          empty: t('stack_empty'),
          prefix: '⊖ ${t('menu_hide')} ',
          items: stackCards,
          onPick: (k) => n.stkHide(sid, k),
        ),
      );
    }),
    MenuRow(t('menu_reset_cards'), CupertinoIcons.arrow_counterclockwise, n.stkReset),
    null,
    MenuRow(t('menu_hide_stack'), CupertinoIcons.minus,
        () => n.stkHideMany(sid, [for (final c in stackCards) c.$1]),
        red: true),
  ], header: name);
}

/// قايمة الضغط المطوّل على كارت الرصيد
void showHeroMenu(BuildContext context, WidgetRef ref) {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  showMenuDialog(context, null, [
    MenuRow(t('menu_color'), CupertinoIcons.paintbrush, () {
      showAppSheet(
        context,
        ColorPickSheet(
          title: t('menu_color'),
          swatches: kHeroGrads,
          gradient: true,
          onPick: n.heroSetCol,
          onDefault: () => n.heroSetCol(''),
        ),
      );
    }),
    MenuRow(t('menu_parts'), CupertinoIcons.square_stack_3d_up, () {
      showAppSheet(context, _HeroPartsSheet(title: t('menu_parts')));
    }),
    null,
    MenuRow(t('menu_reset_all'), CupertinoIcons.minus, n.heroReset, red: true),
  ]);
}

class _PickList extends StatelessWidget {
  final String title, empty;
  final String prefix;
  final List<(String, String)> items;
  final ValueChanged<String> onPick;
  const _PickList({
    required this.title,
    required this.empty,
    required this.items,
    required this.onPick,
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(title,
              style: TextStyle(
                  fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Sp.x16),
            child: Text(empty,
                textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          ),
        for (final it in items)
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              onPick(it.$1);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: Sp.x8),
              padding: const EdgeInsets.symmetric(vertical: Sp.x14, horizontal: Sp.x16),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text('$prefix${it.$2}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
          ),
      ],
    );
  }
}

class _HeroPartsSheet extends ConsumerWidget {
  final String title;
  const _HeroPartsSheet({required this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final p = a.pal;
    final prefs = HomePrefs.from(ref.watch(appProvider).rest);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(title,
              style: TextStyle(
                  fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        for (final k in kHeroParts)
          GestureDetector(
            onTap: () => ref.read(appProvider.notifier).heroToggle(k),
            child: Container(
              margin: const EdgeInsets.only(bottom: Sp.x8),
              padding: const EdgeInsets.symmetric(vertical: Sp.x14, horizontal: Sp.x16),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(a.tr.t('part_$k'),
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: p.text)),
                  ),
                  Icon(
                    prefs.heroShows(k)
                        ? CupertinoIcons.checkmark_square_fill
                        : CupertinoIcons.square,
                    color: prefs.heroShows(k) ? a.acc[0] : p.mut,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// ألوان جاهزة + لون مخصص (hex) + الافتراضي
class ColorPickSheet extends StatefulWidget {
  final String title;
  final List<String> swatches;
  final bool gradient;
  final ValueChanged<String> onPick;
  final VoidCallback onDefault;
  const ColorPickSheet({
    super.key,
    required this.title,
    required this.swatches,
    required this.gradient,
    required this.onPick,
    required this.onDefault,
  });

  @override
  State<ColorPickSheet> createState() => _ColorPickSheetState();
}

class _ColorPickSheetState extends State<ColorPickSheet> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pick(String css) {
    Navigator.pop(context);
    widget.onPick(css);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(widget.title,
              style: TextStyle(
                  fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (final s in widget.swatches)
              GestureDetector(
                onTap: () => _pick(s),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 2),
                    gradient: widget.gradient
                        ? LinearGradient(colors: parseCssGradient(s) ?? [Colors.grey, Colors.grey])
                        : null,
                    color: widget.gradient ? null : parseCssColor(s),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _c,
                style: TextStyle(color: p.text),
                decoration: InputDecoration(
                  hintText: t('custom_color'),
                  hintStyle: TextStyle(color: p.mut, fontSize: Fs.sub),
                  filled: true,
                  fillColor: p.inp,
                  isDense: true,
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
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                final h = normalizeHex(_c.text);
                if (h == null) return;
                _pick(widget.gradient ? cssGradientOf(h) : h);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: a.acc),
                  borderRadius: BorderRadius.circular(Rd.l),
                ),
                child: Text(t('apply'),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            Navigator.pop(context);
            widget.onDefault();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Text(t('default'),
                style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
          ),
        ),
      ],
    );
  }
}

/// (221) لوح قايمة الضغط المطوّل: زجاج حقيقي لما «الزجاج السائل» شغال،
/// وp.panel العادي (نفس الكود القديم) لما يكون مقفول.
///
/// (224) العدسة نفسها انتقلت لـ GlassMenuPanel في ios_list.dart عشان كل
/// القوايم في التطبيق (الكروت + صف المعاملة في السجل) تشرب من نفس اللوح.
class _MenuPanel extends StatelessWidget {
  final bool glass;
  final Widget child;
  const _MenuPanel({required this.glass, required this.child});

  @override
  Widget build(BuildContext context) =>
      GlassMenuPanel(glass: glass, radius: 22, solidBorder: true, child: child);
}

/// (375) فيزياء قايمة الشيت: الحافة العلوية مقفولة والحافة السفلية بترتد.
///
/// السبب إن الشيت لازم ياخد السحب لتحت وهو في أول القايمة (زي iOS)، والقايمة
/// ما تتحركش معاه. القفل بيرجّع OverscrollNotification بالسحب الزيادة بدل ما
/// يخلي البكسل ينزل تحت الصفر، والشيت بيحوّلها لحركة. تحت لسه ارتداد عادي
/// (`BouncingScrollPhysics`)، فالقايمة جوّه الشيت بترتد زي أي قايمة تانية.
class _SheetTopLockedPhysics extends ScrollPhysics {
  const _SheetTopLockedPhysics({super.parent});

  @override
  _SheetTopLockedPhysics applyTo(ScrollPhysics? ancestor) =>
      _SheetTopLockedPhysics(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final over = value - position.pixels;
    if (over < 0 && position.pixels <= position.minScrollExtent) return over;
    return 0.0;
  }
}


/// (530) سكوب الخانة السفلية: محتوى الشيت بيحطّ ويدجت (الكيبورد) في حرف
/// الشيت السفلي بدل ما يحطها جوّه السكرول. القيمة ValueNotifier عشان
/// التبديل ما يحصلش وقت البناء.
class SheetBottomSlot extends InheritedWidget {
  final ValueNotifier<Widget?> notifier;

  /// (530) يفتح الشيت لكامل ارتفاعه. آيفون بيعمل كده لما الكيبورد يفتح في
  /// شيت متوسط: الشيت بيكبر، فاللي المستخدم بيكتب فيه بيفضل في الكادر.
  final VoidCallback snapFull;
  const SheetBottomSlot(
      {super.key, required this.notifier, required this.snapFull, required super.child});

  static SheetBottomSlot? of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<SheetBottomSlot>();

  @override
  bool updateShouldNotify(SheetBottomSlot old) =>
      old.notifier != notifier || old.snapFull != snapFull;
}

/// (506) سكوب بيوصل لأي محتوى جوه الشيت إنه يقدر يبدّل محتواه لخطوة ويرجع،
/// من غير ما يفتح شيت تاني فوقه.
class SheetStepScope extends InheritedWidget {
  final void Function(String title, Widget child, Completer<dynamic> done) push;
  final void Function([dynamic result]) pop;
  const SheetStepScope(
      {super.key, required this.push, required this.pop, required super.child});

  static SheetStepScope? maybeOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<SheetStepScope>();

  @override
  bool updateShouldNotify(SheetStepScope old) => false;
}

/// (506) رأس الخطوة: عنوانها في النص، والرجوع على الحرف اللي بيبدأ منه
/// السطر («‹ محفظة جديدة») بلون الأكسنت، زي أي شاشة جوّه شيت في iOS.
class SheetStepHeader extends StatelessWidget {
  final String title;
  final String backLabel;
  final VoidCallback onBack;
  const SheetStepHeader(
      {super.key,
      required this.title,
      required this.backLabel,
      required this.onBack});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return SizedBox(
      height: 32,
      child: Stack(
        children: [
          Center(
            child: Text(title,
                style: TextStyle(
                    fontSize: Fs.p18,
                    fontWeight: FontWeight.w800,
                    color: p.text)),
          ),
          Positioned(
            // (530) ١٦ من الحرف: سهم الرجوع في iOS على الحرف، بس مش لازق
            // في الحد.
            right: Sp.x16,
            top: 0,
            bottom: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBack,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.chevron_right, size: 22, color: a.acc[0]),
                  if (backLabel.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: Sp.x4),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 132),
                        child: Text(backLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: Fs.body, color: a.acc[0])),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
