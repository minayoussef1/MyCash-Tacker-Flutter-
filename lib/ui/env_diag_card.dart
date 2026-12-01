import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_scope.dart';
import '../core/util/env_diag.dart';
import 'ios_list.dart';

/// كارت تشخيص البيئة: بيقرا بس، ومفيش تسجيل دخول.
class EnvDiagCard extends StatefulWidget {
  const EnvDiagCard({super.key});

  @override
  State<EnvDiagCard> createState() => _EnvDiagCardState();
}

class _EnvDiagCardState extends State<EnvDiagCard> {
  String _out = '';
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    String t;
    try {
      final i = await EnvDiag.read();
      t = 'package: ${i.package}\n'
          'apk: ${i.apkPath}\n'
          'SHA-1: ${i.sha1}\n'
          'SHA-256: ${i.sha256}\n'
          'play services: ${i.gms}'
          '${i.error.isEmpty ? '' : '\nerrors: ${i.error}'}';
    } catch (e) {
      t = 'failed: $e';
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
                      ? 'بيعرض اسم الحزمة وبصمة توقيع الـ APK المثبّت فعلاً. من غير تسجيل دخول.'
                      : 'Shows the package name and the signing fingerprint of the installed APK. No sign-in.',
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
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ar ? 'اتنسخت' : 'Copied')));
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
