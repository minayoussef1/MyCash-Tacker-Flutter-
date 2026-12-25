import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/logic/home_logic.dart';
import '../core/logic/report_logic.dart' show monthName;
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'home_skin.dart' show homeCardDeco;
import 'kit.dart' show IosSeg;
import 'tip_card.dart' show TipCard, tipTint;

/// (557) «توقع نهاية الشهر» + «نصيحة اليوم» في كارت واحد بتابين — الشكل C
/// اللي مينا اختاره من تلاتة.
///
/// التاب المختار للجلسة بس ([fcTabSel])، زي «حساباتك»: مفيش حفظ على الجهاز.
/// الافتراضي محسوب مش مخزّن: التوقع لو عنده حاجة يقولها، وإلا النصيحة.
final ValueNotifier<int?> fcTabSel = ValueNotifier<int?>(null);

/// 0 = التوقع، 1 = النصيحة.
///
/// «عنده حاجة يقولها» = أي حالة غير `need`. التوقع بيرجع `need` لما الحركات
/// المتغيّرة أقل من ٣ أو الشهر لسه في أوله، وساعتها الرسالة الوحيدة اللي
/// عنده «سجّل كام عملية كمان» — دي مش توقع، فالكارت بيفتح على النصيحة.
int defaultFcTab({required bool hasForecast}) => hasForecast ? 0 : 1;

/// (557) الكارت. كل الأرقام جاهزة من الرئيسية — الكارت مابيحسبش حاجة،
/// عشان الحساب يفضل في مكان واحد ([forecast] و[getTip]).
class ForecastTipCard extends StatelessWidget {
  const ForecastTipCard({
    super.key,
    required this.fc,
    required this.tip,
    required this.cur,
    this.showForecast = true,
    this.showTip = true,
  });

  final Forecast fc;
  final Tip? tip;
  final String cur;

  /// مفتاح الإعدادات: مقفول = تاب التوقع مش موجود.
  final bool showForecast;

  /// مفتاح الإعدادات: مقفول = تاب النصيحة مش موجود.
  final bool showTip;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final tipText = (tip?.text ?? '').trim();
    final hasTip = tip != null && tipText.isNotEmpty;
    final hasFc = fc.kind != 'need';

    // (557) تاب التوقع بيظهر لما يكون فيه توقع يقول حاجة، مش لما المفتاح
    // يبقى مفتوح وبس: توقع «need» رسالته الوحيدة «سجّل كام عملية كمان»،
    // وده مش توقع — فالحساب الفاضي بيفضل كارت نصيحة واحد زي ٣٧٦ بالحرف.
    final showFcTab = showForecast && hasFc;
    final showTipTab = showTip && hasTip;
    // المفتاحين مقفولين (أو مفيش نصيحة والتوقع مقفول) = مفيش كارت خالص.
    if (!showFcTab && !showTipTab) return const SizedBox.shrink();
    // تاب واحد = نفس كارت ٥٥٦ بالحرف، من غير سيجمنت بتاب واحد.
    if (!showFcTab) return TipCard(tip: tip);

    return ValueListenableBuilder<int?>(
      valueListenable: fcTabSel,
      builder: (c, sel, _) {
        final int eff;
        if (showTipTab && showFcTab) {
          eff = (sel == 0 || sel == 1) ? sel! : defaultFcTab(hasForecast: hasFc);
        } else {
          eff = showFcTab ? 0 : 1;
        }
        return Padding(
          padding: const EdgeInsets.only(top: Sp.x12),
          child: Container(
            key: const ValueKey('fcCardC'),
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: homeCardDeco(p),
            padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x14, Sp.x18, Sp.x18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showTipTab)
                  SizedBox(
                    height: 32,
                    child: IosSeg<int>(
                      keyPrefix: 'fcSeg',
                      value: eff,
                      onChanged: (v) => fcTabSel.value = v,
                      items: [
                        (0, t('fc_title')),
                        (1, t('tip_title')),
                      ],
                    ),
                  )
                else
                  Text(t('fc_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w800,
                          color: p.text)),
                const SizedBox(height: Sp.x12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: eff == 0 ? _fcBody(a, p) : _tipBody(a, p, tip!),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _fcBody(AppScope a, Pal p) {
    final t = a.tr.t;
    final String big;
    String? sub;
    switch (fc.kind) {
      case 'ok':
        big = amtText(fc.end.round(), cur);
        // (557) عدد الأيام اتشال من السطر: «على {n} يوم» غلط في العربي مع
        // ٣–١٠ (الصح «أيام»)، والجملة من غير الرقم أقصر وأصح.
        sub = t('fc_sub').replaceFirst('{a}', amtText(fc.avg.round(), cur));
      case 'short':
        big = t('fc_short');
      case 'run':
        big = t('fc_run')
            .replaceFirst('{d}', d2a(fc.day))
            .replaceFirst('{m}', monthName(fc.month, a.tr.lang));
      default:
        big = t('fc_need');
    }
    return Column(
      key: const ValueKey('fcBody'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(big,
            style: TextStyle(
                fontSize: fc.kind == 'ok' ? Fs.p22 : Fs.bodyL,
                fontWeight: fc.kind == 'ok' ? FontWeight.w800 : FontWeight.w600,
                height: 1.35,
                color: p.text)),
        if (sub != null) ...[
          const SizedBox(height: Sp.x2),
          Text(sub,
              style: TextStyle(fontSize: Fs.cap, height: 1.35, color: p.mut)),
        ],
      ],
    );
  }

  Widget _tipBody(AppScope a, Pal p, Tip tip) => Row(
        key: const ValueKey('tipBody'),
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tipTint(tip.kind, p),
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Text(tip.icon, style: const TextStyle(fontSize: Fs.p18)),
          ),
          const SizedBox(width: Sp.x12),
          Expanded(
            child: Text(tip.text,
                style: TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    color: p.text)),
          ),
        ],
      );
}
