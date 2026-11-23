import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'kit.dart';
import 'widgets.dart';

void openSalary(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const SalaryScreen()));

/// المرتب: بيتسجل تلقائيًا كل شهر كدخل متكرر في اليوم اللي تحدده
class SalaryScreen extends ConsumerStatefulWidget {
  const SalaryScreen({super.key});

  @override
  ConsumerState<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends ConsumerState<SalaryScreen> {
  late final TextEditingController _amt;
  late final TextEditingController _day;
  late bool _on;

  RecItem? _existing() {
    for (final r in CommitData.from(ref.read(appProvider).rest).recs) {
      if (r.id == 'salary') return r;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final s = _existing();
    _on = s != null;
    _amt = TextEditingController(
        text: s == null ? '' : '${s.amt == s.amt.truncate() ? s.amt.toInt() : s.amt}');
    _day = TextEditingController(text: s == null ? '' : '${s.day}');
  }

  @override
  void dispose() {
    _amt.dispose();
    _day.dispose();
    super.dispose();
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final n = ref.read(appProvider.notifier);
    final ex = _existing();
    if (!_on) {
      if (ex != null) n.delRec('salary');
      Navigator.of(context).pop();
      return;
    }
    final amt = parseAmount(_amt.text);
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    if (amt == null || amt <= 0 || day < 1 || day > 31) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('fill_all'))));
      return;
    }
    if (ex != null) {
      n.updateRec('salary', amt, day, false);
    } else {
      final now = DateTime.now();
      final nx = day > now.day ? now : DateTime(now.year, now.month + 1, 1);
      n.addRec(RecItem('salary', 'income', 'مرتب', t('salary_name'), amt, day, ymOf(nx)));
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('salary_saved'))));
  }

  InputDecoration _dec(AppScope a, String label) => InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: a.pal.mut),
        filled: true,
        fillColor: a.pal.inp,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: a.pal.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: a.pal.line),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: p.text)),
                    Expanded(
                      child: Center(
                        child: Text(t('salary_title'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              GlassCard(
                radius: 25,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(t('salary_enable'),
                              style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        ),
                        Switch(value: _on, activeColor: a.acc[0], onChanged: (v) => setState(() => _on = v)),
                      ],
                    ),
                    if (_on) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _amt,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 18),
                        decoration: _dec(a, t('salary_amount')),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _day,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 18),
                        decoration: _dec(a, t('salary_day')),
                      ),
                    ],
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: _save,
                      child: Container(
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: a.acc),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(t('save'),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
