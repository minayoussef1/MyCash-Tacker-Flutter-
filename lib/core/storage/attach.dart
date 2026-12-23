import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_scope.dart';
import '../theme/tokens.dart';
import '../../core/theme/sys.dart';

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

/// (493) تشغيل ملاحظة صوتية من أي مكان (صف «إضافة عملية» وصف المعاملة).
Future<void> playVoiceFile(String path) async {
  await _player.stop();
  await _player.play(DeviceFileSource(path));
}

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
    // (290) الأيقونات دي 18px من غير كلام، فقارئ الشاشة كان بيقراها «زرار».
    final tr = context.dependOnInheritedWidgetOfExactType<AppScope>()?.tr;
    String lbl(String k, String fallback) {
      final v = tr?.t(k);
      return (v == null || v == k) ? fallback : v;
    }

    return Row(mainAxisSize: MainAxisSize.min, children: [
      // (529bb) الإيصال بقى صورة مصغّرة بمساحة لمس ٤٤، مش أيقونة ١٨:
      // المستخدم بيشوف إن في صورة وبيعرف يفتحها من غير تخمين.
      if (img != null) ReceiptThumb(path: img, color: color),
      if (voice != null)
        _btn(CupertinoIcons.play_circle_fill, lbl('a11y_voice', 'Play the voice note'),
            () => playVoiceFile(voice)),
    ]);
  }

  Widget _btn(IconData i, String label, VoidCallback f) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: f,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
            child: Icon(i, size: 18, color: color),
          ),
        ),
      );
}

/// (529bb) صورة الإيصال المصغّرة: ٣٢ في مساحة لمس ٤٤×٤٤، بتفتح الصورة
/// بكامل الشاشة. مستخدمة في صف السجل وفي صفوف العملية التانية.
class ReceiptThumb extends StatelessWidget {
  final String path;
  final Color color;
  const ReceiptThumb({super.key, required this.path, required this.color});

  @override
  Widget build(BuildContext context) {
    final tr = context.dependOnInheritedWidgetOfExactType<AppScope>()?.tr;
    final v = tr?.t('a11y_receipt');
    final label =
        (v == null || v == 'a11y_receipt') ? 'Open the receipt photo' : v;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: const ValueKey('tx-photo'),
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            showDialog(context: context, builder: (_) => ImgView(path: path)),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Rd.s),
                // إيصال أبيض على كارت أبيض: الحد الشعرة هو اللي بيعرّفه.
                border:
                    Border.all(color: color.withValues(alpha: .28), width: .5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.file(
                File(path),
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                errorBuilder: (c, e, st) =>
                    Icon(CupertinoIcons.photo, size: 18, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// عارض صورة بكامل الشاشة: زوم بالإصبع ودبل تاب للتقريب.
/// بيستخدم في أي مكان بنفتح فيه إيصال.
class ImgView extends StatefulWidget {
  final String path;
  const ImgView({super.key, required this.path});

  @override
  State<ImgView> createState() => _ImgViewState();
}

class _ImgViewState extends State<ImgView> {
  final TransformationController _tc = TransformationController();
  Offset _tapAt = Offset.zero;

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  void _zoom() {
    final zoomed = _tc.value.getMaxScaleOnAxis() > 1.2;
    if (zoomed) {
      _tc.value = Matrix4.identity();
      return;
    }
    const scale = 2.6;
    final m = Matrix4.identity();
    m[0] = scale;
    m[5] = scale;
    m[10] = scale;
    m[12] = -_tapAt.dx * (scale - 1);
    m[13] = -_tapAt.dy * (scale - 1);
    _tc.value = m;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(Sp.x6),
      backgroundColor: Colors.black,
      child: GestureDetector(
        onDoubleTapDown: (d) => _tapAt = d.localPosition,
        onDoubleTap: _zoom,
        child: InteractiveViewer(
          transformationController: _tc,
          minScale: 0.8,
          maxScale: 8,
          // (289) لو الملف اتمسح من الجهاز، بلاش مربع أحمر.
          child: Center(
            child: Image.file(
              File(widget.path),
              errorBuilder: (c, e, st) => const Icon(CupertinoIcons.photo,
                  color: Sys.grayLight, size: 40),
            ),
          ),
        ),
      ),
    );
  }
}
