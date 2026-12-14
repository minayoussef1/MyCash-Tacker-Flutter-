import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'kit.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'widgets.dart';
import 'stack_menu.dart';

void openVoiceMemory(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const VoiceMemoryScreen()));

Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// ذاكرة الصوت: الكلمات اللي اتعلّمها من تعديلاتك + الحفظ التلقائي
class VoiceMemoryScreen extends ConsumerWidget {
  const VoiceMemoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final vl = _map(d.rest['vlearn']);
    final vw = _map(d.rest['vlearnW']);
    final auto = d.rest['voiceAuto'] == true;

    String walletName(dynamic id) {
      for (final w in d.wallets) {
        if (w.id == id) return '${w.ico} ${walletLabel(w.name)}';
      }
      return t('wallet_gone');
    }

    Widget wordRow(String word, String sub, VoidCallback onDel) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.x8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word, style: TextStyle(fontWeight: FontWeight.w700, fontSize: Fs.bodyL, color: p.text)),
                    Text(sub, style: TextStyle(fontSize: 12.5, color: p.mut)),
                  ],
                ),
              ),
              // (322) CupertinoButton بدل IconButton
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                onPressed: onDel,
                child: Icon(CupertinoIcons.xmark, size: 20, color: p.mut),
              ),
            ],
          ),
        );

    final empty = vl.isEmpty && vw.isEmpty;

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
            children: [
              IosSubHeader(title: t('set_voice')),
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x12),
                child: Text(t('vm_hint'), style: TextStyle(fontSize: 13.5, color: p.mut, height: 1.7)),
              ),
              IosCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('vm_auto'), style: TextStyle(fontWeight: FontWeight.w700, fontSize: Fs.bodyL, color: p.text)),
                          Text(t('vm_auto_sub'), style: TextStyle(fontSize: 12.5, color: p.mut)),
                        ],
                      ),
                    ),
                    IosSwitch(value: auto, onChanged: (v) => n.setRest('voiceAuto', v)),
                  ],
                ),
              ),
              const SizedBox(height: Sp.x14),
              if (empty)
                // (276) الحالة الفاضية الموحّدة (المكوّن موجود ومستعمل في ٥ شاشات)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.x24),
                  child: EmptyState(
                    a: a,
                    icon: CupertinoIcons.wand_stars,
                    title: t('vm_empty'),
                  ),
                ),
              if (vl.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
                  child: Text(t('vm_cats'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
                ),
                IosCard(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x4),
                  child: Column(
                    children: [
                      for (final e in vl.entries)
                        wordRow(
                          e.key,
                          '${catIcon('${_map(e.value)['cat']}')} ${catLabel('${_map(e.value)['cat']}')} · ${t('type_${_map(e.value)['type'] ?? 'expense'}')}',
                          () {
                            final m = {...vl}..remove(e.key);
                            n.setRest('vlearn', m);
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.x14),
              ],
              if (vw.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
                  child: Text(t('vm_wallets'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
                ),
                IosCard(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x4),
                  child: Column(
                    children: [
                      for (final e in vw.entries)
                        wordRow(e.key, walletName(e.value), () {
                          final m = {...vw}..remove(e.key);
                          n.setRest('vlearnW', m);
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.x14),
              ],
              // (310) P2-10: نفس شكل «امسح كل البيانات» في الضبط: صف أحمر
              if (!empty)
                IosGroup(rows: [
                  IosRow(
                    icon: CupertinoIcons.delete_left_fill,
                    color: Sem.exp,
                    label: t('vm_clear'),
                    onTap: () async {
                    final ok = await showIosAlert<bool>(
                      context,
                      content: Text(t('vm_clear_q'), style: TextStyle(color: p.text)),
                      actions: [
                        IosAlertAction(t('cancel'), null),
                        IosAlertAction(t('delete'), true, destructive: true),
                      ],
                    );
                    if (ok == true) {
                      n.setRest('vlearn', <String, dynamic>{});
                      n.setRest('vlearnW', <String, dynamic>{});
                    }
                  },
                  ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}
