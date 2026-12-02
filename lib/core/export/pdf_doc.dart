import 'dart:io';
import 'dart:typed_data';

/// صفحة جوه الـ PDF: صورة RGB (٣ بايت للبكسل، من غير ألفا).
class PdfImagePage {
  final Uint8List rgb;
  final int width, height;
  const PdfImagePage(this.rgb, this.width, this.height);
}

/// كاتب PDF صغير: كل صفحة صورة A4 كاملة مضغوطة Flate.
///
/// ليه مش مكتبة pdf؟ لأن مكتبة pdf مش بتوصل الحروف العربي صح
/// (بتطلع مقطّعة أو مقلوبة — issue مفتوح عندهم)، وإحنا بنرسم الصفحة
/// بمحرّك فلاتر نفسه، فالعربي والإنجليزي بيطلعوا مظبوطين زي الشاشة.
class PdfDoc {
  static const double a4w = 595.28;
  static const double a4h = 841.89;

  static Uint8List build(List<PdfImagePage> pages) {
    final out = BytesBuilder();
    void w(String s) => out.add(s.codeUnits); // كله ASCII

    final total = 2 + pages.length * 3;
    final off = List<int>.filled(total + 1, 0);

    w('%PDF-1.4\n');

    // 1: Catalog
    off[1] = out.length;
    w('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

    // 2: Pages
    final kids = <String>[];
    for (var i = 0; i < pages.length; i++) {
      kids.add('${3 + i * 3} 0 R');
    }
    off[2] = out.length;
    w('2 0 obj\n<< /Type /Pages /Kids [${kids.join(' ')}] /Count ${pages.length} >>\nendobj\n');

    final box = '${a4w.toStringAsFixed(2)} ${a4h.toStringAsFixed(2)}';
    for (var i = 0; i < pages.length; i++) {
      final p = pages[i];
      final pageId = 3 + i * 3;
      final contId = pageId + 1;
      final imgId = pageId + 2;

      // Page
      off[pageId] = out.length;
      w('$pageId 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $box] '
          '/Resources << /XObject << /Im0 $imgId 0 R >> >> /Contents $contId 0 R >>\nendobj\n');

      // Content: الصورة مفرودة على الصفحة كلها
      final cm = '${a4w.toStringAsFixed(2)} 0 0 ${a4h.toStringAsFixed(2)} 0 0 cm';
      final content = 'q\n$cm\n/Im0 Do\nQ\n';
      final cb = Uint8List.fromList(content.codeUnits);
      off[contId] = out.length;
      w('$contId 0 obj\n<< /Length ${cb.length} >>\nstream\n');
      out.add(cb);
      w('endstream\nendobj\n');

      // Image XObject
      final z = Uint8List.fromList(ZLibEncoder().convert(p.rgb));
      off[imgId] = out.length;
      w('$imgId 0 obj\n<< /Type /XObject /Subtype /Image /Width ${p.width} '
          '/Height ${p.height} /ColorSpace /DeviceRGB /BitsPerComponent 8 '
          '/Filter /FlateDecode /Length ${z.length} >>\nstream\n');
      out.add(z);
      w('\nendstream\nendobj\n');
    }

    // xref
    final xref = out.length;
    w('xref\n0 ${total + 1}\n');
    w('0000000000 65535 f \n');
    for (var i = 1; i <= total; i++) {
      w('${off[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    w('trailer\n<< /Size ${total + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');

    return out.toBytes();
  }
}
