import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// صورة الإيصال: بنصغّرها عشان تبقى خفيفة، والأرقام تفضل مقروءة.
/// أطول ضلع 1400 بكسل، و JPEG بجودة بتقل لحد ما الحجم يبقى تحت 180 كيلوبايت.
class ReceiptImage {
  static const int maxSide = 1400;
  static const int targetBytes = 180 * 1024;

  /// بيصوّر (camera = true) أو بيجيب من المعرض، بيصغّر، بيحفظ جوه مجلد
  /// receipts، وبيرجع مسار الملف الجديد. null يعني المستخدم لغى.
  static Future<String?> pick({required bool camera}) async {
    final XFile? x = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 3200,
      maxHeight: 3200,
      imageQuality: 92,
    );
    if (x == null) return null;
    final raw = await File(x.path).readAsBytes();
    final small = await compute(shrinkJpg, raw);
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/receipts')..createSync(recursive: true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ext = small == null ? _ext(x.path) : 'jpg';
    final dst = '${dir.path}/$stamp.$ext';
    await File(dst).writeAsBytes(small ?? raw, flush: true);
    return dst;
  }

  static String _ext(String path) {
    final i = path.lastIndexOf('.');
    if (i < 0 || i == path.length - 1) return 'jpg';
    final e = path.substring(i + 1).toLowerCase();
    return e.length <= 4 ? e : 'jpg';
  }
}

/// بيشتغل في isolate منفصل عشان الواجهة ما تتلخّش.
/// بيرجع null لو الصيغة مش مدعومة (زي HEIC) وساعتها بنحفظ الأصل زي ما هو.
Uint8List? shrinkJpg(Uint8List raw) {
  var im = img.decodeImage(raw);
  if (im == null) return null;
  if (im.width > ReceiptImage.maxSide || im.height > ReceiptImage.maxSide) {
    im = im.width >= im.height
        ? img.copyResize(im,
            width: ReceiptImage.maxSide, interpolation: img.Interpolation.average)
        : img.copyResize(im,
            height: ReceiptImage.maxSide, interpolation: img.Interpolation.average);
  }
  var q = 82;
  var out = img.encodeJpg(im, quality: q);
  while (out.length > ReceiptImage.targetBytes && q > 40) {
    q -= 8;
    out = img.encodeJpg(im, quality: q);
  }
  return out;
}
