import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/util/build_info.dart';
import 'kit.dart';
import 'ios_list.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

void openHelp(BuildContext c) =>
    Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const HelpScreen()));

/// مساعدة ودعم: أسئلة سريعة
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
            children: [
              IosSubHeader(title: t('set_help')),
              for (var i = 1; i <= 5; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Sp.x12),
                  child: IosCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('help_q$i'),
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: p.text)),
                        const SizedBox(height: 6),
                        Text(t('help_a$i'), style: TextStyle(fontSize: Fs.bodyS, height: 1.8, color: p.mut)),
                      ],
                    ),
                  ),
                ),
              // (310) قسم «رسائل البنك»: التفاصيل اللي كانت في فقرة الشاشة الطويلة
              IosGroupHeader(title: t('help_sms_title')),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final k in const ['read', 'saved', 'notsaved', 'unread'])
                      Padding(
                        padding: const EdgeInsets.only(bottom: Sp.x12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t('help_sms_${k}_t'),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: Fs.bodyS,
                                    color: p.text)),
                            const SizedBox(height: Sp.x2),
                            Text(t('help_sms_$k'),
                                style: TextStyle(
                                    fontSize: Fs.sub, height: 1.8, color: p.mut)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Sp.x16),
              Center(
                child: Text('My Cash · $kAppVersion · $kBuildNumber',
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
