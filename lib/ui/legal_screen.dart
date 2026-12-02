import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/legal/legal.dart';
import '../core/legal/legal_text.dart';
import '../core/theme/app_scope.dart';
import 'ios_list.dart';
import 'widgets.dart';

/// بيفتح نص سياسة الخصوصية أو شروط الاستخدام بلغة التطبيق الحالية.
void openPrivacy(BuildContext c) =>
    Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const LegalScreen(privacy: true)));

void openTerms(BuildContext c) =>
    Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const LegalScreen(privacy: false)));

class LegalScreen extends StatelessWidget {
  final bool privacy;
  const LegalScreen({super.key, required this.privacy});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final lang = a.tr.lang;
    final sections = privacy ? privacySections : termsSections;
    final title = (privacy ? legalPrivacyTitles : legalTermsTitles)[lang] ??
        (privacy ? legalPrivacyTitles['en']! : legalTermsTitles['en']!);
    final url = privacy ? legalPrivacyUrl : legalTermsUrl;
    final List<Widget> doc = [];
    for (final s in sections) {
      doc.add(Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(s.title(lang),
            style: TextStyle(
                fontSize: 16.5, fontWeight: FontWeight.w800, color: p.text, height: 1.35)),
      ));
      for (final para in s.paras(lang)) {
        doc.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(para, style: TextStyle(fontSize: 14.5, height: 1.8, color: p.text)),
        ));
      }
    }
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 34),
            children: [
              IosSubHeader(title: title),
              Text('My Cash: Tracker · v$legalVersion',
                  style: TextStyle(fontSize: 12.5, color: p.mut)),
              const SizedBox(height: 14),
              ...doc,
              const SizedBox(height: 18),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  final uri = Uri.tryParse(url);
                  if (uri == null) return;
                  try {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } catch (_) {}
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.globe, size: 17, color: a.acc[0]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                            a.tr.isAr ? 'افتح نفس النص على الويب' : 'Open the same text on the web',
                            style: TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w600, color: a.acc[0])),
                      ),
                      Icon(CupertinoIcons.chevron_forward, size: 14, color: p.mut),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
