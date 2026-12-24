import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/build_info.dart';
import '../core/util/env_diag.dart';
import 'ios_list.dart';
import '../core/theme/tokens.dart';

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
    return 'phase: $kBuildPhase\n'
        'perf: $perf\n'
        'glass switch: ${liquidGlass ? 'on' : 'off'}\n'
        'shader loaded: ${glassShaderOk ? 'yes' : 'no'}\n'
        'platform filter support: ${filterOk ? 'yes' : 'no'} (proxy, not a renderer name)\n'
        'lens gate: ${gate ? 'open' : 'closed'}\n'
        'blur: ${blurScale > 0 ? 'on' : 'off'} (noBlur=$noBlur, '
        'saved=${blurSaved.toStringAsFixed(2)}, '
        'effective=${blurScale.toStringAsFixed(2)})\n'
        // (533) الدوك مش مصمت ولا فيه عدسة: زجاج ٤٠٪ + بلور ٧ (أو ٦٦٪
        // من غير بلور في الأداء المنخفض / لما البلور يكون مقفول).
        'dock: glass ${liquidGlass ? '40% + blur 7' : 'off (solid)'}, '
            'tap navigation';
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
    final t = a.tr.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        IosSubHeader(title: t('ed_title')),
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  t('ed_body1'),
                  style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
              const SizedBox(height: 8),
              Text(
                  t('ed_body2'),
                  style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
              const SizedBox(height: 10),
              CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
                onPressed: _busy ? null : _run,
                child: Text(t('ed_show')),
              ),
              if (_out.isNotEmpty) ...[
                SelectableText(_out, style: TextStyle(fontSize: Fs.p11_5, color: p.text, height: 1.5)),
                CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _out));
                    if (context.mounted) {
                    }
                  },
                  child: Text(t('ed_copy')),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
