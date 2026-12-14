import 'dart:typed_data';

import '../i18n/strings.dart';
import '../logic/report_logic.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../storage/docx.dart';
import '../util/format.dart';

/// تقرير الشهر كملف Word — نفس محتوى تقرير PDF (ملخص، بنود، أهم الحركات)
class ReportDocx {
  static Uint8List month(AppData d, Tr tr, {int off = 0, ReportRange? period}) {
    final t = tr.t;
    final now = DateTime.now();
    final range = period ?? reportRange('m', off, d.settings.startDay, now, tr.lang);
    final list = inRange(d.tx, range);
    final cur = d.settings.cur;

    num inc = 0, exp = 0;
    for (final x in list) {
      if (x.type == 'income') inc += x.amt;
      if (x.type == 'expense') exp += x.amt;
    }

    final doc = Docx(t('pdf_report_title'));
    doc.heading(t('pdf_report_title'));
    // التاريخ بين علامتي LRE/PDF عشان الأرقام ماتتقلبش في سياق عربي (Word)
    doc.para('${range.label}  ·  \u202A${isoDay(now)}\u202C', size: 20, color: '6B7280');

    if (list.isEmpty) {
      doc.para(t('pdf_empty'));
      return doc.bytes();
    }

    doc.gap();
    doc.para(t('pdf_summary'), bold: true, size: 26);
    doc.table([
      [t('type_income'), '${fmtNum(inc)} $cur'],
      [t('type_expense'), '${fmtNum(exp)} $cur'],
      [t('net'), '${fmtNum(inc - exp)} $cur'],
    ], widths: [3600, 2400]);

    final cats = expenseByCat(list);
    if (cats.isNotEmpty) {
      doc.gap();
      doc.para(t('pdf_by_cat'), bold: true, size: 26);
      doc.table([
        [t('xl_cat'), t('xl_amount')],
        for (final e in cats) [catLabel(e.key), '${fmtNum(e.value)} $cur'],
      ], widths: [3600, 2400]);
    }

    final tops = topItems(list);
    if (tops.isNotEmpty) {
      doc.gap();
      doc.para(t('pdf_top'), bold: true, size: 26);
      doc.table([
        [t('xl_note'), t('xl_amount')],
        for (final i in tops) [i.name, '${fmtNum(i.v)} $cur'],
      ], widths: [3600, 2400]);
    }

    return doc.bytes();
  }
}
