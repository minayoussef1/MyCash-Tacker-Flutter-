import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import 'kit.dart';
import 'widgets.dart';

void openAbout(BuildContext c) =>
    Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));

/// عن التطبيق
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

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
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  children: [
                    RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: p.text)),
                    Expanded(
                      child: Center(
                        child: Text(t('set_about'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              Center(
                child: Container(
                  width: 92,
                  height: 92,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(colors: a.acc),
                  ),
                  child: const AppIcon('wallet', size: 46, color: Colors.white),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text('My Cash: Tracker',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: p.text)),
              ),
              const SizedBox(height: 4),
              Center(child: Text('${t('about_version')} 1.0', style: TextStyle(color: p.mut))),
              const SizedBox(height: 22),
              GlassCard(
                radius: 25,
                child: Text(t('about_text'), style: TextStyle(fontSize: 14.5, height: 1.9, color: p.text)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
