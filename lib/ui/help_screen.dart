import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import 'kit.dart';
import 'widgets.dart';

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
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: p.text)),
                    Expanded(
                      child: Center(
                        child: Text(t('set_help'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              for (var i = 1; i <= 5; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassCard(
                    radius: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('help_q$i'),
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: p.text)),
                        const SizedBox(height: 6),
                        Text(t('help_a$i'), style: TextStyle(fontSize: 14, height: 1.8, color: p.mut)),
                      ],
                    ),
                  ),
                ),
              Center(
                child: Text('My Cash · 1.0', style: TextStyle(fontSize: 12, color: p.mut)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
