import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:workmanager/workmanager.dart';

import 'core/i18n/strings.dart';
import 'core/log/crash_log.dart';
import 'core/log/fatal.dart';
import 'core/util/format.dart';
import 'core/theme/display_prefs.dart';
import 'core/notify/reminders.dart';
import 'core/notify/widget_sync.dart';
import 'core/state/app_state.dart';
import 'core/storage/backup.dart';
import 'core/storage/drive_auto.dart';
import 'core/notify/low_bal_bg.dart';
import 'core/storage/profiles.dart';
import 'core/storage/store.dart';
import 'core/voice/tts.dart';
import 'core/models/cats.dart';
import 'core/models/models.dart';
import 'core/perf/display_mode.dart';
import 'core/security/app_lock.dart';
import 'core/security/screen_secure.dart';
import 'core/theme/app_scope.dart';
import 'core/theme/fonts.dart';
import 'core/theme/palette.dart';
import 'ui/ios_transitions.dart';
import 'ui/onboarding_screen.dart';
import 'ui/shell.dart';
import 'ui/sms_watcher.dart';
import 'ui/backup_watcher.dart';
import 'ui/status_bar.dart';
import 'core/theme/tokens.dart';

/// سحب لتحت والكيبورد مفتوحة يقفلها (175) — بستايل iOS. Listener على الأحداث
/// الخام فمش بيدخل سباق الإيماءات: سحب رأسي لتحت واضح (أكتر من الأفقي) وهي
/// مفتوحة = unfocus. بيتكررش لأن primaryFocus بيبقى null بعد أول مرة.
class _KeyboardDragDismiss extends StatelessWidget {
  final Widget child;
  const _KeyboardDragDismiss({required this.child});

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerMove: (e) {
        if (e.delta.dy > 6 &&
            e.delta.dy > e.delta.dx.abs() &&
            MediaQuery.of(context).viewInsets.bottom > 0) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      },
      child: child,
    );
  }
}

/// (379) خلفية التطبيق الثابتة ورا الشجرة: الشرايط اللي بتتكشّف حوالين
/// الشاشة بتبقى بلون/تدرج خلفية التطبيق مش أسود. الشاشة اللي ورا الشيت
/// مابتتصغّرش ومابتتعمّش ومابتتبلورش — ده اتشال خلاص.
class _SheetBackdrop extends StatelessWidget {
  final Widget child;
  final Pal pal;
  const _SheetBackdrop({required this.child, required this.pal});

  @override
  Widget build(BuildContext context) {
    final bg = pal.pageGrad.isNotEmpty
        ? BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: pal.pageGrad))
        : BoxDecoration(color: pal.page);
    // (379) الشاشة اللي ورا الشيت مابتتصغّرش ومابتتعمّش ومابتتبلورش:
    // iOS 26 بيسيبها زي ما هي، والشيت بيفرّق بسطحه وظله.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: DecoratedBox(decoration: bg)),
        child,
      ],
    );
  }
}

void main() {
  // (402) شبكة أمان: أي خطأ مش متوقع — حتى واحد في المستقبلات اللي بتشتغل في
  // الخلفية — بيتكتب في سجل الأخطاء وبيتعرض على الشاشة، بدل ما العملية تموت
  // في صمت وتسيب المستخدم قدام تطبيق بيقفل من غير كلمة.
  //
  // runZonedGuarded بيمسك أخطاء الـzone الجذري (اللي مش بيمسكها FlutterError
  // ولا PlatformDispatcher)، وCrashLog.install بيمسك التنين التانيين.
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    CrashLog.install();
    // أي widget بيرمي في البناء بيتعرض كنص مقروء بدل المربع الرمادي.
    ErrorWidget.builder = (details) => FatalSurface(
          message: shortFatal(details.exception),
          inline: true,
        );
    // (276) أول فريم فورًا: شاشة بداية بسيطة، والتحميل بيحصل وراها.
    runApp(const _Boot());
  }, (e, st) {
    unawaited(CrashLog.add(e, st, kind: 'zone'));
    fatalError.value = shortFatal(e);
  });
}

/// اللي بيتحمّل قبل أول شاشة حقيقية: ملف البيانات + الحسابات + الخطوط.
class _BootData {
  final ProfileState meta;
  final AppData data;
  const _BootData(this.meta, this.data);
}

class _Boot extends StatefulWidget {
  const _Boot();
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  late Future<_BootData> _f = _start();

  Future<_BootData> _start() async {
    try {
      final meta = await Profiles.loadMeta();
      Store.activeId = meta.active;
      final data = await Store.load();
      // (213) شادر الزجاج: بنترجمه قبل أول فريم عشان الدوك يطلع زجاج من أول لحظة.
      // (341) قبل كده كنا بنحمّل ensureLoaded (العدسة + الـblender) ونبلع أي
      // استثناء. لو شادر الـblender فشل على جهاز، علم glassShaderOk كان
      // بيفضل false والعدسة بتتقفل في صمت — وده اللي حصل على جهاز مينا.
      // دلوقتي بنحمّل شادر العدسة لوحده (هو اللي بيرسم) ونسجّل السبب.
      try {
        await LiquidGlassShaders.ensureLoaded();
      } catch (e, st) {
        // (341) الاستثناء مش معناه إن العدسة مش شغالة: ensureLoaded بيحمّل
        // شادر الـblender كمان، والعدسة ليها شادرها. بنسجّل السبب وبنقرأ
        // الحالة الحقيقية من الباكدج بدل ما نفترض.
        glassFailReason = '$e'.split('\n').first;
        unawaited(CrashLog.add(e, st, kind: 'glass'));
      }
      glassShaderOk = LiquidGlassShaders.isLoaded;
      if (!glassShaderOk && glassFailReason.isEmpty) {
        glassFailReason = 'lens shader not loaded';
      }
      return _BootData(meta, data);
    } catch (e, st) {
      // (284) أي استثناء غير متوقع بيتسجل في «الأخطاء الأخيرة» قبل ما الشاشة
      // تظهر، عشان المستخدم يقدر يبعتهولنا بدل سبينر مالوش آخر.
      unawaited(CrashLog.add(e, st, kind: 'boot'));
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootData>(
      future: _f,
      builder: (c, s) {
        // (284) قبل كده أي خطأ كان بيسيب السبينر شغال للأبد.
        if (s.hasError) {
          return _BootError(
            onRetry: () => setState(() => _f = _start()),
          );
        }
        final b = s.data;
        if (b == null) return const _Splash();
        return _App(meta: b.meta, data: b.data);
      },
    );
  }
}

/// (284) شاشة فشل الإقلاع: رسالة قصيرة وزرار «جرّب تاني». من غير أي لمس
/// لبيانات المستخدم — اللي حصل إن حاجة في التحميل وقعت، والملف زي ما هو.
/// (402) سطح الخطأ الظاهر: بنقول للمستخدم إن حاجة وقعت، وبنوريه النص عشان
/// يبعته، وبنعرضله زرار نسخ. بيشتغل في حالتين: بديل للودجت اللي وقع في البناء
/// ([inline])، أو طبقة فوق الشجرة كلها لما خطأ يوصل من الـzone.
class FatalSurface extends StatelessWidget {
  final String message;
  final bool inline;
  const FatalSurface({super.key, required this.message, this.inline = false});

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final fg = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final bg = dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
    final mut = dark ? const Color(0xFFB0B0B8) : const Color(0xFF6B6B72);
    final panel = Container(
      margin: const EdgeInsets.all(Sp.x20),
      padding: const EdgeInsets.all(Sp.x16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Rd.l),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('حصل خطأ والتطبيق مش قادر يكمل',
              style: TextStyle(
                  fontSize: Fs.bodyL, fontWeight: FontWeight.w700, color: fg)),
          const SizedBox(height: Sp.x8),
          Text(message,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: Fs.small, color: mut, height: 1.5)),
          const SizedBox(height: Sp.x12),
          Row(
            children: [
              TextButton(
                onPressed: () => Clipboard.setData(ClipboardData(text: message)),
                child: const Text('انسخ الخطأ'),
              ),
            ],
          ),
          Text('ابعت النص ده وهنعرف السبب من غير تخمين',
              style: TextStyle(fontSize: Fs.cap, color: mut)),
        ],
      ),
    );
    if (inline) return panel;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: const Color(0x66000000),
        child: Center(child: SingleChildScrollView(child: panel)),
      ),
    );
  }
}

/// الطبقة اللي بترسم [fatalError] فوق كل حاجة.
class FatalOverlay extends StatelessWidget {
  final Widget child;
  const FatalOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ValueListenableBuilder<String?>(
          valueListenable: fatalError,
          builder: (c, msg, _) => msg == null
              ? const SizedBox.shrink()
              : Positioned.fill(
                  child: FatalSurface(message: msg)),
        ),
      ],
    );
  }
}

class _BootError extends StatelessWidget {
  final VoidCallback onRetry;
  const _BootError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final fg = dark ? const Color(0xFFF5F5F7) : const Color(0xFF0A0A0A);
    final mut = dark ? const Color(0xFF9A9AA0) : const Color(0xFF6B6B70);
    final card = dark ? const Color(0xFF1C1C1E) : Colors.white;
    return ColoredBox(
      color: dark ? const Color(0xFF0B0B0C) : const Color(0xFFF2F2F7),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.exclamationmark_triangle,
                    size: 34, color: mut),
                const SizedBox(height: 14),
                Text('التطبيق مافتحش',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: Fs.p19, fontWeight: FontWeight.w800, color: fg)),
                const SizedBox(height: 8),
                Text(
                    'حصلت مشكلة وإحنا بنحمّل بياناتك. بياناتك زي ما هي ومحدش لمسها',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.bodyS, height: 1.6, color: mut)),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: onRetry,
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x28),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(Rd.l),
                      border: Border.all(color: mut.withValues(alpha: .35)),
                    ),
                    child: Text('جرّب تاني',
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w700,
                            color: fg)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شاشة البداية: خلفية النظام + سبينر آيفون رفيع.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xFF0B0B0C) : const Color(0xFFF2F2F7),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CupertinoActivityIndicator(radius: 10),
        ),
      ),
    );
  }
}

/// الشجرة الحقيقية: بتبني الـ ProviderScope بالبيانات اللي اتقرت، وبعد أول فريم
/// بتكمّل الباقي (إشعارات، ويدجت، نسخ احتياطي، وورك مانجر) من غير ما توقف الفتح.
class _App extends StatefulWidget {
  final ProfileState meta;
  final AppData data;
  const _App({required this.meta, required this.data});
  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _afterBoot(widget.data);
      // (554) بنطلب معدل الشاشة اللي النظام عليه (مش أعلى معدل). أول مرة
      // هنا، وبعدها كل رجوع للتطبيق أو تغيير إعداد الشاشة.
      unawaited(DisplayRefresh.requestHighRefresh());
    });
  }

  /// (554) المستخدم ممكن يغيّر معدل الشاشة من إعدادات النظام والتطبيق فاتح:
  /// بنقرا من جديد ونمشي على اللي بقى، مش نفضل على القديم.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(DisplayRefresh.requestHighRefresh());
    }
  }

  @override
  void didChangeMetrics() {
    unawaited(DisplayRefresh.requestHighRefresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        profilesProvider.overrideWith((ref) => ProfilesNotifier(ref, widget.meta)),
        appProvider.overrideWith((ref) {
          final n = AppNotifier(widget.data);
          n.runRecurring(); // تسجيل العمليات المتكررة المستحقة
          // (355) الرد الصوتي بيتشغّل لوحده أول مرة لو المستخدم ما اختارش
          // قبل كده والمحرك فيه صوت عربي. مش متاح = يفضل مقفول بالسبب زي ما هو.
          if (!widget.data.rest.containsKey('ttsOn')) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              unawaited(Tts.check().then((st) {
                if (st == TtsStatus.ok) n.setRest('ttsOn', true);
              }));
            });
          }
          return n;
        }),
      ],
      child: const MyCashApp(),
    );
  }
}

/// (276) الباقي بعد أول فريم — قبل كده كان بيتستنى كله قبل runApp.
void _afterBoot(AppData data) {
  unawaited(() async {
    try {
      await Reminders.init();
      Reminders.syncSoon(data);
    } catch (_) {}
    WidgetSync.init();
    try {
      await WidgetSync.takeAtStart();
    } catch (_) {}
    unawaited(WidgetSync.push(data));
    unawaited(Backup.autoIfDue(data)); // نسخة تلقائية أسبوعية لو متفعّلة
    try {
      await Workmanager().initialize(driveAutoCallback);
    } catch (_) {}
    unawaited(DriveAuto.syncSchedule(data)); // جدولة نسخة درايف في الخلفية
    unawaited(LowBalBg.syncSchedule(data)); // (379) تنبيه المتاح في الخلفية
  }());
}

class MyCashApp extends ConsumerWidget {
  const MyCashApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider.select((d) => d.settings));
    final tr = Tr(s.lang);
    // (507) خط التطبيق ثابت: اللاتيني + العربي كـfallback (fonts.dart).
    const family = kAppFontFamily;
    // تكبير الخط وتكبير الواجهة (صفحة المظهر) — بيتحفظوا في rest وبيتحمّلوا قبل runApp
    double sc(String k) =>
        double.tryParse('${ref.watch(appProvider.select((d) => d.rest[k])) ?? ''}') ?? 1.0;
    // شكل الأرقام العربي للعربي بس (171): أي لغة تانية = أرقام غربية دايمًا،
    // والتفضيل المحفوظ في rest['digits'] ما بيتمسش فبيرجع مع الرجوع للعربي.
    // s متتابَع فوق، فتغيير اللغة بيأثر فورًا بدون إعادة تشغيل.
    // (514) الافتراضي بقى عربي لما اللغة عربي: مينا اختار أرقام عربية في
    // المظهر، وطلب إن كل رقم في التطبيق يتبع اختياره. لو اختار «غربي» بنفسه
    // الاختيار بتاعه يكسب (القيمة المحفوظة 'western').
    final digitPref = ref.watch(appProvider.select((d) => d.rest['digits']));
    digitStyle = digitsFor(s.lang, digitPref);
    uiLang = s.lang;
    noAnim = ref.watch(appProvider.select((d) => d.rest['noAnim'])) == true;
    stackOpen = ref.watch(appProvider.select((d) => d.rest['stackOpen'])) == true;
    // (213) زجاج الدوك: شغال افتراضيًا (المفتاح مش موجود = شغال)، وبس المستخدم
    // يقفله من الإعدادات بيقفل. الأداء المنخفض بيتحسب في dock.dart لوحده.
    liquidGlass =
        ref.watch(appProvider.select((d) => d.rest['liquidGlass'])) != false;
    noBlur = ref.watch(appProvider.select((d) => d.rest['noBlur'])) == true;
    // (337) منع لقطات الشاشة: مفتاح واحد في الإعدادات، مقفول افتراضيًا،
    // والجانب الأندرويدي بياخد القيمة على قناة mycash/priv.
    ScreenSecure.apply(
        ref.watch(appProvider.select((d) => d.rest['screenSecure'])) == true);
    // (184) قوة التمويه من سلايدر الإعدادات — 0 = مفيش بلور خالص
    // (229) ومفتاح «التمويه» (noBlur) بيسيب القيمة المحفوظة زي ما هي ويكتب
    // صفر في القيمة الفعّالة: كل حاجة بتقرا blurScale (شريط، قوايم، شيتات،
    // بلور جوه اللينس نفسه) بتقف معاه — والزجاج بيفضل شغال لأنه مفتاح تاني.
    // (230) blurSaved = القيمة المحفوظة زي ما هي (للتشخيص)، وblurScale =
    // القيمة الفعّالة اللي كل حاجة بتقراها.
    blurSaved = (double.tryParse(
                '${ref.watch(appProvider.select((d) => d.rest['blurScale'])) ?? ''}') ??
            1.0)
        .clamp(0.0, 2.0)
        .toDouble();
    blurScale = noBlur ? 0.0 : blurSaved;
    // (541) تلات حالات الزجاج من كارت القياس: كامل / أخف / بدون. الافتراضي
    // كامل، فأرقام 540 بتفضل زي ما هي بالحرف لو مينا مالمسش السويتش.
    // (544) سويتشات القياس
    noShadows =
        ref.watch(appProvider.select((d) => d.rest['perfNoShadows'])) == true;
    noGradients =
        ref.watch(appProvider.select((d) => d.rest['perfNoGradients'])) == true;
    noHomeContent =
        ref.watch(appProvider.select((d) => d.rest['perfNoContent'])) == true;
    glassLevel =
        (int.tryParse('${ref.watch(appProvider.select((d) => d.rest['glassLevel'])) ?? ''}') ?? 0)
            .clamp(0, 2);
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
        Locale('ar'), Locale('en'), Locale('fr'), Locale('es'), Locale('de'),
        Locale('it'), Locale('zh'), Locale('ja'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: mode,
      // (379) سطح Material بقى محايد زي آبل: #F2F2F7 فاتح و#000000 داكن،
      // بدل ‎#FEF7FF البنفسجي اللي كان جاي من بذرة Material 3.
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF2F2F7),
        canvasColor: const Color(0xFFF2F2F7),
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentPair(s)[0],
          brightness: Brightness.light,
        ).copyWith(surface: const Color(0xFFF2F2F7)), fontFamily: family, fontFamilyFallback: kAppFontFallback, splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent, hoverColor: Colors.transparent, textSelectionTheme: TextSelectionThemeData(cursorColor: accentPair(s)[0], selectionColor: accentPair(s)[0].withValues(alpha: .30), selectionHandleColor: accentPair(s)[0]), pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF000000),
        canvasColor: const Color(0xFF000000),
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentPair(s)[0],
          brightness: Brightness.dark,
        ).copyWith(surface: const Color(0xFF000000)), fontFamily: family, fontFamilyFallback: kAppFontFallback, splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent, hoverColor: Colors.transparent, textSelectionTheme: TextSelectionThemeData(cursorColor: accentPair(s)[0], selectionColor: accentPair(s)[0].withValues(alpha: .30), selectionHandleColor: accentPair(s)[0]), pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),),
      builder: (context, child) {
        final b = Theme.of(context).brightness;
        var key = s.theme;
        // مفيش مستويات أداء خلاص: تلقائي دايماً = زجاج
        if (key == 'auto') key = b == Brightness.dark ? 'glass' : 'glasslight';
        var pal = Pal.resolve(key, b);
        // (319) لون الكارت: بيتحفظ في rest كـ#RRGGBB. مفيش قيمة = الافتراضي.
        final cardHex = '${ref.watch(appProvider.select((d) => d.rest['cardTint'])) ?? ''}'.trim();
        if (cardHex.length == 7 || cardHex.length == 9) {
          pal = pal.withCard(hexColor(cardHex));
        }
        // (321) الحواف: رقم بالبكسل في rest. من غيره = الحافة القياسية.
        final cornerRaw =
            double.tryParse('${ref.watch(appProvider.select((d) => d.rest['cardCorner'])) ?? ''}');
        if (cornerRaw != null) {
          pal = pal.withCorner(cornerRaw.clamp(0, 28).toDouble());
        }
        displayLang = tr.lang;
        applyUserCats(ref.watch(appProvider.select((d) => d.rest['cats'])));
        // تكبير الخط: textScaler على الشجرة كلها. تكبير الواجهة: تصغير المقاس المنطقي
        // ومضاعفة devicePixelRatio بنفس النسبة فالشجرة كلها بتتكبّر كأنها صورة واحدة.
        final mq = MediaQuery.of(context);
        final textScaler = fontScale == 1.0
            ? mq.textScaler
            : TextScaler.linear(mq.textScaler.scale(1.0) * fontScale);
        final appTree = _KeyboardDragDismiss(
          child: _SheetBackdrop(
            pal: pal,
            child: Stack(
          fit: StackFit.passthrough,
          children: [
            AppScope(
              pal: pal,
              tr: tr,
              perf: noBlur ? Perf.low : Perf.high,
              acc: accentPair(s),
              // (490) الجذر بيعرّف الستايل كامل، مش merge بلون بس: أي سطح
              // بيترسم بره Material (زي شريط التراجع) كان بيورث ستايل خطأ
              // الفريمورك (أحمر ٤٨ monospace بتحتيه خط أصفر مزدوج)، والـmerge
              // كان بيغيّر اللون لوحده فالتحديد الأصفر كان بيفضل ظاهر.
              child: DefaultTextStyle(
                style: TextStyle(
                  color: pal.text,
                  fontFamily: family,
                  fontFamilyFallback: kAppFontFallback,
                  fontSize: Fs.body,
                  decoration: TextDecoration.none,
                  decorationColor: Colors.transparent,
                  decorationStyle: TextDecorationStyle.solid,
                ),
                child: ScrollConfiguration(
                    behavior: const IosScrollBehavior(),
                    child: SmsWatcher(
                        child: BackupWatcher(child: StatusOverlays(child: child!)))),
              ),
            ),
            // (412) شريط EdgeBack اتشال: آبل بتوفر سحب الرجوع التفاعلي جوه
            // الراوت نفسه (CupertinoRouteTransitionMixin.buildPageTransitions
            // بتحط _CupertinoBackGestureDetector)، وإحنا أصلاً على
            // CupertinoPageTransitionsBuilder في الثيم. الشريط بتاعنا كان
            // بيستنى 64px وبعدين يعمل pop — مش بيتبع الصباع. النسخة اللي
            // في الفريمورك بتتبع الصباع وتتقدر تتلغي في النص، وهي اللي
            // بيستخدمها iOS.
          ],
        )));
        // نفس الشجرة عند 100% وباقي المقاسات عشان تغيير الزوم ما يعيدش بناء الصفحات.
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
            // ليه OverflowBox مش SizedBox: الـ LayoutBuilder بيدي قيود TIGHT (مقاس
            // الشاشة بالظبط)، والـ SizedBox بيتجبّر عليها فالطفل كان بيترتّب على
            // مقاس الشاشة الكامل والـ Transform كان بيصغّر/يكبّر البيكسلز بس
            // (وده اللي باين في السكرينشوتس: شرايط سودا عند 86% وقصّ عند 110%).
            // RenderConstrainedOverflowBox بيبني للطفل قيوده الخاصة من min/max
            // اللي تحت — مش بيمرر قيود الأب — فالطفل فعلًا بيترتّب على w×h،
            // والـ OverflowBox نفسه بيفضل على مقاس الشاشة، وTransform.scale حوالين
            // الركن الشمال-فوق (فيزيائي) بيحوّل المنطقة w×h لـ (w×زوم)×(h×زوم) =
            // الشاشة بالظبط.
            // (189) الضغطات: RenderBox.hitTest بيرفض أي نقطة بره مقاس العنصر نفسه
            // قبل ما يوصّلها للطفل. الترتيب القديم (Transform بره) كان بيحوّل نقطة
            // الضغط لـ نقطة/زوم — أكبر من مقاس الـ OverflowBox نفسه عند زوم < 1 —
            // فالفحص كان بيرفضها وشرايط يمين وتحت الشاشة بتموت (زرار الرجوع
            // والدوك وأزرار السحب). RenderTransform بالذات ماعندوش الفحص ده
            // (بيعكس المصفوفة على طول)، فالترتيب الصح: OverflowBox بره (بيستقبل
            // النقطة الخام — دايمًا جوه مقاسه) وTransform جوه (بيعكسها لمدى w×h
            // اللي الطفل مترتب عليه). بكده الضغط صح في الاتجاهين: أقل وأكتر من 100%.
            return ClipRect(
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: w,
                maxWidth: w,
                minHeight: h,
                maxHeight: h,
                child: Transform.scale(
                  scale: uiZoom,
                  alignment: Alignment.topLeft,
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
              ),
            );
          },
        );
      },
      // (402) أي خطأ قاتل بيطلع طبقة فوق الشجرة بدل تطبيق بيختفي.
      home: FatalOverlay(
          child: LockGate(child: const OnboardingGate(child: Shell()))),
    );
  }
}

/// سكرول iOS على الاتنين: ارتداد بدل تأثير أندرويد، وبدون glow
///
/// (375) ده المكان الوحيد اللي بيتحدد فيه سلوك السكرول في التطبيق كله.
/// `AlwaysScrollable` أب للـ`Bouncing`: من غيره القايمة اللي مش مليانة
/// الشاشة مش بتتقفلش أصلًا (`shouldAcceptUserOffset` بيرجع false لما
/// maxScrollExtent = 0)، فمافيش شد ولا ارتداد زي iOS.
class IosScrollBehavior extends MaterialScrollBehavior {
  const IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
