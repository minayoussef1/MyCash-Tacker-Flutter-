import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../core/logic/finance.dart';
import '../core/theme/display_prefs.dart';
import 'grad_paint.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'blue_accounts.dart';
import 'home_skin.dart';
import 'ios_list.dart' show PressDim;
import 'motion.dart';

/// (379) كارت الرئيسية: الرقم اليومي — اللي يقدر يصرفه النهارده.
///
/// السطح أزرق مسطّح (تعبئة واحدة بلون التطبيق)، مش تدرّج: التدرّج هو الحاجة
/// الوحيدة في الشكل اللي بتقرا كتطبيق بنك مش كتطبيق من آبل، ومسطّحات آبل
/// المشبعة مسطّحة.
///
/// الترتيب مقصود: التسمية، الرقم، وبعده السطرين — و«صرفت النهارده» أوضح من
/// «المتاح» لأن دي اللي محتاجة تتقرا بلمحة، والتانية سياق.
///
/// القواعد: المتاح سالب → «مفيش حاجة النهارده» بالكلام مش صفر. آخر يوم في
/// الشهر → المتاح كله هو رقم النهارده (شوف [dailyAllowance]).
class TodayCard extends StatelessWidget {
  /// الرقم اليومي محسوب مسبقًا من [dailyAllowance].
  final num daily;
  final DailyState state;

  /// المصروف النهارده، والمتاح بعد الديون والفواتير.
  final num spentToday, available;

  /// العملة، وتخبية الأرقام (عين الهيدر).
  final String cur;
  final bool hidden;

  /// (392) اللي اتصرف الشهر ده (لسه مستخدم في سطر الميزانية).
  final num monthSpent;

  /// (548) صافي الديون: اللي ليك ناقص اللي عليك. موجب = ليك أكتر.
  final num debtsNet;

  /// (548) الخلية التالتة بقت مدخل شاشة الديون — كانت ميزانية الشهر
  /// والخطة بقى مدخلها رسمة المحفظة.
  final VoidCallback? onDebtsTap;

  /// (529bc) «رصيد النهارده» في الشريط: الرقم اللي كان في الهيدر.
  final num balance;

  /// (557) المحافظ اللي جوه الكارت: سهم «حساباتك» + شريط النسب + الصفوف.
  /// فاضية = مفيش سهم خالص (زي مستخدم لسه ماعملش محفظة).
  final List<BlueWallet> wallets;

  /// (557) وجهة صف المحفظة: شاشة المحافظ كلها.
  final VoidCallback? onWalletsTap;

  /// (522) سطر ميزانية الشهر بيفتح الخطة. الكارت نفسه مش بيتداس.
  final VoidCallback? onPlanTap;

  /// (379) «يكفي كام يوم» — بيتحسب في الشاشة من المتاح ومتوسط الصرف،
  /// وبيظهر بس لما المدة تبقى قصيرة. مفيش رقم = مفيش كلام.
  final int? runway;

  const TodayCard({
    super.key,
    required this.daily,
    required this.state,
    required this.spentToday,
    required this.available,
    required this.cur,
    this.hidden = false,
    this.runway,
    this.monthSpent = 0,
    this.debtsNet = 0,
    this.onDebtsTap,
    this.balance = 0,
    this.onPlanTap,
    this.wallets = const [],
    this.onWalletsTap,
  });

  /// تحت كده المدة قصيرة: أسبوع. فوق كده الرقم بيتكلم لوحده.
  static const int shortRunwayDays = 7;


  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;

    // (385) الرقم الكبير = اللي فاضل له فعلًا يصرفه النهارده. كمية واحدة
    // وأربع تسميات، عشان الكارت ما يقولش حاجة ويناقضها بسطر تحته:
    //   عادي:        الميزانية اليومية − اللي اتصرف النهارده
    //   تعدّي:       نفس الرقم، سالب
    //   صفر بالظبط:  صفر
    //   شهر بعجز:    المتاح بتاع الشهر، سالب، تحت «المتاح»
    // البِل الأحمر (+218) اتشال: كان بيقول الحقيقة اللي المفروض يقولها
    // الرقم نفسه، وكان بيخلي الكارت يتناقض مع نفسه.
    final num remainingToday = daily - spentToday;
    final bool monthDeficit = state == DailyState.short;
    final num big = monthDeficit ? available : remainingToday;
    final bool over = !monthDeficit && remainingToday < 0;
    final bool done = !monthDeficit && remainingToday == 0;

    final label = hidden
        ? t('today_neutral')
        : monthDeficit
            ? t('today_short')
            : state == DailyState.lastDay
                ? t('today_last_day')
                : over
                    ? t('today_over')
                    : done
                        ? t('today_done')
                        : t('today_can_spend');

    // (529bc) الكارت بقى زي المرجع اللي مينا بعته بالحرف: تدرّج قطري،
    // كبسولة فوق يمين، الرقم الكبير تحتها، رسم المحفظة على الشمال، وشريط
    // تحت بثلاث خانات بينهم فواصل.
    // (487ج) الرقم الكبير بالقيمة المطلقة: الكبسولة فوق («ناقص عليك»)
    // هي اللي شايلة الإشارة، والسالب في نص عربي كان بيقرا «٩٦- ج.م».
    String n(num v) => hidden ? '••••' : fmtNum(v.abs().round());
    // (487ج) الرقم الكبير وحده بالقيمة المطلقة (الكبسولة شايلة الإشارة).
    // (488) وكل رقم تاني في الكارت لازم يفضل بإشارته — «المتاح» كان بيطلع
    // موجب وهو سالب، فالكارت كان بيقول رصيد غلط.
    String m(num v) => hidden ? kMask : '${fmtNum(v.round())} $cur';

    // (548) valueColor/valueText: خلية الديون بتلوّن الرقم حسب الإشارة
    // وبتكتبه بنص جاهز (عشان علامة LRM قبل الإشارة).
    Widget cell(IconData icon, String label, num value,
        {VoidCallback? onTap,
        Color valueColor = Colors.white,
        String? valueText}) {
      final content = Padding(
        padding: const EdgeInsets.symmetric(vertical: Sp.x12),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // (529bc) السطر كله بيتصغّر مع بعضه: التسمية بلغات تانية أطول من
          // العربي، وكانت بتتقص عند حرف الكارت في الإسباني.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 13, color: const Color(0xE6FFFFFF)),
                  const SizedBox(width: 4),
                  Text(label,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: Fs.cap,
                          fontWeight: FontWeight.w500,
                          color: Color(0xE6FFFFFF))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimNum(
              value: value,
              builder: (c, v) => Text(valueText ?? m(v),
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: Fs.p13_5,
                      fontWeight: FontWeight.w700,
                      color: valueColor)),
            ),
          ),
        ],
      ),
      );
      if (onTap == null) return content;
      // (522) منطقة دوس ٤٤ على الأقل، والخلية نفسها بتبقى في نصها.
      return PressDim(
        onTap: onTap,
        child: Semantics(
          button: true,
          label: label,
          // (529bc) أقل ارتفاع ٤٤ من غير سقف: عند خط ١٣٠٪ الخلية بتطول
          // شوية، وSizedBox ثابت كان بيعمل overflow ٥px.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(child: content),
          ),
        ),
      );
    }

    // (487ب) شريط الفوتر بقى باند جوه الكارت بفاصل هواء فوقه وحوافه
    // متدوّرة، وأغمق من الجسم ~٨ درجات (كان ٣)، والفواصل بتاخد ارتفاع
    // الشريط كله زي المرجع.
    final strip = Container(
      margin: const EdgeInsetsDirectional.fromSTEB(Sp.x8, Sp.x6, Sp.x8, Sp.x8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .045),
        borderRadius: BorderRadius.circular(Rd.l),
      ),
      padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
      child: IntrinsicHeight(
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // (487) ترتيب المرجع من اليمين للشمال: رصيد النهارده، المتاح،
          // ميزانية الشهر. كان معكوس، والـRow في RTL بيبدأ من اليمين.
          Expanded(
            child: cell(CupertinoIcons.time, t('today_balance'), balance),
          ),
          const _StripDivider(),
          Expanded(
            child: cell(CupertinoIcons.creditcard, t('today_available'),
                available),
          ),
          const _StripDivider(),
          // (548) الخلية التالتة: صافي الديون، وهي مدخل شاشة الديون —
          // الشاشة كانت مبنية في الشل من غير أي زرار بيوصلها.
          Expanded(
            child: cell(
              CupertinoIcons.person_2,
              t('nav_debts'),
              debtsNet,
              onTap: onDebtsTap,
              // موجب/سالب لونهم بيتغيّر؛ الصفر بيفضل لون الخلية العادي.
              valueColor: debtsNet < 0
                  ? const Color(0xFFFF7B72)
                  : debtsNet > 0
                      ? const Color(0xFF4BE07A)
                      : Colors.white,
              // (548) علامة LRM قبل الإشارة: من غيرها «+4,200» بتطلع
              // «4,200+» و«-2,950» بتطلع «ج.م -2,950» في نص عربي.
              // (561) الاتجاه في كلام مش في لون بس: «ليك» أو «عليك» جنب
              // الرقم، والتسمية «الديون» زي ما هي. الرقم والكلمة في سطر
              // واحد جوه FittedBox، فمهما كبر المبلغ السطر بيصغر مش بيكسر
              // العمود.
              valueText: hidden
                  ? kMask
                  : debtsNet == 0
                      ? m(0)
                      : debtsNet > 0
                          ? '\u200E+${m(debtsNet)} ${t('debts_for_you')}'
                          : '\u200E-${m(debtsNet.abs())} ${t('debts_you_owe')}',
            ),
          ),
        ],
        ),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kHomeCardRadius),
        // (487ب) تدرّج المرجع أفقي مش قطري: فاتح عند المحفظة (نهاية
        // الاتجاه) وغامق عند بداية السطر، بالألوان المأخوذة منه بالقياس.
        boxShadow: noShadows ? null : [
          // (529bd) ظل منتشر مش طبقة تانية: بلور أوسع وشفافية أقل ومسافة
          // أقصر، فالحرف بيذوب في الخلفية بدل ما يبان مستطيل متدوّر وراه.
          // (535) ظل واحد بدل اتنين: التاني كان blurRadius ٧٠ مع spreadRadius
          // ١٠ — أغلى ظل في الشاشة، بيتحسب كل فريم وهو شبه مش باين تحت
          // الأول. الشفافية اتجمّعت في الظل الواحد (٠٫١٠ + ٠٫٠٦ ≈ ٠٫١٤)
          // فالعمق زي ما هو تقريبًا وطبقة الـsaveLayer اتشالت.
          BoxShadow(
            color: const Color(0xFF1B4FA0).withValues(alpha: .14),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // (547) سطح الكارت: نفس تدرّج 487ب لكن بشيدر متخزّن.
          Positioned.fill(
            child: CustomPaint(
              painter: ShaderRectPainter(
                'today-base',
                gradient: const LinearGradient(
                  begin: AlignmentDirectional.centerEnd,
                  end: AlignmentDirectional.centerStart,
                  colors: [
                    Color(0xFF0552DE),
                    Color(0xFF0340C7),
                    Color(0xFF0032AF)
                  ],
                  stops: [0, .55, 1],
                ),
                solid: noGradients ? const Color(0xFF0552DE) : null,
              ),
            ),
          ),
          // لمعة دائرية فوق شمال + لمعة قطرية رقيقة على السطح.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: ShaderRectPainter(
                  'today-gloss',
                  gradient: RadialGradient(
                    center: const Alignment(-.75, -.95),
                    radius: .95,
                    colors: [
                      Colors.white.withValues(alpha: .22),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                  solid: noGradients ? Colors.transparent : null,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: ShaderRectPainter(
                  'today-sheen',
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerEnd,
                    end: AlignmentDirectional.centerStart,
                    colors: [
                      Colors.white.withValues(alpha: .05),
                      Colors.white.withValues(alpha: 0),
                    ],
                    stops: const [0, .62],
                  ),
                  solid: noGradients ? Colors.transparent : null,
                ),
              ),
            ),
          ),
          // (487ب) غمقان رأسي خفيف زي المرجع (أغمق ~٥٪ تحت).
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: ShaderRectPainter(
                  'today-bottom',
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: .04),
                    ],
                    stops: const [.55, 1],
                  ),
                  solid: noGradients ? Colors.transparent : null,
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                    Sp.x24, Sp.x12, Sp.x24, Sp.x4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        // (488) المرجع: الكبسولة والرقم على خط بادينج
                        // الكارت اليمين. end في RTL كان بيحطّهم شمال.
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // الكبسولة فوق يمين.
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: Sp.x12, vertical: Sp.x6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(Rd.pill),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: .26),
                                  width: .6),
                              boxShadow: noShadows ? null : [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: .12),
                                  blurRadius: 14,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: Fs.p11_5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white)),
                                ),
                                const SizedBox(width: 4),
                                const Icon(CupertinoIcons.bolt_fill,
                                    size: 12, color: Color(0xFFFFD34D)),
                              ],
                            ),
                          ),
                          const SizedBox(height: Sp.x14),
                          // الرقم الكبير مع العملة جنبه.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                AnimNum(
                                    value: big,
                                    builder: (c, v) => Text(n(v),
                                        textDirection: v < 0
                                            ? TextDirection.ltr
                                            : null,
                                        maxLines: 1,
                                        style: const TextStyle(
                                            fontSize: Fs.p62,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                            height: 1.0))),
                                if (!hidden) const SizedBox(width: 6),
                                if (!hidden)
                                  Text(cur,
                                      style: const TextStyle(
                                          fontSize: Fs.big,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Sp.x8),
                    // (529bc) المحفظة على شمال الكارت زي المرجع، وهي زرار
                    // بيفتح شاشة الخطة.
                    // (529be) جلو دائري كبير ورا المحفظة زي المرجع.
                    SizedBox(
                      width: 120,
                      height: 110,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    const Color(0xFFFFFFFF)
                                        .withValues(alpha: .20),
                                    const Color(0xFFFFFFFF)
                                        .withValues(alpha: .07),
                                    const Color(0xFFFFFFFF).withValues(alpha: 0),
                                  ],
                                  stops: const [0, .55, 1],
                                ),
                              ),
                            ),
                          ),
                          WalletArtButton(
                            onTap: onPlanTap,
                            label: t('home_wallet_plan'),
                            width: 120,
                            height: 110,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // (557) الحسابات جوّه الكارت: السهم تحت الرقم، والجسم بيتفتح
              // بين السهم والشريط — الشريط التلات خانات بيفضل آخر حاجة في
              // الكارت زي ما هو.
              if (wallets.isNotEmpty)
                ValueListenableBuilder<bool>(
                  valueListenable: blueAccountsOpen,
                  builder: (c, open, _) => BlueAccountsFold(
                    rows: wallets,
                    cur: cur,
                    open: open,
                    onToggle: () => blueAccountsOpen.value = !open,
                    onOpenWallet: onWalletsTap,
                  ),
                ),
              strip,
            ],
          ),
        ],
      ),
    );
  }
}

/// فاصل رفيع بين خانات شريط الكارت.
class _StripDivider extends StatelessWidget {
  const _StripDivider();

  @override
  Widget build(BuildContext context) => Container(
        width: .5,
        color: Colors.white.withValues(alpha: .22),
      );
}
