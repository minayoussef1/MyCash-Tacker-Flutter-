import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/sms/sms_fail.dart';
import '../core/sms/sms_unread.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'add_screen.dart';
import 'home_skin.dart' show disclosureIcon;
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'stack_menu.dart' show showAppSheet;
import 'widgets.dart';

/// (288) رسالة من مصدر متابع، والتطبيق مقدرش يقرا منها مبلغ.
/// بدل ما تختفي من غير أثر، بتظهر هنا: تضيفها بإيدك أو تتجاهلها.
///
/// (558) الشكل بقى زي شاشة السجل: كارت لكل يوم، وفوقه باند هادي فيه
/// «النهارده / امبارح / التاريخ». وكل صف بقى يقول **سبب** فشل القراءة
/// بالكلام، والنص الأصلي بيتفتح لما تدوس على الصف — القايمة بتشرح،
/// والدوس بيورّي. النص مش بيتعرض في القايمة نفسها.
class SmsUnreadScreen extends ConsumerWidget {
  const SmsUnreadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final items = SmsUnread.all(d);
    final now = DateTime.now();
    final groups = SmsUnread.byDay(items);
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('sms_unread_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            IosCard(
              child: Text(t('sms_unread_sub'),
                  style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
            ),
            // (558) القايمة فاضية = مفيش حاجة بتترسم خالص. مفيش كارت فاضي
            // بيقول «مفيش رسائل هنا» — الشاشة نفسها بتوصل ليها بس لما يبقى
            // فيه رسائل (صفها في شاشة رسايل البنك بيظهر بعددها).
            if (groups.isNotEmpty) const SizedBox(height: Sp.x12),
            for (final g in groups)
              IosGroup(rows: [
                _band(a, g.$1, now),
                for (final m in g.$2)
                  _row(context, ref, a, n, d, m, items.indexOf(m)),
              ]),
          ],
        ),
      ),
    );
  }

  /// باند اليوم — نفس شكل باند السجل: خلفية أهدى من الكارت، نص صغير w600،
  /// ومقروء كعنوان قسم لـTalkBack/VoiceOver.
  Widget _band(AppScope a, String iso, DateTime now) {
    final p = a.pal;
    final dark = p.text.computeLuminance() > .5;
    final label = SmsUnread.dayLabel(a.tr, iso, now);
    return Semantics(
      header: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        color: dark ? p.inp : const Color(0xFFF6F6F8),
        padding: const EdgeInsetsDirectional.fromSTEB(Sp.x14, Sp.x8, Sp.x14, Sp.x8),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: Fs.small,
                      height: 1,
                      fontWeight: FontWeight.w600,
                      color: p.text)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, WidgetRef ref, AppScope a, AppNotifier n,
      AppData d, Map<String, dynamic> m, int at) {
    final t = a.tr.t;
    final p = a.pal;
    final sender = '${m['s'] ?? ''}';
    final reason = t(SmsFail.keyOf(SmsUnread.reasonOf(m)));
    final when = _hhmm(m['t']);

    void open() => showAppSheet<void>(
          context,
          _RawSheet(sender: sender, body: SmsUnread.bodyOf(m), when: when),
          compact: true,
        );

    return IosSwipeRow(
      background: p.card ?? p.inp,
      actions: [
        Center(
          child: PressDim(
            onTap: () => SmsUnread.drop(n, d, at),
            child: _pill(t('sms_unread_ignore'), p),
          ),
        ),
        Center(
          child: PressDim(
            onTap: () => openAddScreen(context, focusAmount: true),
            child: _pill(t('sms_unread_add'), p),
          ),
        ),
      ],
      child: Semantics(
        key: ValueKey('unreadRow-$at'),
        button: true,
        label: sender,
        value: reason,
        onTap: open,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Sp.x14, vertical: Sp.x10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sender,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: Fs.p13_5,
                              color: p.text)),
                      const SizedBox(height: Sp.x2),
                      // السبب بيلتف على كذا سطر — العربي الطويل بيتقصّ
                      // في الصفوف اللي سطر واحد، وده الصف اللي لازم يتقرا.
                      Text(reason,
                          softWrap: true,
                          maxLines: 3,
                          style: TextStyle(
                              fontSize: Fs.small,
                              height: 1.35,
                              color: p.mut)),
                    ],
                  ),
                ),
                const SizedBox(width: Sp.x8),
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: Sp.x2),
                  child: Text(when,
                      style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                ),
                const SizedBox(width: Sp.x4),
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: Sp.x3),
                  child: Icon(disclosureIcon(context),
                      size: 12, color: p.mut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String label, Pal p) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x6),
        decoration: BoxDecoration(
          color: p.inp,
          borderRadius: BorderRadius.circular(Rd.s),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: Fs.small, fontWeight: FontWeight.w600, color: p.text)),
      );

  String _hhmm(Object? v) {
    final ms = v is int ? v : int.tryParse('$v');
    if (ms == null) return '';
    final x = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
  }
}

/// (558) الورقة اللي بتفتح على الصف: نص الرسالة زي ما وصل، عشان المستخدم
/// يقراه ويسجّله بإيده لو المحلّل عمره ما هيفهمه.
class _RawSheet extends StatelessWidget {
  const _RawSheet({required this.sender, required this.body, required this.when});

  final String sender;
  final String body;
  final String when;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x6, Sp.x18, Sp.x18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('unread_raw_title'),
              style: TextStyle(
                  fontSize: Fs.title,
                  fontWeight: FontWeight.w800,
                  color: p.text)),
          const SizedBox(height: Sp.x4),
          Text('$sender${when.isEmpty ? '' : ' · $when'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: Fs.small, color: p.mut)),
          const SizedBox(height: Sp.x12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 240),
            padding: const EdgeInsets.all(Sp.x12),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.m),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                // الرسائل القديمة (قبل 558) اتحفظت من غير نص.
                body.isEmpty ? t('unread_raw_none') : body,
                key: const ValueKey('unreadRawBody'),
                style: TextStyle(
                    fontSize: Fs.body, height: 1.5, color: p.text),
              ),
            ),
          ),
          const SizedBox(height: Sp.x16),
          Row(
            children: [
              Expanded(
                child: PressDim(
                  onTap: () {
                    Navigator.of(context).pop();
                    openAddScreen(context, focusAmount: true);
                  },
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: a.acc[0],
                      borderRadius: BorderRadius.circular(Rd.l),
                    ),
                    child: Text(t('sms_unread_add'),
                        style: const TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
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
