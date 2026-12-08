import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/legal/legal.dart';
import '../core/util/build_info.dart';
import 'env_diag_card.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import 'kit.dart';
import 'ios_list.dart';
import 'legal_screen.dart';
import 'widgets.dart';

void openAbout(BuildContext c) =>
    Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));

/// بيانات المطوّر وروابطه — تيليجرام ويوتيوب بيتفتحوا في المتصفح الخارجي،
/// وسياسة الخصوصية والشروط بيتفتحوا كصفحات جوه التطبيق.
const String aboutDeveloperName = 'Mina Maximos';
const String aboutTelegramHandle = '@maxroid11';
const String aboutTelegramUrl = 'https://t.me/maxroid11';

/// رقم القناة زي ما هو بالظبط — أي تغيير في الحروف يكسر الرابط.
const String aboutYoutubeUrl =
    'https://www.youtube.com/channel/UCMEX9dbwd1ohN2qbuprM2jw';

/// فتح رابط في المتصفح الخارجي، وتجاهل أي فشل بهدوء (نفس أسلوب الشاشة القانونية).
Future<void> openAboutLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// عن التطبيق
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final lang = a.tr.lang;
    final privacyTitle = legalPrivacyTitles[lang] ?? legalPrivacyTitles['en']!;
    final termsTitle = legalTermsTitles[lang] ?? legalTermsTitles['en']!;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              IosSubHeader(title: t('set_about')),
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
              // (230) علامة النسخة: عشان نعرف إيه الزيب المثبّت على الموبايل.
              Center(
                  child: Text('${t('about_version')} 1.0 · $kBuildPhase',
                      style: TextStyle(color: p.mut))),
              const SizedBox(height: 2),
              Center(
                child: Text(aboutDeveloperName,
                    style: TextStyle(fontSize: 13, color: p.mut)),
              ),
              const SizedBox(height: 22),
              IosCard(
                child: Text(t('about_text'), style: TextStyle(fontSize: 14.5, height: 1.9, color: p.text)),
              ),
              const SizedBox(height: 18),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.paperplane_fill,
                  color: const Color(0xFF229ED9),
                  label: t('about_telegram'),
                  value: aboutTelegramHandle,
                  onTap: () => openAboutLink(aboutTelegramUrl),
                ),
                IosRow(
                  icon: CupertinoIcons.play_rectangle_fill,
                  color: const Color(0xFFFF3B30),
                  label: t('about_youtube'),
                  onTap: () => openAboutLink(aboutYoutubeUrl),
                ),
                IosRow(
                  icon: CupertinoIcons.hand_raised_fill,
                  color: const Color(0xFF8E8E93),
                  label: privacyTitle,
                  onTap: () => openPrivacy(context),
                ),
                IosRow(
                  icon: CupertinoIcons.doc_text_fill,
                  color: const Color(0xFF8E8E93),
                  label: termsTitle,
                  onTap: () => openTerms(context),
                ),
              ]),
              // (230) كارت التشخيص: مكانه هنا جنب علامة النسخة، عشان نطلب من
              // مينا حاجة واحدة بس (نسخة + حالة الزجاج والتمويه والسحب) بدل
              // ما نخمّن من الصور. مفيش تسجيل دخول ومفيش أي تعديل على الشكل.
              const EnvDiagCard(),
            ],
          ),
        ),
      ),
    );
  }
}
