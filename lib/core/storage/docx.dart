import 'dart:convert';
import 'dart:typed_data';

import 'zip_writer.dart';

/// كاتب Word (.docx) بسيط من غير أي مكتبة خارجية.
/// عنوان + فقرات + جداول، وكله من اليمين للشمال عشان العربي يطلع مظبوط.
class Docx {
  final String title;
  final List<String> _body = [];

  Docx(this.title);

  /// عنوان كبير
  void heading(String s, {int size = 36}) {
    _body.add(_p(_run(s, bold: true, size: size)));
  }

  /// فقرة عادية ([color] بصيغة hex زي 6B7280)
  void para(String s, {int size = 22, bool bold = false, String? color}) {
    _body.add(_p(_run(s, bold: bold, size: size, color: color)));
  }

  /// مسافة فاضية بين الأقسام
  void gap({int h = 10}) {
    _body.add('<w:p><w:pPr><w:bidi/><w:spacing w:after="$h"/></w:pPr></w:p>');
  }

  /// جدول: أول سطر هو الرأس (بيتكتب عريض)
  void table(List<List<String>> rows, {List<int>? widths, int size = 20}) {
    if (rows.isEmpty) return;
    final cols = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    final w = widths ?? List<int>.filled(cols, (9600 / cols).round());
    final b = StringBuffer('<w:tbl><w:tblPr><w:bidiVisual/>'
        '<w:tblW w:w="0" w:type="auto"/><w:tblBorders>'
        '${['top', 'left', 'bottom', 'right', 'insideH', 'insideV'].map((s) => '<w:$s w:val="single" w:sz="4" w:space="0" w:color="E5E7EB"/>').join()}'
        '</w:tblBorders></w:tblPr>');
    for (var r = 0; r < rows.length; r++) {
      b.write('<w:tr>');
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        final cw = c < w.length ? w[c] : w.last;
        b.write('<w:tc><w:tcPr><w:tcW w:w="$cw" w:type="dxa"/></w:tcPr>'
            '${_p(_run(row[c], bold: r == 0, size: size))}</w:tc>');
      }
      b.write('</w:tr>');
    }
    b.write('</w:tbl>');
    // Word لازم فقرة بعد الجدول
    _body.add(b.toString());
    _body.add('<w:p><w:pPr><w:bidi/></w:pPr></w:p>');
  }

  Uint8List bytes() {
    final parts = <(String, List<int>)>[
      ('[Content_Types].xml', utf8.encode(_contentTypes)),
      ('_rels/.rels', utf8.encode(_rootRels)),
      ('word/document.xml', utf8.encode(_document)),
      ('word/_rels/document.xml.rels', utf8.encode(_docRels)),
    ];
    return ZipWriter.build(parts);
  }

  String get _document {
    final b = StringBuffer()
      ..write(_head)
      ..write('<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">')
      ..write('<w:body>');
    for (final p in _body) {
      b.write(p);
    }
    b.write('<w:p><w:pPr><w:bidi/></w:pPr></w:p>');
    b.write('<w:sectPr><w:bidi/>'
        '<w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" '
        'w:header="709" w:footer="709" w:gutter="0"/>'
        '</w:sectPr>');
    b.write('</w:body></w:document>');
    return b.toString();
  }

  static const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';

  static const _contentTypes = '$_head'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '</Types>';

  static const _rootRels = '$_head'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '</Relationships>';

  static const _docRels = '$_head'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>';

  static String _p(String inner) =>
      '<w:p><w:pPr><w:bidi/><w:jc w:val="right"/></w:pPr>$inner</w:p>';

  static String _run(String s, {bool bold = false, int size = 22, String? color}) =>
      '<w:r><w:rPr><w:rtl/>'
      '${bold ? '<w:b/><w:bCs/>' : ''}'
      '<w:sz w:val="$size"/><w:szCs w:val="$size"/>'
      '${color == null ? '' : '<w:color w:val="$color"/>'}'
      '</w:rPr><w:t xml:space="preserve">${_esc(s)}</w:t></w:r>';

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
