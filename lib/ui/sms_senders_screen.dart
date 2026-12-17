import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'field_dec.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

/// المصادر اللي التطبيق بيقرا منها. المستخدم هو اللي بيحددها.
class SmsSendersScreen extends ConsumerWidget {
  const SmsSendersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final srcs = SmsInbox.sources(d);
    final n = ref.read(appProvider.notifier);
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('sms_src_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            IosCard(
              child: Text(t('sms_src_hint'),
                  style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
            ),
            if (srcs.isEmpty)
              IosCard(
                child: Text(t('sms_src_empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.sub, color: p.mut)),
              )
            else
              IosGroup(rows: [
                for (final s in srcs)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600, color: p.text)),
                            ),
                            // (373) زر الأيقونة بيتقرا بفعله وباسم اللي بيمسحه.
                            Semantics(
                              button: true,
                              label: '${t('delete')} ${s.name}',
                              child: PressScale(
                              onTap: () => n.delSmsSource(s.name),
                              child: Padding(
                                // (311) P3-07: مساحة تمنع الأيقونة إنها تلزق في الطرف
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Sp.x10, vertical: Sp.x6),
                                child: Icon(CupertinoIcons.trash, size: 18, color: p.mut),
                              ),
                            ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Sp.x8),
                        // (311) P3-07: كلمة تقول إن الشرائح دي نوع المصدر
                        Text(t('sms_type_label'),
                            style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                        const SizedBox(height: Sp.x4),
                        Seg<String>(
                          value: s.type,
                          onChanged: (v) => n.setSmsSourceType(s.name, v),
                          items: [
                            ('bank', t('sms_type_bank')),
                            ('wallet', t('sms_type_wallet')),
                            ('bills', t('sms_type_bills')),
                          ],
                        ),
                      ],
                    ),
                  ),
              ]),
            GestureDetector(
              onTap: () => addSmsSourceSheet(context, ref),
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.inp,
                  borderRadius: BorderRadius.circular(Rd.xl),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.add, size: 17, color: p.text),
                    const SizedBox(width: 6),
                    Text(t('sms_src_add'),
                        style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void addSmsSourceSheet(BuildContext context, WidgetRef ref) {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final p = a.pal;
  final ctl = TextEditingController();
  var type = 'bank';
  showAppSheet(
    context,
    StatefulBuilder(builder: (ctx, setSt) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('sms_src_add'),
                style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
          ),
          const SizedBox(height: 12),
          IosField(
            controller: ctl,
            style: TextStyle(color: p.text),
            decoration: fieldDec(a, t('sms_src_name')),
          ),
          const SizedBox(height: 12),
          Text(t('sms_src_type'),
              style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          Seg<String>(
            value: type,
            onChanged: (v) => setSt(() => type = v),
            items: [
              ('bank', t('sms_type_bank')),
              ('wallet', t('sms_type_wallet')),
              ('bills', t('sms_type_bills')),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              final name = ctl.text.trim();
              if (name.isEmpty) return;
              ref.read(appProvider.notifier).addSmsSource(SmsSource(name, type));
              Navigator.pop(ctx);
            },
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accentFill(a.acc[0]),
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('save'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: Fs.bodyL, color: Colors.white)),
            ),
          ),
        ],
      );
    }),
  );
}
