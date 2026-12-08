import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/build_info.dart';
import '../core/util/env_diag.dart';
import 'dock.dart' show dockDragEnabled, dockLensDiag;
import 'ios_list.dart';
import 'ios_feedback.dart';

/// كارت تشخيص البيئة: بيقرا بس، ومفيش تسجيل دخول.
class EnvDiagCard extends StatefulWidget {
  const EnvDiagCard({super.key});

  @override
  State<EnvDiagCard> createState() => _EnvDiagCardState();
}

class _EnvDiagCardState extends State<EnvDiagCard> {
  String _out = '';
  bool _busy = false;

  /// (230) حالة الرسوميات كما هي في اللحظة دي. كل سطر مقروء من متغير أو من
  /// flag بتاع المحرك — مفيش تخمين لنوع الريندرر: بنقول «دعم فلتر» وبس.
  String _graphics(String perf) {
    final filterOk = ImageFilter.isShaderFilterSupported;
    final gate = liquidGlass && glassShaderOk && filterOk;
    final last = lastDragAt;
    final ago = last == null
        ? 'never'
        : '${DateTime.now().difference(last).inSeconds}s ago';
    return 'phase: $kBuildPhase\n'
        'perf: $perf\n'
        'glass switch: ${liquidGlass ? 'on' : 'off'}\n'
        'shader loaded: ${glassShaderOk ? 'yes' : 'no'}\n'
        'platform filter support: ${filterOk ? 'yes' : 'no'} (proxy, not a renderer name)\n'
        'lens gate: ${gate ? 'open' : 'closed'}\n'
        'blur: ${blurScale > 0 ? 'on' : 'off'} (noBlur=$noBlur, '
        'saved=${blurSaved.toStringAsFixed(2)}, '
        'effective=${blurScale.toStringAsFixed(2)})\n'
        'lens params: ${dockLensDiag()}\n'
        'drag: enabled=${dockDragEnabled ? 'yes' : 'no'} · '
        'starts=$dragStartCount · updates=$dragUpdateCount · '
        'ends=$dragEndCount · last=$ago · '
        'state=${dragActive ? 'active' : 'idle'}';
  }

  Future<void> _run() async {
    setState(() => _busy = true);
    // (230) بنقرا حالة الرسوميات قبل أي await.
    final graphics = _graphics(AppScope.of(context).perf.name);
    String t;
    try {
      final i = await EnvDiag.read();
      t = '$graphics\n'
          'package: ${i.package}\n'
          'apk: ${i.apkPath}\n'
          'SHA-1: ${i.sha1}\n'
          'SHA-256: ${i.sha256}\n'
          'play services: ${i.gms}'
          '${i.error.isEmpty ? '' : '\nerrors: ${i.error}'}';
    } catch (e) {
      t = '$graphics\nfailed: $e';
    }
    if (mounted) {
      setState(() {
        _out = t;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final ar = a.tr.isAr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        IosSubHeader(title: ar ? 'تشخيص البيئة' : 'Environment diagnosis'),
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  ar
                      ? 'بيعرض اسم الحزمة وبصمة توقيع الـ APK المثبّت فعلاً، ومعاه حالة الزجاج والشادر والتمويه وعدّاد السحب. من غير تسجيل دخول.'
                      : 'Shows the package name and the signing fingerprint of the installed APK, plus the glass, shader, blur and drag state. No sign-in.',
                  style: TextStyle(fontSize: 12, color: p.mut, height: 1.6)),
              const SizedBox(height: 8),
              Text(
                  ar
                      ? 'اسحب القطرة بين التابات كام مرة الأول، وبعدين اضغط الزرار — سطر «drag» بيورّي هل السحب وصل فعلًا.'
                      : 'Drag the drop between tabs a few times first, then tap the button — the drag line shows whether the drags actually arrived.',
                  style: TextStyle(fontSize: 12, color: p.mut, height: 1.6)),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _busy ? null : _run,
                child: Text(ar ? 'اعرض المعلومات' : 'Show info'),
              ),
              if (_out.isNotEmpty) ...[
                SelectableText(_out, style: TextStyle(fontSize: 11.5, color: p.text, height: 1.5)),
                TextButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _out));
                    if (context.mounted) {
                      toast(context, ar ? 'اتنسخت' : 'Copied');
                    }
                  },
                  child: Text(ar ? 'نسخ' : 'Copy'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
