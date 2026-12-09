import 'dart:convert';
import 'dart:typed_data';

import 'zip_writer.dart';

/// كاتب ملفات Excel (xlsx) من غير أي مكتبة خارجية.
/// الملف = zip فيه شيت واحد + ستايل بسيط (سطر الرأس عريض).
/// الخلايا النصية inlineStr والأرقام أرقام حقيقية، فإكسل بيفتحه عادي.
class Xlsx {
  /// [rows] أول سطر هو الرأس (بيتكتب عريض). [widths] عرض الأعمدة بالحروف.
  static Uint8List build({
    required String sheet,
    required List<List<Object?>> rows,
    List<double>? widths,
  }) {
    final parts = <(String, List<int>)>[
      ('[Content_Types].xml', utf8.encode(_contentTypes)),
      ('_rels/.rels', utf8.encode(_rootRels)),
      ('xl/workbook.xml', utf8.encode(_workbook(_sheetName(sheet)))),
      ('xl/_rels/workbook.xml.rels', utf8.encode(_workbookRels)),
      ('xl/styles.xml', utf8.encode(_styles)),
      ('xl/worksheets/sheet1.xml', utf8.encode(_sheetXml(rows, widths))),
    ];
    return ZipWriter.build(parts);
  }

  // ---------- أجزاء الملف ----------

  static const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';

  static const _contentTypes = '$_head'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '</Types>';

  static const _rootRels = '$_head'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';

  static const _workbookRels = '$_head'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';

  static const _styles = '$_head'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2">'
      '<font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font>'
      '</fonts>'
      '<fills count="2">'
      '<fill><patternFill patternType="none"/></fill>'
      '<fill><patternFill patternType="gray125"/></fill>'
      '</fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="2">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
      '</cellXfs>'
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
      '</styleSheet>';

  static String _workbook(String sheet) => '$_head'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"'
      ' xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="${_esc(sheet)}" sheetId="1" r:id="rId1"/></sheets>'
      '</workbook>';

  static String _sheetXml(List<List<Object?>> rows, List<double>? widths) {
    final b = StringBuffer()
      ..write(_head)
      ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    if (widths != null && widths.isNotEmpty) {
      b.write('<cols>');
      for (var i = 0; i < widths.length; i++) {
        b.write('<col min="${i + 1}" max="${i + 1}" width="${widths[i]}" customWidth="1"/>');
      }
      b.write('</cols>');
    }
    b.write('<sheetData>');
    for (var r = 0; r < rows.length; r++) {
      b.write('<row r="${r + 1}">');
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        final v = row[c];
        if (v == null) continue;
        final ref = '${_col(c)}${r + 1}';
        if (v is num) {
          b.write('<c r="$ref"><v>$v</v></c>');
        } else {
          final s = '$v';
          if (s.isEmpty) continue;
          final style = r == 0 ? ' s="1"' : '';
          b.write('<c r="$ref"$style t="inlineStr">'
              '<is><t xml:space="preserve">${_esc(s)}</t></is></c>');
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData></worksheet>');
    return b.toString();
  }

  /// اسم الشيت المسموح في إكسل: 31 حرف وأربع علامات ممنوعة
  static String _sheetName(String s) {
    var v = s.replaceAll(RegExp(r'[\[\]\*\?/\\:]'), ' ').trim();
    if (v.isEmpty) v = 'Sheet1';
    return v.length > 31 ? v.substring(0, 31) : v;
  }

  static String _col(int i) {
    var n = i + 1;
    var s = '';
    while (n > 0) {
      final r = (n - 1) % 26;
      s = String.fromCharCode(65 + r) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
