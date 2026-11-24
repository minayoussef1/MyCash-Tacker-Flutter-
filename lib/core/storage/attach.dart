import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// مسار جديد داخل مجلد التطبيق للمرفقات (إيصالات / ملاحظات صوتية).
Future<String> newAttachPath(String sub, String ext) async {
  final d = await getApplicationDocumentsDirectory();
  final dir = Directory('${d.path}/$sub')..createSync(recursive: true);
  return '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.$ext';
}

/// نسخ ملف مختار جوه التطبيق عشان يفضل موجود حتى لو المصدر اتمسح.
Future<String> saveAttachment(String src, String sub, String ext) async {
  final dst = await newAttachPath(sub, ext);
  await File(src).copy(dst);
  return dst;
}

final AudioPlayer _player = AudioPlayer();

/// أيقونات صغيرة في صف المعاملة: الإيصال يتفتح، والملاحظة الصوتية تتشغّل.
class AttachIcons extends StatelessWidget {
  final Map<String, dynamic> extra;
  final Color color;
  const AttachIcons({super.key, required this.extra, required this.color});

  @override
  Widget build(BuildContext context) {
    final img = extra['img'] as String?;
    final voice = extra['voice'] as String?;
    if (img == null && voice == null) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (img != null)
        _btn(Icons.receipt_long_rounded, () => showDialog(
            context: context,
            builder: (_) => Dialog(child: Image.file(File(img))))),
      if (voice != null)
        _btn(Icons.play_circle_rounded, () async {
          await _player.stop();
          await _player.play(DeviceFileSource(voice));
        }),
    ]);
  }

  Widget _btn(IconData i, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(i, size: 18, color: color),
        ),
      );
}
