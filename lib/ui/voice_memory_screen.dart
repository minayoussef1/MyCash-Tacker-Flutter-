import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'kit.dart';
import 'widgets.dart';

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
        if (w.id == id) return '${w.ico} ${w.name}';
      }
      return '?';
    }

    Widget wordRow(String word, String sub, VoidCallback onDel) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: p.text)),
                    Text(sub, style: TextStyle(fontSize: 12.5, color: p.mut)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, size: 20, color: p.mut),
                onPressed: onDel,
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
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: p.text)),
                    Expanded(
                      child: Center(
                        child: Text(t('set_voice'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(t('vm_hint'), style: TextStyle(fontSize: 13.5, color: p.mut, height: 1.7)),
              ),
              GlassCard(
                radius: 25,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('vm_auto'), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: p.text)),
                          Text(t('vm_auto_sub'), style: TextStyle(fontSize: 12.5, color: p.mut)),
                        ],
                      ),
                    ),
                    Sw2(value: auto, onChanged: (v) => n.setRest('voiceAuto', v)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (empty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(t('vm_empty'),
                      textAlign: TextAlign.center, style: TextStyle(color: p.mut, height: 1.7)),
                ),
              if (vl.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(t('vm_cats'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
                ),
                GlassCard(
                  radius: 25,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [
                      for (final e in vl.entries)
                        wordRow(
                          e.key,
                          '${catIcon('${_map(e.value)['cat']}')} ${_map(e.value)['cat']} · ${t('type_${_map(e.value)['type'] ?? 'expense'}')}',
                          () {
                            final m = {...vl}..remove(e.key);
                            n.setRest('vlearn', m);
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (vw.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(t('vm_wallets'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
                ),
                GlassCard(
                  radius: 25,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                const SizedBox(height: 14),
              ],
              if (!empty)
                GestureDetector(
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: p.panel,
                        content: Text(t('vm_clear_q'), style: TextStyle(color: p.text)),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(t('delete'), style: const TextStyle(color: Sem.exp))),
                        ],
                      ),
                    );
                    if (ok == true) {
                      n.setRest('vlearn', <String, dynamic>{});
                      n.setRest('vlearnW', <String, dynamic>{});
                    }
                  },
                  child: Container(
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Sem.exp),
                    ),
                    child: Text('🗑 ${t('vm_clear')}',
                        style: const TextStyle(color: Sem.exp, fontWeight: FontWeight.w800)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
