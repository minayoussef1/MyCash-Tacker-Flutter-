import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/storage/profiles.dart';
import '../core/storage/store.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'kit.dart';
import 'widgets.dart';

void openProfiles(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const ProfilesScreen()));

/// الحسابات والعائلة: كل حساب ببياناته المنفصلة + تقرير العائلة للشهر الحالي
class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  Future<String?> _ask(BuildContext context, String title, String initial) async {
    final a = AppScope.of(context);
    final c = TextEditingController(text: initial);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: a.pal.panel,
        title: Text(title, style: TextStyle(color: a.pal.text, fontSize: 17)),
        content: TextField(
          controller: c,
          autofocus: true,
          style: TextStyle(color: a.pal.text),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(a.tr.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(a.tr.t('save'))),
        ],
      ),
    );
    c.dispose();
    final v = r?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  Future<List<(String, num, num, String)>> _family(WidgetRef ref, ProfileState ps, String fallback) async {
    final out = <(String, num, num, String)>[];
    final now = DateTime.now();
    for (final p in ps.list) {
      final data = p.id == ps.active ? ref.read(appProvider) : await Store.readProfile(p.id);
      if (data == null) continue;
      final per = periodOf(data.settings.startDay, now);
      final sm = sumsOf([
        for (final x in data.tx)
          if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
      ]);
      out.add((p.name.isEmpty ? fallback : p.name, sm.income, sm.expense, data.settings.cur));
    }
    return out;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final ps = ref.watch(profilesProvider);
    ref.watch(appProvider); // لتحديث التقرير مع تغيّر البيانات
    final n = ref.read(profilesProvider.notifier);
    final me = t('prof_me');
    String nameOf(ProfileMeta m) => m.name.isEmpty ? (m.id == 'p0' ? me : t('friend')) : m.name;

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
                        child: Text(t('set_family'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(t('prof_hint'), style: TextStyle(fontSize: 13.5, color: p.mut, height: 1.7)),
              ),
              GlassCard(
                radius: 25,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < ps.list.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: p.line),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          if (ps.list[i].id == ps.active) return;
                          final sm = ScaffoldMessenger.of(context);
                          await n.switchTo(ps.list[i].id);
                          sm.showSnackBar(SnackBar(content: Text(t('prof_switched'))));
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: a.acc[0].withValues(alpha: ps.list[i].id == ps.active ? .22 : .10),
                                ),
                                child: Text(
                                  nameOf(ps.list[i]).substring(0, 1),
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: a.acc[0]),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(nameOf(ps.list[i]),
                                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text)),
                                    if (ps.list[i].id == ps.active)
                                      Text(t('prof_current'), style: TextStyle(fontSize: 12, color: a.acc[0])),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.edit_rounded, size: 20, color: p.mut),
                                onPressed: () async {
                                  final nn = await _ask(context, t('prof_rename'), ps.list[i].name);
                                  if (nn != null) await n.rename(ps.list[i].id, nn);
                                },
                              ),
                              if (ps.list[i].id != ps.active)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Sem.exp),
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        backgroundColor: p.panel,
                                        content: Text(t('prof_del_q'), style: TextStyle(color: p.text)),
                                        actions: [
                                          TextButton(
                                              onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
                                          TextButton(
                                              onPressed: () => Navigator.pop(ctx, true),
                                              child: Text(t('delete'), style: const TextStyle(color: Sem.exp))),
                                        ],
                                      ),
                                    );
                                    if (ok == true) await n.remove(ps.list[i].id);
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final nn = await _ask(context, t('prof_new'), '');
                  if (nn != null) await n.add(nn);
                },
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: a.acc),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text('➕ ${t('prof_add')}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15.5)),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(t('prof_report'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              ),
              FutureBuilder<List<(String, num, num, String)>>(
                future: _family(ref, ps, me),
                builder: (ctx, snap) {
                  final rows = snap.data ?? const <(String, num, num, String)>[];
                  num ti = 0, te = 0;
                  for (final r in rows) {
                    ti += r.$2;
                    te += r.$3;
                  }
                  return GlassCard(
                    radius: 25,
                    child: Column(
                      children: [
                        for (final r in rows)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(r.$1,
                                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                                ),
                                Text('+${fmtNum(r.$2.round())}',
                                    style: const TextStyle(color: Sem.inc, fontWeight: FontWeight.w700)),
                                const SizedBox(width: 12),
                                Text('-${fmtNum(r.$3.round())}',
                                    style: const TextStyle(color: Sem.exp, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        if (rows.length > 1) ...[
                          Divider(color: p.line),
                          Row(
                            children: [
                              Expanded(
                                child: Text(t('prof_total'),
                                    style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                              ),
                              Text('+${fmtNum(ti.round())}',
                                  style: const TextStyle(color: Sem.inc, fontWeight: FontWeight.w800)),
                              const SizedBox(width: 12),
                              Text('-${fmtNum(te.round())}',
                                  style: const TextStyle(color: Sem.exp, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
