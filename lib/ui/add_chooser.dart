/// (441) اختيار طريقة الإضافة: صوتي/يدوي + كرر آخر عملية + الأكتر استخدامًا
/// + اختصارات. كان جوّه voice_sheet.dart؛ اتشال منه لما شيت الصوت اتقفل،
/// ومحتواه زي ما هو ما عدا شريحة الصوت اللي بقت تفتح الكومبوزر.
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import '../core/sms/sms_inbox.dart';
import 'add_screen.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'sms_screen.dart' show openBankSms;
import 'stack_menu.dart';
import '../core/theme/sys.dart';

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
                      color: Sys.expenseLight,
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
    row(CupertinoIcons.person_2_fill, Sys.incomeLight, t('chooser_debt'), () {
      Navigator.pop(context);
      openAddScreen(context, openTypes: true);
    }),
    if (smsPend > 0)
      row(CupertinoIcons.chat_bubble_fill, Sys.blueDark, t('chooser_sms'), () {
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
            // (441) الصوت بقى الكومبوزر: الفورم بيتفتح والتسجيل شغال فيه.
            tile(CupertinoIcons.mic_fill, t('chooser_voice'), () {
              Navigator.pop(context);
              openAddScreen(context, voice: true);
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
