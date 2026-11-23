import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'plan_screen.dart';
import 'widgets.dart';

/// سجل المعاملات: بحث + فلتر + تجميع باليوم. الضغط المطوّل = حذف.
class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  String _q = '';
  String _f = 'all';

  bool _match(Tx x) {
    if (_f == 'expense' && x.type != 'expense') return false;
    if (_f == 'income' && x.type != 'income') return false;
    if (_f == 'other' && (x.type == 'expense' || x.type == 'income')) return false;
    if (_q.isEmpty) return true;
    final q = _q.toLowerCase();
    return x.cat.toLowerCase().contains(q) ||
        x.note.toLowerCase().contains(q) ||
        '${x.amt}'.contains(q);
  }

  Future<void> _confirmDelete(Tx x) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: a.pal.panel,
        content: Text(t('delete_q'), style: TextStyle(color: a.pal.text)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('delete'), style: const TextStyle(color: Sem.exp))),
        ],
      ),
    );
    if (ok == true) ref.read(appProvider.notifier).deleteTx(x.id);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;

    final list = d.tx.where(_match).toList()
      ..sort((x, y) {
        final c = y.date.compareTo(x.date);
        return c != 0 ? c : y.t.compareTo(x.t);
      });

    // تسطيح: عنوان يوم (String) ثم معاملاته (Tx)
    final items = <Object>[];
    final net = <String, num>{};
    for (final x in list) {
      net[x.date] = (net[x.date] ?? 0) + signOf(x.type) * x.amt;
    }
    String? last;
    for (final x in list) {
      if (x.date != last) {
        items.add(x.date);
        last = x.date;
      }
      items.add(x);
    }

    final now = DateTime.now();
    final today = isoDay(now);
    final yest = isoDay(now.subtract(const Duration(days: 1)));
    String dayLabel(String iso) =>
        iso == today ? t('today') : (iso == yest ? t('yesterday') : iso);

    final total = list.fold<num>(0, (s, x) => s + signOf(x.type) * x.amt);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(t('nav_log'),
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                  GestureDetector(
                    onTap: () => openPlan(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.glass,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.line),
                      ),
                      child: Text('🧾 ${t('log_plan')}',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.text)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                style: TextStyle(color: p.text),
                decoration: InputDecoration(
                  hintText: t('search'),
                  hintStyle: TextStyle(color: p.mut),
                  prefixIcon: Icon(Icons.search_rounded, color: p.mut),
                  filled: true,
                  fillColor: p.inp,
                  isDense: true,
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
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Seg<String>(
                  value: _f,
                  onChanged: (v) => setState(() => _f = v),
                  items: [
                    ('all', t('all')),
                    ('expense', t('type_expense')),
                    ('income', t('type_income')),
                    ('other', t('others')),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${list.length}', style: TextStyle(color: p.mut)),
                  Text('${t('net')}: ${fmtNum(total)} $cur',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: total >= 0 ? Sem.inc : Sem.exp)),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      d.tx.isEmpty ? t('empty_log') : t('no_match'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.mut, fontSize: 15),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 130),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final it = items[i];
                    if (it is String) {
                      final n = net[it] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(dayLabel(it),
                                style: TextStyle(
                                    fontWeight: FontWeight.w700, color: p.mut)),
                            Text(fmtNum(n),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: n >= 0 ? Sem.inc : Sem.exp)),
                          ],
                        ),
                      );
                    }
                    return _row(a, it as Tx, cur);
                  },
                ),
        ),
      ],
    );
  }

  /// صف بدون blur (عشان القوايم الطويلة تفضل خفيفة)
  Widget _row(AppScope a, Tx x, String cur) {
    final p = a.pal;
    final sign = signOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? x.cat : a.tr.t('type_${x.type}');
    return GestureDetector(
      onLongPress: () => _confirmDelete(x),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(catIcon(x.cat), style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: p.text)),
                  if (x.note.isNotEmpty)
                    Text(x.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.mut))
                  else
                    Text(a.tr.t('type_${x.type}'),
                        style: TextStyle(fontSize: 12, color: p.mut)),
                ],
              ),
            ),
            Text(
              '${sign > 0 ? '+' : '-'}${fmtNum(x.amt)} $cur',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sign > 0 ? Sem.inc : Sem.exp),
            ),
          ],
        ),
      ),
    );
  }
}
