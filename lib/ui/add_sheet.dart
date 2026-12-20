import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'field_dec.dart';
import 'widgets.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart';

Future<void> showAddSheet(BuildContext context) =>
    // (322) راوت التطبيق (bare): نفس الشيت اللي المستخدم عارفه — نفس الكونتينر
    // والحواف والارتفاع اللي بيسيّبه المحتوى — بس من غير حاجز المادة ولا
    // منحنى showModalBottomSheet.
    showAppSheet<void>(context, const AddSheet(), bare: true);

/// نسخة أولية بسيطة (مصروف/دخل). الإدخال الكامل وشريط الأيام والصوت في مراحل لاحقة.
class AddSheet extends ConsumerStatefulWidget {
  const AddSheet({super.key});

  @override
  ConsumerState<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<AddSheet> {
  String _type = 'expense';
  String _cat = kExpenseCats.first.$2;
  final _amt = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _amt.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final v = parseAmount(_amt.text);
    if (v == null || v <= 0) return;
    final now = DateTime.now();
    ref.read(appProvider.notifier).addTx(Tx(
          id: '${now.millisecondsSinceEpoch}',
          type: _type,
          cat: _cat,
          amt: v,
          note: _note.text.trim(),
          date: isoDay(now),
          t: now.millisecondsSinceEpoch,
        ));
    Navigator.of(context).pop();
  }

  InputDecoration _dec(AppScope a, String label) => fieldDec(a, label);

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cats = _type == 'income' ? kIncomeCats : kExpenseCats;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x16, Sp.x18, Sp.x20),
        decoration: BoxDecoration(
          color: p.panel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: Sp.x12),
                  decoration: BoxDecoration(
                    color: p.mut.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Center(
                child: Text(t('add_tx'),
                    style: TextStyle(
                        fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
              ),
              const SizedBox(height: 14),
              Seg<String>(
                value: _type,
                onChanged: (v) => setState(() {
                  _type = v;
                  _cat = (v == 'income' ? kIncomeCats : kExpenseCats).first.$2;
                }),
                items: [('expense', t('type_expense')), ('income', t('type_income'))],
              ),
              const SizedBox(height: 14),
              IosField(
                controller: _amt,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                    fontSize: Fs.p22, fontWeight: FontWeight.w800, color: p.text),
                decoration: _dec(a, t('amount')),
              ),
              const SizedBox(height: 14),
              Text(t('category'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              const SizedBox(height: 8),
              Seg<String>(
                value: _cat,
                onChanged: (v) => setState(() => _cat = v),
                items: [for (final c in cats) (c.$2, catLabel(c.$2))],
              ),
              const SizedBox(height: 14),
              IosField(
                controller: _note,
                style: TextStyle(color: p.text),
                decoration: _dec(a, t('note')),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              PressDim(
                onTap: _save,
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accentFill(a.acc[0]),
                    borderRadius: BorderRadius.circular(Rd.l),
                  ),
                  child: Text(t('save'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: Fs.bodyL)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
