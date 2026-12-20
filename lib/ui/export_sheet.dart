import 'package:flutter/cupertino.dart';
import '../core/export/report_docx.dart';
import '../core/export/report_pdf.dart';
import '../core/i18n/strings.dart';
import '../core/logic/report_logic.dart';
import '../core/models/models.dart';
import '../core/storage/backup.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/fonts.dart';
import '../core/util/format.dart';
import 'ios_feedback.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';
/// اختيار صيغة التصدير: Word أو PDF أو Excel — وتلاتتهم بس.
/// [off] عدد الشهور للخلف (٠ = الشهر الحالي)، بيستخدمه تقرير آخر الشهر.
/// [from] مستطيل زرار «تصدير» — كارت الملف بيطلع منه وينزل في الصيغة المختارة (٢٥٨).
Future<void> openExportSheet(BuildContext c,
    {required AppData d, required Tr tr, int off = 0, Rect? from, ReportRange? range}) async {
  final a = AppScope.of(c);
  final t = a.tr.t;
  final day = isoDay(DateTime.now());
  final data = range == null ? d : d.copyWith(tx: inRange(d.tx, range));
  Future<void> run(String kind) async {
    if (kind == 'word') {
      await showShareSheet(c,
          name: 'mycash-report-$day.docx',
          kind: t('share_docx_kind'),
          build: () async => ReportDocx.month(data, tr, off: off, period: range));
    } else if (kind == 'excel') {
      await showShareSheet(c,
          name: 'mycash-$day.xlsx',
          kind: t('share_xls_kind'),
          build: () async => Backup.exportXlsx(data, tr));
    } else {
      await showShareSheet(c,
          name: 'mycash-report-$day.pdf',
          build: () =>
              ReportPdf.month(data, tr,
                  font: resolvePdfFont(d.rest['font']), off: off, period: range));
    }
  }
  await showAppSheet(
    c,
    _ExportSheet(from: from, run: run),
    compact: true,
  );
}
class _ExportSheet extends StatefulWidget {
  final Rect? from;
  final Future<void> Function(String kind) run;
  const _ExportSheet({required this.from, required this.run});
  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}
class _ExportSheetState extends State<_ExportSheet> {
  String? _chosen;
  // (490) كارت الورقة الطاير اتشال بالكامل: الشيت بيطلع من تحت بسلاسة
  // (showAppSheet زي ما هو)، والاختيار بيعلّم الصف ويقفل، وبعدها شير شيت.
  void _pick(String kind) {
    if (_chosen != null) return;
    setState(() => _chosen = kind);
    Navigator.pop(context);
    widget.run(kind);
  }
  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    Widget opt(String label, String note, IconData icon, String kind) {
      final on = _chosen == kind;
      return Padding(
        padding: const EdgeInsets.only(bottom: Sp.x8),
        child: GestureDetector(
          onTap: _chosen == null ? () => _pick(kind) : null,
          child: AnimatedContainer(
            duration: Duration(milliseconds: noAnim ? 0 : 180),
            padding: const EdgeInsets.symmetric(vertical: Sp.x12, horizontal: Sp.x14),
            decoration: BoxDecoration(
              color: on ? a.acc[0].withValues(alpha: .10) : p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
              border: Border.all(
                  color: on ? a.acc[0] : p.line, width: on ? 1.4 : 1),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: a.acc[0]),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: TextStyle(
                              fontWeight: FontWeight.w700, color: p.text)),
                      Text(note,
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ],
                  ),
                ),
                if (on)
                  Icon(CupertinoIcons.checkmark, size: 20, color: a.acc[0]),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('export_title'),
              style: TextStyle(
                  fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        opt(t('fmt_word'), t('fmt_word_note'), CupertinoIcons.doc_text, 'word'),
        opt(t('fmt_pdf'), t('fmt_pdf_note'), CupertinoIcons.doc_richtext, 'pdf'),
        opt(t('fmt_excel'), t('fmt_excel_note'), CupertinoIcons.rectangle_grid_3x2, 'excel'),
      ],
    );
  }
}
