import 'package:flutter/material.dart';

import '../core/logic/home_logic.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/sys.dart';
import '../core/theme/tokens.dart';
import 'home_skin.dart' show homeCardDeco;

/// (556) كارت «نصيحة اليوم» في آخر الرئيسية.
///
/// الشكل من تطبيق Tips بتاع آبل: الأيقونة والعنوان على سطر واحد، والأيقونة
/// في الطرف التاني (شمال في العربي)، والنصيحة تحتها بعرض الكارت. من غير
/// سهم ومن غير عنوان فوقه ومن غير زرار — الكارت بيتقرا كمحتوى.
///
/// الكارت بياخد ديكوره من [homeCardDeco] — نفس سطح وحرف وظل كارت الحركات،
/// مش أرقام مكرّرة هنا.
///
/// لون مربع الأيقونة بيتحدد من [Tip.kind] اللي [getTip] بيرجّعه، مش من
/// النص: كل نوع ليه لون من ألوان النظام عند آبل، وكلهم تلوين هادي على سطح
/// الكارت (والشدة أعلى شوية في الداكن عشان ما يختفيش).
class TipCard extends StatelessWidget {
  const TipCard({super.key, required this.tip});

  /// النصيحة المحسوبة في الرئيسية. null = مفيش كارت خالص.
  final Tip? tip;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = tip;
    final text = (t?.text ?? '').trim();
    // (556) مفيش نصيحة = مفيش كارت. مش كارت فاضي.
    if (t == null || text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x12),
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: homeCardDeco(p),
        padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x16, Sp.x18, Sp.x18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(a.tr.t('tip_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w800,
                          color: p.text)),
                ),
                const SizedBox(width: Sp.x12),
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tipTint(t.kind, p),
                    borderRadius: BorderRadius.circular(Rd.s),
                  ),
                  child: Text(t.icon, style: const TextStyle(fontSize: Fs.p18)),
                ),
              ],
            ),
            const SizedBox(height: Sp.x8),
            Text(text,
                style: TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    color: p.text)),
          ],
        ),
      ),
    );
  }
}

/// (556) لون مربع الأيقونة حسب نوع النصيحة: ألوان النظام عند آبل نفسها
/// (نفس العيلة اللي التطبيق بيستخدمها في الأيقونات والحالات)، مش ألوان
/// مستوردة. التلوين بيتحسب فوق سطح الكارت، فالوضع الداكن بياخد شدة أعلى
/// شوية عشان المربع ما يختفيش على الأسود.
Color tipTint(String kind, Pal p) {
  final Color base;
  switch (kind) {
    case 'income':
      base = Sys.incomeLight;
    case 'budget':
      base = Sys.warningLight;
    case 'bill':
      base = Sys.expenseLight;
    case 'debts':
      base = Sys.purpleLight;
    case 'tithe':
      base = Sys.tealLight;
    case 'start':
      base = Sys.indigoLight;
    case 'habit':
    default:
      base = Sys.blueLight;
  }
  final dark = p.brightness == Brightness.dark;
  return Color.alphaBlend(
      base.withValues(alpha: dark ? .26 : .14), p.brightness == Brightness.dark ? const Color(0xFF1C1C1E) : const Color(0xFFF9F9FB));
}
