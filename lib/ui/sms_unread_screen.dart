import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sms/sms_unread.dart';
import '../core/state/app_state.dart';
import '../core/i18n/names.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'add_screen.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'widgets.dart';

/// (288) رسالة من مصدر متابع، والتطبيق مقدرش يقرا منها مبلغ.
/// بدل ما تختفي من غير أثر، بتظهر هنا: تضيفها بإيدك أو تتجاهلها.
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
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
            children: [
              IosSubHeader(title: t('sms_unread_title')),
              IosCard(
                child: Text(t('sms_unread_sub'),
                    style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
              ),
              if (items.isEmpty)
                IosCard(
                  child: Text(t('sms_unread_empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                )
              else
                IosGroup(rows: [
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text('${items[i]['s'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                        color: p.text)),
                              ),
                              Text(_when(items[i]['t'], a.tr.lang),
                                  style: TextStyle(fontSize: Fs.small, color: p.mut)),
                            ],
                          ),
                          const SizedBox(height: Sp.x10),
                          Row(
                            children: [
                              PressScale(
                                onTap: () {
                                  SmsUnread.drop(n, d, i);
                                  toast(context, t('sms_unread_done'));
                                },
                                child: _pill(t('sms_unread_ignore'), p),
                              ),
                              const SizedBox(width: Sp.x8),
                              PressScale(
                                onTap: () => openAddScreen(context, focusAmount: true),
                                child: _pill(t('sms_unread_add'), p),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String label, Pal p) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x6),
        decoration: BoxDecoration(
          color: p.inp,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: Fs.small, fontWeight: FontWeight.w600, color: p.text)),
      );

  String _when(Object? v, String lang) {
    final ms = v is int ? v : int.tryParse('$v');
    if (ms == null) return '';
    final x = DateTime.fromMillisecondsSinceEpoch(ms);
    final hh = x.hour.toString().padLeft(2, '0');
    final mm = x.minute.toString().padLeft(2, '0');
    // (311) P3-06: نفس شكل التاريخ الطويل المستخدم في السجل
    return '${longDateIn(x, lang)} · $hh:$mm';
  }
}
