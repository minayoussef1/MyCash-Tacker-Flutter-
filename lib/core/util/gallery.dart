// (530) حفظ الإيصال في الجاليري.
//
// أندرويد ١٠+ بيكتب في MediaStore من غير أي صلاحية، فالمسار ده هو الصح:
// قناة واحدة `mycash/gallery` والنيتف هو اللي بيعمل الإدراج. لو القناة مش
// موجودة (نسخة ويب أو تشغيل في تست)، الدالة بترجّع false من غير ما ترمي.
import 'dart:io';

import 'package:flutter/services.dart';

const MethodChannel kGalleryChannel = MethodChannel('mycash/gallery');

/// بينسخ الصورة في صور الجهاز. بيرجّع true لو اتحفظت.
Future<bool> saveReceiptToGallery(String path) async {
  if (path.isEmpty) return false;
  final f = File(path);
  if (!f.existsSync()) return false;
  try {
    final ok = await kGalleryChannel.invokeMethod<bool>('save', {'path': path});
    return ok ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
