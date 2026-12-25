import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/sys.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';

/// (557) «حساباتك» جوّه الكارت الأزرق.
///
/// مينا اختار الشكل ده من موكين (E3 من E3/E4): سهم صغير تحت الرصيد، ولما
/// يتفتح الكارت بيكبر ويبان شريط نِسَب بعرض الكارت + صف لكل محفظة.
/// الشريط بيقول «فلوسي فين» بالنسبة، ومفيش أي رقم مطبوع عليه ولا جنبه —
/// الأرقام في الصفوف بس، والمجموع موجود مرة واحدة في «رصيد النهارده» تحت.
///
/// الحالة للجلسة بس: [blueAccountsOpen] في الذاكرة، مش في `rest`، فالتطبيق
/// بيرجع مقفول كل مرة يتفتح. ده طلب مينا نفسه: الافتراضي مقفول، ومفيش
/// تخزين على الجهاز.
final ValueNotifier<bool> blueAccountsOpen = ValueNotifier<bool>(false);

/// (557) مدة الفتح والقفل: ٣٠٠ms easeInOut — توقيت آبل في الفتح/القفل.
/// (كان في الموك ٢٨٠ easeOutCubic وده كان تقدير مني؛ مينا طلب ٣٠٠ easeInOut.)
const Duration kBlueFoldMs = Duration(milliseconds: 300);
const Curve kBlueFoldCurve = Curves.easeInOut;

/// (557) محفظة كما يراها الكارت الأزرق.
///
/// [amount] بالمحفظة نفسها (اللي بيتكتب في الصف)، و[weight] بالقيمة
/// الأساسية (اللي بيحدد نسبة الشريط) — المحفظة بعملة تانية بتتكتب بعملتها
/// وبتتحسب في النسبة بسعر الصرف، زي [totalBalance] بالحرف.
class BlueWallet {
  const BlueWallet({required this.name, required this.amount, required this.weight});

  final String name;
  final num amount;
  final num weight;
}

/// (557) نسب الشريط من ألف.
///
/// المحفظة اللي فوق الصفر بتاخد نسبة وزنها. اللي على صفر أو تحت (سالبة أو
/// صفر) بتاخد شعرة واحدة (١ من ١٠٠٠ = ٠٫١٪) عشان تفضل ظاهرة كجزء موجود
/// ومش بتاخد مساحة حد تاني. لو كل المحافظ صفر، الشريط بيتقسم بالتساوي.
List<int> shareFlex(List<num> weights) {
  final total = weights.fold<num>(0, (a, w) => a + (w > 0 ? w : 0));
  return [
    for (final w in weights)
      total <= 0
          ? 1
          : (w <= 0 ? 1 : (w * 1000 / total).round().clamp(1, 1000)),
  ];
}

/// (557) ألوان المحافظ في الشريط: ألوان النظام بترتيب ثابت، والدرجة
/// الغامقة في الوضع الداكن عشان الشريط يفضل مقروء على نفس الأزرق.
/// (557) أزرق النظام مش في القايمة: على كارت أزرق هو بيختفي تمامًا، والمحفظة
/// الأولى كانت بتطلع شريحة مش باينة. الستة اللي فاضلين كلهم بيقروا على الأزرق
/// في الوضعين.
const List<Color> _shareLight = [
  Sys.incomeLight,
  Sys.tealLight,
  Sys.purpleLight,
  Sys.pinkLight,
  Sys.yellowLight,
  Sys.warningLight,
];
const List<Color> _shareDark = [
  Sys.incomeDark,
  Sys.tealDark,
  Sys.purpleDark,
  Sys.pinkDark,
  Sys.yellowDark,
  Sys.warningDark,
];

/// (557) ألوان المبالغ على الأزرق: الأبيض هو الحالة العادية، والسالب بلون
/// أحمر فاتح مقروء على الأزرق — نفس اللون اللي خلية الديون في الكارت نفسه
/// بتستخدمه، فالكارت بيتكلم بلون واحد.
const Color kBlueAmount = Colors.white;
const Color kBlueNegAmount = Color(0xFFFF7B72);

Color shareTint(int i, Pal p) {
  final list = p.brightness == Brightness.dark ? _shareDark : _shareLight;
  return list[i % list.length];
}

/// (557) السهم + الجسم اللي بيكبر.
///
/// الكارت نفسه هو اللي بيكبر: الحرف ثابت ([kHomeCardRadius]) والظل واحد
/// وسطح الكارت (تدرّجاته) بيمتد على المساحة الجديدة لأنه `Positioned.fill`
/// جوه نفس الـStack — فالحركة بتبان كسطح واحد بيطول، مش ككارت تاني بيظهر.
class BlueAccountsFold extends StatelessWidget {
  const BlueAccountsFold({
    super.key,
    required this.rows,
    required this.cur,
    required this.open,
    required this.onToggle,
    this.onOpenWallet,
  });

  final List<BlueWallet> rows;

  /// عملة التطبيق — بتملا المحفظة اللي من غير عملة.
  final String cur;

  final bool open;
  final VoidCallback onToggle;

  /// وجهة الصف: شاشة المحافظ كلها. مفيش شاشة لمحفظة واحدة، والصف بيفتح
  /// اللي موجود بدل ما نخترع واحدة.
  final VoidCallback? onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final c = Colors.white.withValues(alpha: .82);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // السهم: زرار واحد بيعلن نفسه كمجموعة بتتفتح وبتقفل، وحالته معاه —
        // TalkBack/VoiceOver بيقولوا «حساباتك، مطوي/مفتوح» ويقروا الدوس.
        Semantics(
          key: const ValueKey('blueFoldSem'),
          button: true,
          expanded: open,
          label: t('home_accounts'),
          onTap: onToggle,
          excludeSemantics: true,
          child: GestureDetector(
            key: const ValueKey('blueFold'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                  top: Sp.x4, bottom: Sp.x2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t('home_accounts'),
                      style: TextStyle(
                          fontSize: Fs.cap,
                          fontWeight: FontWeight.w600,
                          color: c)),
                  const SizedBox(width: Sp.x4),
                  AnimatedRotation(
                    turns: open ? .5 : 0,
                    duration: kBlueFoldMs,
                    curve: kBlueFoldCurve,
                    child: Icon(CupertinoIcons.chevron_down, size: 13, color: c),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: kBlueFoldMs,
          curve: kBlueFoldCurve,
          alignment: AlignmentDirectional.topCenter,
          child: open
              ? _body(context, a.pal, t)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, Pal p, String Function(String) t) {
    final flex = shareFlex([for (final w in rows) w.weight]);
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x4, bottom: Sp.x8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // الشريط: نِسَب بس. مفيش رقم عليه ولا جنبه، ومفيش مسار رمادي
          // وراه — المساحة كلها أجزاء ملوّنة، فمفيش «خلفية» تبان غامقة
          // أو تختفي على الأزرق في الوضعين.
          Padding(
            padding:
                const EdgeInsetsDirectional.only(start: Sp.x24, end: Sp.x24),
            child: Row(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const SizedBox(width: Sp.x2),
                  Expanded(
                    flex: flex[i],
                    child: Container(
                      height: Sp.x6,
                      decoration: BoxDecoration(
                        color: shareTint(i, p),
                        borderRadius: BorderRadius.circular(Sp.x3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Sp.x10),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: Sp.x24, end: Sp.x24),
                child: Container(
                  height: 1 / MediaQuery.of(context).devicePixelRatio,
                  color: Colors.white.withValues(alpha: .18),
                ),
              ),
            _row(context, i, p),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, int i, Pal p) {
    final w = rows[i];
    final amt = amtText(w.amount, cur).trim();
    final body = Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding:
          const EdgeInsets.symmetric(horizontal: Sp.x24, vertical: Sp.x6),
      child: Row(
        children: [
          Container(
            width: Sp.x8,
            height: Sp.x8,
            decoration:
                BoxDecoration(color: shareTint(i, p), shape: BoxShape.circle),
          ),
          const SizedBox(width: Sp.x8),
          Expanded(
            child: Text(w.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
          const SizedBox(width: Sp.x8),
          Text(amt,
              maxLines: 1,
              style: TextStyle(
                  fontSize: Fs.bodyL,
                  fontWeight: FontWeight.w700,
                  // السالب بلون المصروف زي خلية الديون في نفس الكارت.
                  color: w.amount < 0 ? kBlueNegAmount : kBlueAmount)),
          const SizedBox(width: Sp.x6),
          Icon(CupertinoIcons.chevron_left,
              size: 12, color: Colors.white.withValues(alpha: .65)),
        ],
      ),
    );
    if (onOpenWallet == null) {
      return Semantics(
        key: ValueKey('blueWalletRow-$i'),
        label: w.name,
        value: amt,
        excludeSemantics: true,
        child: body,
      );
    }
    // الصف بيتقري بالاسم الأول وبعده المبلغ، وبينزل زي زرار.
    return Semantics(
      key: ValueKey('blueWalletRow-$i'),
      button: true,
      label: w.name,
      value: amt,
      onTap: onOpenWallet,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpenWallet,
        child: body,
      ),
    );
  }
}
