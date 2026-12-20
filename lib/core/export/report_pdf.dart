import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../logic/report_logic.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../util/format.dart';
import 'pdf_doc.dart';
import '../theme/tokens.dart';
import '../../core/theme/sys.dart';

/// الهامش وعرض المحتوى: top-level عشان الكلاسين يشوفوهم
const double _m = 36;
const double _w = PdfDoc.a4w - _m * 2;

const Color _ink = Color(0xFF111111);
const Color _mut = Color(0xFF6B7280);
const Color _line = Color(0xFFE5E7EB);
const Color _acc = Sys.blueDark;
const Color _inc = Sys.incomeLight;
const Color _exp = Sys.expenseLight;

/// تصدير PDF. الصفحة بتترسم بمحرّك فلاتر (عربي مظبوط) وبتتحوّل صورة جوه الـ PDF،
/// فمفيش أي مكتبة pdf ولا مشكلة في وصل الحروف العربي.
class ReportPdf {
  // ---------- تقرير الشهر ----------
  static Future<Uint8List> month(AppData d, Tr tr, {String? font, int off = 0, ReportRange? period}) async {
    final t = tr.t;
    final rtl = tr.isAr;
    final now = DateTime.now();
    final range = period ?? reportRange('m', off, d.settings.startDay, now, tr.lang);
    final list = inRange(d.tx, range);
    final cur = d.settings.cur;

    num inc = 0, exp = 0;
    for (final x in list) {
      if (x.type == 'income') inc += x.amt;
      if (x.type == 'expense') exp += x.amt;
    }

    final s = _Sheet(font, rtl);
    s.head(t('pdf_report_title'), '${range.label}  ·  ${isoDay(now)}');

    if (list.isEmpty) {
      s.note(t('pdf_empty'));
    } else {
      s.blockTitle(t('pdf_summary'));
      s.row(t('type_income'), '${fmtNum(inc)} $cur', color: _inc, bold: true);
      s.row(t('type_expense'), '${fmtNum(exp)} $cur', color: _exp, bold: true);
      s.hr();
      s.row(t('net'), '${fmtNum(inc - exp)} $cur',
          color: inc - exp >= 0 ? _inc : _exp, bold: true, size: 13);

      final cats = expenseByCat(list);
      if (cats.isNotEmpty) {
        s.space(10);
        s.blockTitle(t('pdf_by_cat'));
        final top = cats.first.value;
        for (final e in cats) {
          await s.ensure(34);
          s.barRow(
            catLabel(e.key),
            '${fmtNum(e.value)} $cur',
            top > 0 ? (e.value / top).toDouble() : 0.0,
          );
        }
      }

      final tops = topItems(list);
      if (tops.isNotEmpty) {
        s.space(10);
        s.blockTitle(t('pdf_top'));
        for (final i in tops) {
          await s.ensure(22);
          s.row(i.name, '${fmtNum(i.v)} $cur', sub: '${fmtNum(i.n)} ${t('pdf_times')}');
        }
      }
    }

    s.foot(t('pdf_report_title'));
    await s.finish();
    return PdfDoc.build(s.pages);
  }

  // ---------- تقرير العائلة (240) ----------
  /// كل حساب لوحده، والإجمالي بيتعرض لكل عملة على حدة — مش مجموع مختلط.
  static Future<Uint8List> family(List<(String, AppData)> accounts, Tr tr,
      {String? font, int off = 0}) async {
    final t = tr.t;
    final now = DateTime.now();
    final s = _Sheet(font, tr.isAr);
    final startDay = accounts.isEmpty ? 1 : accounts.first.$2.settings.startDay;
    final range = reportRange('m', off, startDay, now, tr.lang);
    s.head(t('pdf_family_title'), '${range.label}  ·  ${isoDay(now)}');
    if (accounts.isEmpty) {
      s.note(t('pdf_empty'));
      s.foot(t('pdf_family_title'));
      await s.finish();
      return PdfDoc.build(s.pages);
    }
    final byCur = <String, List<num>>{};
    for (final a in accounts) {
      final d = a.$2;
      final cur = d.settings.cur;
      final r = reportRange('m', off, d.settings.startDay, now, tr.lang);
      final list = inRange(d.tx, r);
      num inc = 0, exp = 0;
      for (final x in list) {
        if (x.type == 'income') inc += x.amt;
        if (x.type == 'expense') exp += x.amt;
      }
      final e = byCur.putIfAbsent(cur.trim(), () => <num>[0, 0]);
      e[0] += inc;
      e[1] += exp;
      await s.ensure(84);
      s.blockTitle(a.$1);
      s.row(t('type_income'), '${fmtNum(inc)} $cur'.trim(), color: _inc, bold: true);
      s.row(t('type_expense'), '${fmtNum(exp)} $cur'.trim(), color: _exp, bold: true);
      s.hr();
      s.row(t('net'), '${fmtNum(inc - exp)} $cur'.trim(),
          color: inc - exp >= 0 ? _inc : _exp, bold: true);
      s.space(8);
    }
    if (accounts.length > 1) {
      await s.ensure(90);
      s.blockTitle(t('pdf_family_total'));
      for (final e in byCur.entries) {
        final net = e.value[0] - e.value[1];
        final c = e.key;
        s.row(c.isEmpty ? t('prof_total') : '${t('prof_total')} · $c',
            '${fmtNum(net)}${c.isEmpty ? '' : ' $c'}',
            color: net >= 0 ? _inc : _exp, bold: true);
      }
    }
    s.foot(t('pdf_family_title'));
    await s.finish();
    return PdfDoc.build(s.pages);
  }

  // ---------- الإيصالات ----------
  static Future<Uint8List> receipts(AppData d, Tr tr, {String? font}) async {
    final t = tr.t;
    final rtl = tr.isAr;
    final cur = d.settings.cur;
    final items = [
      for (final x in d.tx)
        if ((x.extra['img'] as String?)?.isNotEmpty == true) x
    ]..sort((x, y) {
        final c = y.date.compareTo(x.date);
        return c != 0 ? c : y.t.compareTo(x.t);
      });

    final s = _Sheet(font, rtl);
    const cols = 2, rows = 3;
    const gap = 10.0;
    final cellW = (_w - gap) / cols;
    final top = _m + 46;
    final cellH = (PdfDoc.a4h - top - _m - gap * (rows - 1)) / rows;

    if (items.isEmpty) {
      s.head(t('receipts'), '${items.length}');
      s.note(t('rc_empty'));
      s.foot(t('receipts'));
      await s.finish();
      return PdfDoc.build(s.pages);
    }

    for (var i = 0; i < items.length; i++) {
      final onPage = i % (cols * rows);
      if (onPage == 0) {
        if (i > 0) {
          s.foot(t('receipts'));
          await s.newPage();
        }
        s.head(t('receipts'), '${items.length} ${t('rc_photo')}  ·  ${isoDay(DateTime.now())}');
      }
      final x = items[i];
      final col = rtl ? (cols - 1 - (onPage % cols)) : (onPage % cols);
      final rowI = onPage ~/ cols;
      final dx = _m + col * (cellW + gap);
      final dy = top + rowI * (cellH + gap);
      await s.receiptCell(
        Rect.fromLTWH(dx, dy, cellW, cellH),
        x.extra['img'] as String,
        x,
        cur,
        t('type_${x.type}'),
      );
    }
    s.foot(t('receipts'));
    await s.finish();
    return PdfDoc.build(s.pages);
  }

  /// بيحفظ الملف ويرجّع true لو اتحفظ فعلاً
  static Future<bool> save(Uint8List bytes, String name) async {
    final p = await FilePicker.platform.saveFile(
      dialogTitle: name,
      fileName: name,
      bytes: bytes,
    );
    return p != null;
  }
}

/// صفحة واحدة بتترسم على كانفاس فلاتر بمقاس A4 (نقط ×2).
class _Sheet {
  final String? font;
  final bool rtl;
  final List<PdfImagePage> pages = [];

  ui.PictureRecorder _rec = ui.PictureRecorder();
  late Canvas c;
  double y = _m;
  int _n = 0;

  _Sheet(this.font, this.rtl) {
    _start();
  }

  static const double _scale = 2.0;

  void _start() {
    _rec = ui.PictureRecorder();
    c = Canvas(_rec);
    c.scale(_scale);
    c.drawRect(const Rect.fromLTWH(0, 0, PdfDoc.a4w, PdfDoc.a4h),
        Paint()..color = const Color(0xFFFFFFFF));
    _n++;
    y = _m;
  }

  TextPainter _p(String s, double size, Color color, bool bold, TextAlign align,
      {double width = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: font,
          fontSize: size,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: align,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: width == 0 ? _w : width);
    return tp;
  }

  void head(String title, String sub) {
    final a = _p(title, 20, _ink, true, TextAlign.start);
    a.paint(c, Offset(_m, y));
    y += a.height + 4;
    final b = _p(sub, 10, _mut, false, TextAlign.start);
    b.paint(c, Offset(_m, y));
    y += b.height + 8;
    c.drawRect(Rect.fromLTWH(_m, y, _w, 1), Paint()..color = _line);
    y += 12;
  }

  void blockTitle(String s) {
    final a = _p(s, 12.5, _ink, true, TextAlign.start);
    a.paint(c, Offset(_m, y));
    y += a.height + 6;
  }

  void note(String s) {
    final a = _p(s, 11, _mut, false, TextAlign.start);
    a.paint(c, Offset(_m, y));
    y += a.height + 8;
  }

  void space(double h) => y += h;

  void hr() {
    y += 6;
    c.drawRect(Rect.fromLTWH(_m, y, _w, 1), Paint()..color = _line);
    y += 10;
  }

  /// صف: نص في أول السطر (يمين في العربي) وقيمة في آخره
  void row(String label, String value,
      {Color color = _ink, bool bold = false, double size = 11, String? sub}) {
    final l = _p(label, size, _ink, bold, TextAlign.start);
    final v = _p(value, size, color, true, TextAlign.end);
    l.paint(c, Offset(_m, y));
    v.paint(c, Offset(_m, y));
    var h = math.max(l.height, v.height);
    if (sub != null) {
      final sp = _p(sub, 9, _mut, false, TextAlign.start);
      sp.paint(c, Offset(_m, y + h - 2));
      h += sp.height - 2;
    }
    y += h + 7;
  }

  /// صف بند: اسم + مبلغ + شريط نسبة
  void barRow(String label, String value, double frac) {
    final l = _p(label, 11, _ink, false, TextAlign.start);
    final v = _p(value, 11, _ink, true, TextAlign.end);
    l.paint(c, Offset(_m, y));
    v.paint(c, Offset(_m, y));
    y += math.max(l.height, v.height) + 4;
    final w = (_w * frac.clamp(0.0, 1.0)).clamp(2.0, _w).toDouble();
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(_m, y, _w, 4), const Radius.circular(2)),
        Paint()..color = _line);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(_m, y, w, 4), const Radius.circular(2)),
        Paint()..color = _acc);
    y += 12;
  }

  Future<void> ensure(double h) async {
    if (y + h <= PdfDoc.a4h - _m - 18) return;
    await newPage();
  }

  /// يقفل الصفحة الحالية ويبدأ واحدة جديدة
  Future<void> newPage() async {
    await finish();
    _start();
  }

  Future<void> receiptCell(
      Rect box, String path, Tx x, String cur, String typeLabel) async {
    final r = RRect.fromRectAndRadius(box, const Radius.circular(Rd.s));
    c.drawRRect(r, Paint()..color = const Color(0xFFF3F4F6));
    final img = await _decode(path);
    if (img != null) {
      c.save();
      c.clipRRect(r);
      final dst = Rect.fromLTWH(box.left, box.top, box.width, box.height - 34);
      _cover(img, dst);
      c.restore();
      img.dispose();
    } else {
      final p = _p('—', 16, _mut, false, TextAlign.center, width: box.width);
      p.paint(c, Offset(box.left, box.top + box.height / 2 - 24));
    }
    final cap = '${x.date}  ·  ${x.cat.isNotEmpty ? catLabel(x.cat) : typeLabel}';
    final a = _p(cap, 8.5, _mut, false, TextAlign.start, width: box.width - 4);
    a.paint(c, Offset(box.left + 2, box.bottom - 32));
    final b = _p('${signedNum(x.amt, displaySignOf(x.type))} $cur', 10,
        displaySignOf(x.type) > 0
            ? _inc
            : (displaySignOf(x.type) < 0 ? _exp : _ink), true, TextAlign.start,
        width: box.width - 4);
    b.paint(c, Offset(box.left + 2, box.bottom - 21));
  }

  void _cover(ui.Image img, Rect dst) {
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    if (iw <= 0 || ih <= 0) return;
    final sc = math.max(dst.width / iw, dst.height / ih);
    final sw = dst.width / sc, sh = dst.height / sc;
    final src = Rect.fromCenter(
        center: Offset(iw / 2, ih / 2),
        width: sw.clamp(1.0, iw).toDouble(),
        height: sh.clamp(1.0, ih).toDouble());
    c.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.medium);
  }

  Future<ui.Image?> _decode(String path) async {
    try {
      final f = File(path);
      if (!await f.exists()) return null;
      final bytes = await f.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 900);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  void foot(String title) {
    final a = _p('My Cash: Tracker  ·  $title', 8.5, _mut, false, TextAlign.start);
    a.paint(c, Offset(_m, PdfDoc.a4h - _m + 6));
    final b = _p('$_n', 8.5, _mut, false, TextAlign.end);
    b.paint(c, Offset(_m, PdfDoc.a4h - _m + 6));
  }

  Future<void> finish() async {
    final pic = _rec.endRecording();
    final iw = (PdfDoc.a4w * _scale).round();
    final ih = (PdfDoc.a4h * _scale).round();
    final img = await pic.toImage(iw, ih);
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data != null) {
      final rgba = data.buffer.asUint8List();
      final rgb = Uint8List(iw * ih * 3);
      var j = 0;
      for (var i = 0; i + 3 < rgba.length; i += 4) {
        rgb[j++] = rgba[i];
        rgb[j++] = rgba[i + 1];
        rgb[j++] = rgba[i + 2];
      }
      pages.add(PdfImagePage(rgb, iw, ih));
    }
    img.dispose();
    pic.dispose();
  }
}
