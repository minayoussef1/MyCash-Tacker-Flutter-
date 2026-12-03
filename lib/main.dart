import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'core/i18n/strings.dart';
import 'core/util/format.dart';
import 'core/theme/display_prefs.dart';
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
import 'ui/ios_transitions.dart';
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
    // تكبير الخط وتكبير الواجهة (صفحة المظهر) — بيتحفظوا في rest وبيتحمّلوا قبل runApp
    double sc(String k) =>
        double.tryParse('${ref.watch(appProvider.select((d) => d.rest[k])) ?? ''}') ?? 1.0;
    digitStyle =
        ref.watch(appProvider.select((d) => d.rest['digits'])) == 'arabic' ? 'arabic' : 'western';
    noAnim = ref.watch(appProvider.select((d) => d.rest['noAnim'])) == true;
    final noBlur = ref.watch(appProvider.select((d) => d.rest['noBlur'])) == true;
    final fontScale = sc('fontScale').clamp(0.85, 1.40).toDouble();
    final uiZoom = sc('uiZoom').clamp(0.85, 1.15).toDouble();
    final mode = switch (s.theme) {
      'auto' => ThemeMode.system,
      'dark' || 'glass' => ThemeMode.dark,
      _ => ThemeMode.light,
    };

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavKey,
      navigatorObservers: [EdgeBackDepthObserver()],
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
          TargetPlatform.android: IosRightTransitionsBuilder(),
          TargetPlatform.iOS: IosRightTransitionsBuilder(),
        }),),
      darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: family, splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent, hoverColor: Colors.transparent, pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: IosRightTransitionsBuilder(),
          TargetPlatform.iOS: IosRightTransitionsBuilder(),
        }),),
      builder: (context, child) {
        final b = Theme.of(context).brightness;
        var key = s.theme;
        // مفيش مستويات أداء خلاص: تلقائي دايماً = زجاج
        if (key == 'auto') key = b == Brightness.dark ? 'glass' : 'glasslight';
        var pal = Pal.resolve(key, b);
        if (lg == 'tinted' && pal.glassy) pal = pal.tint();
        displayLang = tr.lang;
        // تكبير الخط: textScaler على الشجرة كلها. تكبير الواجهة: تصغير المقاس المنطقي
        // ومضاعفة devicePixelRatio بنفس النسبة فالشجرة كلها بتتكبّر كأنها صورة واحدة.
        final mq = MediaQuery.of(context);
        final textScaler = fontScale == 1.0
            ? mq.textScaler
            : TextScaler.linear(mq.textScaler.scale(1.0) * fontScale);
        final appTree = Stack(
          fit: StackFit.passthrough,
          children: [
            AppScope(
              pal: pal,
              tr: tr,
              perf: noBlur ? Perf.low : Perf.high,
              acc: accentPair(s),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: pal.text),
                child: ScrollConfiguration(
                    behavior: const IosScrollBehavior(), child: SmsWatcher(child: BackupWatcher(child: child!))),
              ),
            ),
            // شريط 24 على الطرف الشمال للسحب-للرجعاء (EdgeBack) — جوه الزوم فالضغط
            // يتترجم صح عند أي نسبة، وبيتخبى على الرئيسية
            const Positioned(left: 0, top: 0, bottom: 0, width: 24, child: EdgeBack()),
          ],
        );
        if (uiZoom == 1.0) {
          return MediaQuery(data: mq.copyWith(textScaler: textScaler), child: appTree);
        }
        // تكبير الواجهة الحقيقي: الشجرة بتتبنى على مقاس منطقي أصغر (الشاشة ÷ الزوم)،
        // وبعدين Transform.scale بيكبّرها بصريًا لحد ما تملى الشاشة بالظبط.
        // الارتكاز topLeft (فيزيائي مش اتجاهي): الـ RenderTransform بينقل الطفل لـ (0,0)
        // ونقطة الارتكاز بتتحسب على صندوق العرض الكامل، فأي ارتكاز تاني (ومنه
        // AlignmentDirectional.topStart اللي بينحل ليمين في RTL) كان هيزيح المحتوى
        // ويسيب فراغ. الضغطات صح لأن hitTest بيعكس المصفوفة.
        return LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth / uiZoom;
            final h = constraints.maxHeight / uiZoom;
            return Transform.scale(
              scale: uiZoom,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: w,
                height: h,
                child: MediaQuery(
                  data: mq.copyWith(
                    size: Size(w, h),
                    devicePixelRatio: mq.devicePixelRatio * uiZoom,
                    textScaler: textScaler,
                    viewInsets: mq.viewInsets / uiZoom,
                    padding: mq.padding / uiZoom,
                    viewPadding: mq.viewPadding / uiZoom,
                  ),
                  child: appTree,
                ),
              ),
            );
          },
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
