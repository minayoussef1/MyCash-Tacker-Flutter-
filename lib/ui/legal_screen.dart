import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/legal/legal.dart';
import '../core/legal/legal_text.dart';
import '../core/theme/app_scope.dart';
import 'ios_list.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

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
    final List<Widget> doc = [];
    for (final s in sections) {
      doc.add(Padding(
        padding: const EdgeInsets.only(top: Sp.x16, bottom: Sp.x6),
        child: Text(s.title(lang),
            style: TextStyle(
                fontSize: 16.5, fontWeight: FontWeight.w800, color: p.text, height: 1.35)),
      ));
      for (final para in s.paras(lang)) {
        doc.add(Padding(
          padding: const EdgeInsets.only(bottom: Sp.x8),
          child: Text(para, style: TextStyle(fontSize: 14.5, height: 1.8, color: p.text)),
        ));
      }
    }
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 34),
            children: [
              IosSubHeader(title: title),
              Text('My Cash: Tracker · v$legalVersion',
                  style: TextStyle(fontSize: 12.5, color: p.mut)),
              const SizedBox(height: 14),
              ...doc,
            ],
          ),
        ),
      ),
    );
  }
}
