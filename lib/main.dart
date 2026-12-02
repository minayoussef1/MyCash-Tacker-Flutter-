import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'core/i18n/strings.dart';
import 'core/notify/reminders.dart';
import 'core/state/app_state.dart';
import 'core/storage/backup.dart';
import 'core/storage/drive_auto.dart';
import 'core/storage/profiles.dart';
import 'core/storage/store.dart';
import 'core/models/cats.dart';
import 'core/models/models.dart';
import 'core/security/app_lock.dart';
import 'core/theme/app_scope.dart';
import 'core/theme/fonts.dart';
import 'core/theme/palette.dart';
import 'ui/onboarding_screen.dart';
import 'ui/shell.dart';
import 'ui/sms_watcher.dart';
import 'ui/backup_watcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final meta = await Profiles.loadMeta();
  Store.activeId = meta.active;
  final data = await Store.load();
  await loadAppFonts(); // الخطوط اللي موجودة في assets/fonts
  await Reminders.init();
  Reminders.syncSoon(data);
  unawaited(Backup.autoIfDue(data)); // نسخة تلقائية أسبوعية لو متفعّلة
  try {
    await Workmanager().initialize(driveAutoCallback);
  } catch (_) {}
  unawaited(DriveAuto.syncSchedule(data)); // جدولة نسخة درايف في الخلفية لو متفعّلة
  runApp(ProviderScope(
    overrides: [
      profilesProvider.overrideWith((ref) => ProfilesNotifier(ref, meta)),
      appProvider.overrideWith((ref) {
        final n = AppNotifier(data);
        n.runRecurring(); // تسجيل العمليات المتكررة المستحقة
        return n;
      }),
    ],
    child: const MyCashApp(),
  ));
}

class MyCashApp extends ConsumerWidget {
  const MyCashApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider.select((d) => d.settings));
    final tr = Tr(s.lang);
    final lg = ref.watch(appProvider.select((d) => d.rest['lg']));
    final family = resolveFont(ref.watch(appProvider.select((d) => d.rest['font'])));
    final mode = switch (s.theme) {
      'auto' => ThemeMode.system,
      'dark' || 'glass' => ThemeMode.dark,
      _ => ThemeMode.light,
    };

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: tr.t('app_name'),
      locale: Locale(s.lang),
      supportedLocales: const [
        Locale('ar'), Locale('en'), Locale('fr'), Locale('de'),
        Locale('it'), Locale('zh'), Locale('ja'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: mode,
      theme: ThemeData(brightness: Brightness.light, useMaterial3: true, fontFamily: family, splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent, hoverColor: Colors.transparent, pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),),
      darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: family, splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent, hoverColor: Colors.transparent, pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),),
      builder: (context, child) {
        final b = Theme.of(context).brightness;
        var key = s.theme;
        // مفيش مستويات أداء خلاص: تلقائي دايماً = زجاج
        if (key == 'auto') key = b == Brightness.dark ? 'glass' : 'glasslight';
        var pal = Pal.resolve(key, b);
        if (lg == 'tinted' && pal.glassy) pal = pal.tint();
        displayLang = tr.lang;
        return AppScope(
          pal: pal,
          tr: tr,
          perf: Perf.high,
          acc: accentPair(s),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: pal.text),
            child: ScrollConfiguration(
                behavior: const IosScrollBehavior(), child: SmsWatcher(child: BackupWatcher(child: child!))),
          ),
        );
      },
      home: LockGate(child: const OnboardingGate(child: Shell())),
    );
  }
}

/// سكرول iOS على الاتنين: ارتداد بدل تأثير أندرويد، وبدون glow
class IosScrollBehavior extends MaterialScrollBehavior {
  const IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
