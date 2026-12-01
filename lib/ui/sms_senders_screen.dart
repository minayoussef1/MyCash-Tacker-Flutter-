import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'widgets.dart';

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
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              IosSubHeader(title: t('sms_src_title')),
              IosCard(
                child: Text(t('sms_src_hint'),
                    style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
              ),
              if (srcs.isEmpty)
                IosCard(
                  child: Text(t('sms_src_empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: p.mut)),
                )
              else
                IosGroup(rows: [
                  for (final s in srcs)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                              PressScale(
                                onTap: () => n.delSmsSource(s.name),
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Icon(CupertinoIcons.trash, size: 18, color: p.mut),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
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
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Text('➕ ${t('sms_src_add')}',
                      style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                ),
              ),
            ],
          ),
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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctl,
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              labelText: t('sms_src_name'),
              labelStyle: TextStyle(color: p.mut),
              filled: true,
              fillColor: p.inp,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.line),
              ),
            ),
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
                gradient: LinearGradient(colors: a.acc),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(t('save'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15.5, color: Colors.white)),
            ),
          ),
        ],
      );
    }),
  );
}
