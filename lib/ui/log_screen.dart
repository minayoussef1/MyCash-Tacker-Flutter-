import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'stack_group.dart';
import 'plan_screen.dart';

/// سجل المعاملات على طريقة iOS: عنوان كبير، بحث، فلتر، ومجموعات باليوم. الضغط المطوّل = حذف.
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

    // تجميع باليوم: كل يوم وصافيه ومعاملاته
    final days = <String, List<Tx>>{};
    final net = <String, num>{};
    for (final x in list) {
      (days[x.date] ??= []).add(x);
      net[x.date] = (net[x.date] ?? 0) + signOf(x.type) * x.amt;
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(t('nav_log'),
                        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                  GestureDetector(
                    onTap: () => openPlan(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Row(
                        children: [
                          Text('🧾', style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 4),
                          Text(t('log_plan'),
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w600, color: a.acc[0])),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // شريط بحث iOS: رمادي مستدير بدون حدود
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: p.text.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v.trim()),
                  style: TextStyle(color: p.text, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: t('search'),
                    hintStyle: TextStyle(color: p.mut, fontSize: 16),
                    prefixIcon: Icon(CupertinoIcons.search, color: p.mut, size: 18),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Seg2<String>(
                value: _f,
                onChanged: (v) => setState(() => _f = v),
                items: [
                  ('all', t('all')),
                  ('expense', t('type_expense')),
                  ('income', t('type_income')),
                  ('other', t('others')),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${list.length} ${t('nav_log')}',
                      style: TextStyle(fontSize: 13, color: p.mut)),
                  Text('${t('net')}: ${fmtNum(total)} $cur',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: total >= 0 ? Sem.inc : Sem.exp)),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // نفس شكل الشاشة الفاضية في الرئيسية
                        Container(
                          width: 84,
                          height: 84,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                                colors: a.acc, begin: Alignment.topLeft, end: Alignment.bottomRight),
                          ),
                          child: Icon(
                              d.tx.isEmpty ? CupertinoIcons.sparkles : CupertinoIcons.search,
                              size: 40,
                              color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          d.tx.isEmpty ? t('empty_log') : t('no_match'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.mut, fontSize: 16, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 130),
                  children: [
                    for (final e in days.entries) ...[
                      _dayHeader(a, dayLabel(e.key), net[e.key] ?? 0, cur),
                      if (e.value.length < 2)
                        IosGroup(rows: [_row(a, e.value.first, cur)])
                      else
                        StackGroup(
                          rows: [for (final x in e.value) _row(a, x, cur)],
                          moreLabel: t('n_more').replaceFirst('{n}', '${e.value.length - 1}'),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  /// عنوان اليوم على طريقة iOS: اسم اليوم على الشمال، وصافيه على اليمين
  Widget _dayHeader(AppScope a, String label, num n, String cur) {
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.mut)),
          ),
          Text(fmtNum(n),
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: n >= 0 ? Sem.inc : Sem.exp)),
        ],
      ),
    );
  }

  /// صف معاملة: أيقونة مربعة ملونة + اسم + ملاحظة + مبلغ. الضغط المطوّل = حذف.
  Widget _row(AppScope a, Tx x, String cur) {
    final p = a.pal;
    final sign = signOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? catLabel(x.cat) : a.tr.t('type_${x.type}');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => _confirmDelete(x),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(catIcon(x.cat), style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
                  Text(x.note.isNotEmpty ? x.note : a.tr.t('type_${x.type}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.mut)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${sign > 0 ? '+' : '-'}${fmtNum(x.amt)} $cur',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: sign > 0 ? Sem.inc : Sem.exp),
            ),
          ],
        ),
      ),
    );
  }
}
