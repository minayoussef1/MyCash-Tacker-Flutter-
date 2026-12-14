import 'package:flutter_riverpod/flutter_riverpod.dart';

/// (335) طلب فلتر جاي للسجل من شاشة التقارير: البند اللي اتضغط عليه والفترة
/// اللي التقرير كان واقف عليها. التقارير بتحطه، والسجل بيسمعه ويطبقه، والشل
/// بيودّي على تبويب السجل.
///
/// الفترة بتتخزن كأيام ISO (`yyyy-mm-dd`) بنفس صيغة `Tx.date`، وحد فاضي =
/// من غير حد. `label` هو اسم الفترة اللي بيتعرض في شيب السجل.
class LogFocus {
  final String cat;
  final String from;
  final String to;
  final String label;

  const LogFocus({
    required this.cat,
    required this.from,
    required this.to,
    required this.label,
  });
}

/// نسخة جديدة كل مرة، فحتى نفس البند بنفس الفترة بيتطبق تاني.
final logFocusProvider = StateProvider<LogFocus?>((ref) => null);
