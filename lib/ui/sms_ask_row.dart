// (549) اقتراح مصدر جديد: مكانه بقى صف هادي في آخر كارت «حساباتك»، مش كارت
// في نص الرئيسية. الصف بيفتح شيت فيه الشرح الكامل و«أضفه كمصدر» و«تجاهل».
//
// الفكرة: السؤال ده بييجي مرة أو مرتين وبيتلغي، فمش بياخد مكان دائم في الفيد.
// الصف موجود بس طول ما فيه مرسل متلقط ومش متسجل ومش متجاهَل.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sms/sms_ask.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'home_skin.dart' show disclosureIcon;
import 'ios_list.dart';
import 'stack_menu.dart';

/// الصف: سطر واحد، نفس مقاسات صف المحفظة اللي فوقه (44 ارتفاع، حشو 16،
/// تايل 30، فجوة 12)، وخط الشعرة فوقه بنفس إزاحة باقي الصفوف.
class SmsAskRow extends ConsumerWidget {
  final String who;

  /// (557) الصف اتنقل لشيت الجرس وبقى أول صف في الكارت المجمّع، فالفاصل
  /// اللي فوقه بيتشال لما يبقى فوقه حرف الكارت.
  final bool topDivider;

  const SmsAskRow({super.key, required this.who, this.topDivider = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final label = t('sms_ask_row_sem').replaceFirst('{s}', who);
    return Column(
      children: [
        if (topDivider)
          Padding(
            padding: const EdgeInsetsDirectional.only(
                start: Sp.x16 + 30 + Sp.x12, end: Sp.x16),
            child: Container(
              height: 1 / MediaQuery.of(context).devicePixelRatio,
              color: Colors.black.withValues(alpha: .09),
            ),
          ),
        Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: PressHighlight(
            onTap: () => _open(context, ref, who),
            child: ConstrainedBox(
              key: const ValueKey('smsAskRow'),
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x4),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: a.acc[0].withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(Rd.xs),
                      ),
                      child: Icon(CupertinoIcons.person_crop_circle_badge_plus,
                          size: 17, color: a.acc[0]),
                    ),
                    const SizedBox(width: Sp.x12),
                    Expanded(
                      child: Text(who,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Fs.bodyL,
                              fontWeight: FontWeight.w500,
                              color: p.text)),
                    ),
                    const SizedBox(width: Sp.x8),
                    Icon(disclosureIcon(context), size: 13, color: p.mut),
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

/// بيفتح الشيت وبعدين ينفّذ اللي اتختار. الشيت نفسه مابيلمسش البيانات: بيرجع
/// 'add' أو 'skip'، والقرار بيتنفّذ هنا بعد ما الشيت يقفل.
Future<void> _open(BuildContext context, WidgetRef ref, String who) async {
  final a = AppScope.of(context);
  final choice = await showAppSheet<String>(
    context,
    _AskSheet(who: who),
    compact: true,
  );
  if (!context.mounted || choice == null) return;
  final n = ref.read(appProvider.notifier);
  if (choice == 'skip') {
    SmsAsk.skip(n, ref.read(appProvider), who);
    return;
  }
  // «أضفه كمصدر»: النوع مش بيتفترض — بنسأل قبل الإضافة، لأن النوع بيغيّر
  // طريقة قراءة الرسالة (فاتورة مقابل حركة). نفس السؤال اللي كان في 527.
  final type = await _pickType(context, a);
  if (type == null || !context.mounted) return;
  final d = ref.read(appProvider);
  final list = [
    for (final src in SmsInbox.sources(d)) src.toJson(),
    {'name': who, 'type': type},
  ];
  n.setRest('smsSenders', list);
  SmsAsk.drop(n, d, who);
}

/// محتوى الشيت: العنوان، الشرح كامل، و«تجاهل» + «أضفه كمصدر».
/// نفس مقاسات شيتات التطبيق (18/6/18/18، عنوان 17 w800، شرح 12.5 سطر 1.7،
/// أزرار 50 وRd.l) — الشيت نفسه بيحط الإزاحة 8 والقطر والحشو 16.
class _AskSheet extends StatelessWidget {
  final String who;
  const _AskSheet({required this.who});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x6, Sp.x18, Sp.x18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('sms_ask_head').replaceFirst('{s}', who),
              style: TextStyle(
                  fontSize: Fs.title,
                  fontWeight: FontWeight.w800,
                  color: p.text)),
          const SizedBox(height: Sp.x10),
          Text(t('sms_ask_sub'),
              style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
          const SizedBox(height: Sp.x16),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: t('sms_ask_skip'),
                  excludeSemantics: true,
                  child: PressDim(
                    onTap: () => Navigator.of(context).pop('skip'),
                    child: Container(
                      key: const ValueKey('smsAskSkip'),
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.inp,
                        borderRadius: BorderRadius.circular(Rd.l),
                      ),
                      child: Text(t('sms_ask_skip'),
                          style: TextStyle(
                              fontWeight: FontWeight.w700, color: p.text)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Sp.x8),
              Expanded(
                flex: 2,
                child: Semantics(
                  button: true,
                  label: t('sms_ask_add'),
                  excludeSemantics: true,
                  child: PressDim(
                    onTap: () => Navigator.of(context).pop('add'),
                    child: Container(
                      key: const ValueKey('smsAskAdd'),
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: a.acc[0],
                        borderRadius: BorderRadius.circular(Rd.l),
                      ),
                      child: Text(t('sms_ask_add'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// (527) شيت صغير بتلات اختيارات — مش صف تالت في الكارت.
Future<String?> _pickType(BuildContext context, AppScope a) {
  final t = a.tr.t;
  return showAppSheet<String>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t('sms_ask_pick'),
            style: TextStyle(fontSize: Fs.navTitle, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        IosGroup(rows: [
          for (final e in const [
            ('bank', 'sms_ask_bank'),
            ('wallet', 'sms_ask_wallet'),
            ('bills', 'sms_ask_bills'),
          ])
            PressHighlight(
              onTap: () => Navigator.of(context).pop(e.$1),
              child: ConstrainedBox(
                key: ValueKey('smsAskType-${e.$1}'),
                constraints: const BoxConstraints(minHeight: 44),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x14, vertical: Sp.x10),
                    child: Text(t(e.$2),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
        ]),
      ],
    ),
    fitContent: true,
  );
}
