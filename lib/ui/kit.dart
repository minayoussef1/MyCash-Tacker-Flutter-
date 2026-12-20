import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import 'widgets.dart';
import 'ios_list.dart' show PressHighlight;
import 'dock.dart' show dockClearance;
import '../core/theme/tokens.dart';

/// (320) قاعدة واحدة لكل سهم اتجاهي في التطبيق: السهم بيشاور على الحرف اللي
/// هو واقف عليه، مش على اتجاه القراءة.
///
/// - في العربي المحتوى بيبدأ من اليمين: سهم الرجوع (قاعد على اليمين) بيشاور
///   يمين، وسهم الصف اللي بيفتح شاشة (قاعد على الشمال) بيشاور شمال.
/// - في الإنجليزي العكس: الرجوع على الشمال بيشاور شمال، وصف بيفتح شاشة على
///   اليمين بيشاور يمين.
///
/// قبل 320 كان فيه تلات سلوكيات مختلفة: `chev()` كان بيقلب غلط في العربي،
/// `BackChevron` كان بيتقلب مرتين فرجع بيشاور شمال في الاتجاهين، وتسع أسهم
/// كانت متثبتة على chevron_left. دلوقتي كلهم بيمروا من هنا.
///
/// `start: true` = الحرف اللي بيبدأ منه المحتوى (زرار الرجوع)،
/// `start: false` = الحرف اللي بينتهي عنده (صف بيفتح شاشة).
IconData chevIconOf(BuildContext c, {required bool start}) {
  final rtl = Directionality.of(c) == TextDirection.rtl;
  if (start) {
    return rtl ? CupertinoIcons.chevron_right : CupertinoIcons.chevron_left;
  }
  return rtl ? CupertinoIcons.chevron_left : CupertinoIcons.chevron_right;
}

/// سهم آخر صف: نفس القاعدة (بيشاور على حرفه).
Widget chev(BuildContext c, {Color? color, double size = 13}) {
  // (336) الرسمة بقت مسار الموك، والاتجاه لسه من نفس الدالة (320).
  final left = chevIconOf(c, start: false) == CupertinoIcons.chevron_left;
  // (371) السهم ديكور: عمره ما بيتقرا في قارئ الشاشة.
  return ExcludeSemantics(
    child: MockChevron(
      size: size,
      color: color ?? AppScope.of(c).pal.mut,
      pointRight: !left,
    ),
  );
}

/// Leave the last row above the dock and its raised Add button.
double dockBottomPad(BuildContext c) => dockClearance(MediaQuery.viewPaddingOf(c).bottom);

/// (485) ارتفاع شريط الكومبوزر في الرئيسية فوق الدوك: ٤٨ كبسولة + ٨ تحتها.
/// القايمة في الرئيسية بتقف فوقه، وكل سطح عائم بيتحسب بيه.
const double kVoiceComposerH = 56;

/// (484) حرف أي سطح عائم بيتثبت تحت: فوق شريط الدوك بفجوة ١٢، وفوق
/// الكومبوزر كمان لو ظاهر. قاعدة واحدة للشيت وشريط التراجع ورسالة الانتظار.
double aboveDock(BuildContext c, {double extra = 0, double gap = Sp.x12}) =>
    dockBottomPad(c) + extra + gap;

/// زرار دايري أبيض بحدود (رجوع، التنقل بين الشهور)
/// (336) ضغطة iOS: العنصر بيصغر وهو متضغوط (0.95 للأزرار، 0.90 للعناصر
/// الصغيرة زي العين) وبيرجع بحركة 120ms — مش بيقفز.
class TapScale extends StatefulWidget {
  final Widget child;
  final double scale;
  const TapScale({super.key, required this.child, this.scale = .95});

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

class RoundBtn extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final bool circle;
  const RoundBtn({super.key, required this.child, this.onTap, this.size = 44, this.circle = true});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return GestureDetector(
      onTap: onTap,
      child: TapScale(
        scale: .95,
        child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: (p.text.computeLuminance() > 0.5 ? Colors.white.withValues(alpha: .08) : Colors.white),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(Rd.xl),
        ),
        child: child,
      ),
      ),
    );
  }
}

/// مربع أيقونة بخلفية لون التمييز الفاتح (زي صفوف الإعدادات)
class TileIcon extends StatelessWidget {
  final String name;
  final double size;
  const TileIcon(this.name, {super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: a.acc[0].withValues(alpha: .12),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: name == 'mic'
          ? AppIcon('mic', size: size * .62, color: a.acc[0])
          : AppIcon(name, size: size * .58, color: a.acc[0]),
    );
  }
}

/// صف قايمة: أيقونة + عنوان + قيمة + سهم
class ListRow extends StatelessWidget {
  final String icon, label;
  final String value;
  final bool tile;
  final Color? valueColor;
  final VoidCallback? onTap;
  const ListRow({
    super.key,
    required this.icon,
    required this.label,
    this.value = '',
    this.tile = true,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    // (411) نفس رد الفعل بتاع IosRow: تظليل 8% عند الدوس + هابتيك اختيار.
    // ده اللي آبل بتعمله في صفوف القوايم، مش تكبير/تصغير للصف كله.
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tile ? 13 : Sp.x16),
        child: Row(
          children: [
            tile ? TileIcon(icon) : AppIcon(icon, size: 26, color: a.acc[0]),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w600, color: p.text)),
            ),
            if (value.isNotEmpty)
              Flexible(
                child: Text(value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.bodyL, fontWeight: FontWeight.w600, color: valueColor ?? p.mut)),
              ),
            if (onTap != null) ...[const SizedBox(width: 4), chev(context)],
          ],
        ),
      ),
    );
  }
}

/// مجموعة صفوف في كارت واحد بخطوط فاصلة
class MenuGroup extends StatelessWidget {
  final List<Widget> rows;
  const MenuGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: GlassCard(
        radius: 25,
        padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x4),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// أزرار اختيار على طريقة iOS: حاوية رمادي والمختار أبيض بظل
/// (495) السجمنت بشكل آبل (UISegmentedControl): مسار رمادي ١٢٪، ارتفاع ٣٢،
/// radius ٨، والمختار كتلة بيضا بظل خفيف. بيستخدم في شيت التاريخ وفلتر السجل.
/// (494) كان اسمه _IosSeg جوه reports_screen وSeg2 هنا بشكل تاني — بقى واحد.
class IosSeg<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final String keyPrefix;
  const IosSeg(
      {super.key,
      required this.items,
      required this.value,
      required this.onChanged,
      this.keyPrefix = 'seg'});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Container(
      key: ValueKey('$keyPrefix-track'),
      height: 32,
      padding: const EdgeInsets.all(Sp.x2),
      decoration: BoxDecoration(
        color: const Color(0x1F767680),
        borderRadius: BorderRadius.circular(Rd.xs),
      ),
      child: Row(children: [
        for (final it in items)
          Expanded(
            child: GestureDetector(
              key: ValueKey('$keyPrefix-${it.$1}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(it.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: it.$1 == value ? (p.card ?? Colors.white) : null,
                  borderRadius: BorderRadius.circular(Rd.xs - 1),
                  boxShadow: it.$1 == value
                      ? const [
                          BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 4,
                              offset: Offset(0, 1))
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                // (495) أربع شرائح في السجل: النص ما يتقصّش ولا يلف — بيصغر
                // شوية لو مش فاضي، زي ما UISegmentedControl بيعمل.
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(it.$2,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                            fontSize: Fs.sub,
                            fontWeight: it.$1 == value
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: p.text)),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}


/// مفتاح تشغيل/إيقاف بنفس شكل القديم
class Sw2 extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const Sw2({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    // (290) نفس حكاية IosSwitch: الحالة لازم تتقرا.
    return Semantics(
      toggled: value,
      child: GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(Sp.x3),
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        decoration: BoxDecoration(
          color: value ? a.acc[0] : const Color(0xFFD9DCE3),
          borderRadius: BorderRadius.circular(Rd.xl),
        ),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 4, offset: const Offset(0, 1))],
          ),
        ),
      ),
    ),
    );
  }
}

/// (377) مساحة دوس ٤٤×٤٤ على الأقل، من غير ما الرسم يتحرّك.
///
/// الرسم بيفضل في نص الصندوق، والصندوق بيكبر للحد الأدنى اللي iOS بيطلبه.
/// القاعدة اللي بتحكم كل ده: مساحتين دوس ما يتقاطعوش أبدًا — هدف صغير
/// بيوحش، وهدفين بيتخانقوا على نفس الصباع بيعملوا غلطة.
class TapArea extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool button;
  final bool? selected;
  final double minWidth, minHeight;
  const TapArea({
    super.key,
    required this.child,
    this.onTap,
    this.label,
    this.button = true,
    this.selected,
    this.minWidth = 44,
    this.minHeight = 44,
  });

  @override
  Widget build(BuildContext context) {
    Widget w = ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth, minHeight: minHeight),
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    );
    if (onTap != null) {
      w = GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: onTap, child: w);
    }
    if (label == null) return w;
    return Semantics(
        button: button, selected: selected, label: label, child: w);
  }
}
