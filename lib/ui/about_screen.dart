import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/legal/legal.dart';
import '../core/state/app_state.dart';
import '../core/util/build_info.dart';
import '../core/util/changelog.dart';
import 'env_diag_card.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'stack_menu.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'legal_screen.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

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

/// (308) قائمة التغييرات: آخر عشر دفعات، سطر لكل واحدة.
void openChangelog(BuildContext c) {
  final a = AppScope.of(c);
  final t = a.tr.t;
  final p = a.pal;
  final ar = a.tr.isAr;
  showAppSheet(
    c,
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('about_changelog'),
              style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: Sp.x12),
        for (final e in kChangelog)
          Padding(
            padding: const EdgeInsets.only(bottom: Sp.x10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: Text(e.phase,
                      style: TextStyle(
                          fontSize: Fs.small,
                          fontWeight: FontWeight.w800,
                          color: a.acc[0])),
                ),
                const SizedBox(width: Sp.x6),
                Expanded(
                  child: Text(ar ? e.ar : e.en,
                      style: TextStyle(fontSize: Fs.sub, height: 1.55, color: p.text)),
                ),
              ],
            ),
          ),
      ],
    ),
    compact: true,
  );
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
        body: IosNavPage(
          title: t('set_about'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
            Center(
              child: Container(
                width: 92,
                height: 92,
                alignment: Alignment.center,
                // (310) P2-14: لون واحد مسطح زي أيقونة التطبيق في الضبط
                decoration: BoxDecoration(
                  color: accentFill(a.acc[0]),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const AppIcon('wallet', size: 46, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text('My Cash: Tracker',
                  style: TextStyle(fontSize: Fs.big, fontWeight: FontWeight.w800, color: p.text)),
            ),
            const SizedBox(height: 4),
            // (230) علامة النسخة: عشان نعرف إيه الزيب المثبّت على الموبايل.
            Center(
                child: Text('${t('about_version')} $kAppVersion · $kBuildNumber',
                    style: TextStyle(color: p.mut))),
            const SizedBox(height: 2),
            Center(
              child: Text(aboutDeveloperName,
                  style: TextStyle(fontSize: Fs.sub, color: p.mut)),
            ),
            const SizedBox(height: 22),
            IosCard(
              child: Text(t('about_text'), style: TextStyle(fontSize: Fs.p14_5, height: 1.9, color: p.text)),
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
                color: Sys.expenseLight,
                label: t('about_youtube'),
                onTap: () => openAboutLink(aboutYoutubeUrl),
              ),
              IosRow(
                icon: CupertinoIcons.hand_raised_fill,
                color: a.acc[0],
                label: privacyTitle,
                onTap: () => openPrivacy(context),
              ),
              IosRow(
                icon: CupertinoIcons.doc_text_fill,
                color: a.acc[0],
                label: termsTitle,
                onTap: () => openTerms(context),
              ),
              IosRow(
                icon: CupertinoIcons.time,
                color: Sys.incomeLight,
                label: t('about_changelog'),
                onTap: () => openChangelog(context),
              ),
            ]),
            // (230) كارت التشخيص: مكانه هنا جنب علامة النسخة، عشان نطلب من
            // مينا حاجة واحدة بس (نسخة + حالة الزجاج والتمويه والسحب) بدل
            // ما نخمّن من الصور. مفيش تسجيل دخول ومفيش أي تعديل على الشكل.
            const _PerfHudToggle(),
            const EnvDiagCard(),
          ],
        ),
      ),
    );
  }
}

/// (498) مفتاح قارئ زمن الفريم — جنب كارت التشخيص زي ما مينا طلب. القارئ
/// نفسه بيتعرض فوق الشاشة (perf_hud.dart) عشان يتقاس وانت بتسكرول.
class _PerfHudToggle extends ConsumerWidget {
  const _PerfHudToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final on = ref.watch(appProvider.select((d) => d.rest['perfHud'])) == true;
    return IosCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7.5),
        child: Row(children: [
          Container(
            width: Ic.tile,
            height: Ic.tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Sys.indigoLight,
                borderRadius: BorderRadius.circular(Rd.xs)),
            child: const Icon(CupertinoIcons.speedometer,
                size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('perf_hud'),
                    style: TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w500,
                        color: p.text)),
                const SizedBox(height: 2),
                Text(t('perf_hud_hint'),
                    style: TextStyle(fontSize: Fs.cap, color: p.mut)),
              ],
            ),
          ),
          IosSwitch(
              value: on,
              onChanged: (v) =>
                  ref.read(appProvider.notifier).setRest('perfHud', v)),
        ]),
      ),
    );
  }
}
