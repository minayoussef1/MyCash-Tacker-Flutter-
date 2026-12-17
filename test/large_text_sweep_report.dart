import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/about_screen.dart';
import 'package:mycash/ui/backup_hub_screen.dart';
import 'package:mycash/ui/backup_screen.dart';
import 'package:mycash/ui/cats_screen.dart';
import 'package:mycash/ui/crash_log_screen.dart';
import 'package:mycash/ui/debts_screen.dart';
import 'package:mycash/ui/drive_backup_screen.dart';
import 'package:mycash/ui/help_screen.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/legal_screen.dart';
import 'package:mycash/ui/notif_apps_screen.dart';
import 'package:mycash/ui/plan_screen.dart';
import 'package:mycash/ui/profile_screen.dart';
import 'package:mycash/ui/profiles_screen.dart';
import 'package:mycash/ui/reminders_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/salary_screen.dart';
import 'package:mycash/ui/settings_screen.dart';
import 'package:mycash/ui/sms_screen.dart';
import 'package:mycash/ui/sms_senders_screen.dart';
import 'package:mycash/ui/sms_unread_screen.dart';
import 'package:mycash/ui/voice_memory_screen.dart';
import 'package:mycash/ui/wallets_screen.dart';
import 'package:mycash/ui/log_screen.dart';

/// (377) مساحات الدوس: اللي اتصلّح بيتقاس هنا، واللي مستني قرار موثّق
/// بالرقم اللي بيتقاس، مش بالكلام.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final weight in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$weight.ttf').readAsBytesSync())));
    }
    await loader.load();
    loadedFonts.add('PingAR');
  });
  tearDownAll(() => loadedFonts.remove('PingAR'));
  const tr = Tr('ar');

  Future<void> pump(WidgetTester t, Widget screen,
      {double scale = 1.0, Size logical = const Size(393, 778),
      double z = 1.0}) async {
    t.view.devicePixelRatio = 3.0;
    t.view.physicalSize = logical * 3;
    t.view.viewPadding = FakeViewPadding(top: 132 / z, bottom: 102 / z);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    const record = MethodChannel('com.llfbandit.record/messages');
    final dir = Directory.systemTemp.createTempSync('mycash-377');
    File('${dir.path}/legal.json').writeAsStringSync('{"v":"$legalVersion"}');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    messenger.setMockMethodCallHandler(record, (_) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(record, null);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final d = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [
        Tx(
            id: 't1',
            type: 'expense',
            cat: 'أكل ومشروبات',
            amt: 12450.75,
            date: '2026-12-01',
            w: 'cash',
            note: 'عشاء عائلي في مطعم النيل الأزرق بالمعادي مع الأصدقاء',
            payee: 'مطعم النيل الأزرق',
            t: 1),
        Tx(
            id: 't2',
            type: 'income',
            cat: 'راتب',
            amt: 48200,
            date: '2026-12-02',
            w: 'bank',
            note: 'راتب شهر ديسمبر',
            payee: 'شركة المقاولات المصرية',
            t: 2),
        Tx(
            id: 't3',
            type: 'expense',
            cat: 'مواصلات',
            amt: 320,
            date: '2026-12-03',
            w: 'cash',
            t: 3),
      ],
      wallets: const [
        Wallet(id: 'cash', name: 'الكاش معايا', open: 12500),
        Wallet(id: 'bank', name: 'حساب البنك الأهلي', open: 96240.5),
      ],
      rest: {'tourDone': true, 'noAnim': true, 'noBlur': true, 'font': 'PingAR'},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.light,
          useMaterial3: true,
          fontFamily: 'PingAR',
          fontFamilyFallback: kMockFontFallback,
          splashFactory: NoSplash.splashFactory,
        ),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
              textScaler: TextScaler.linear(scale), size: logical),
          child: Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: tr,
            perf: Perf.high,
            acc: const [Color(0xFF306B60), Color(0xFF25574E)],
            child: w!,
          ),
        )),
        home: screen,
      ),
    ));
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<List<String>> sweep(WidgetTester t, Widget screen,
      {required double scale, required double zoom}) async {
    final z = zoom / 100.0;
    final logical = Size(393 / z, 778 / z);
    final caught = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = caught.add;
    addTearDown(() => FlutterError.onError = prev);
    await pump(t, Material(color: const Color(0xFFFFFFFF), child: screen),
        scale: scale, logical: logical, z: z);
    final errs = <String>[];
    for (final d in caught) {
      final buf = StringBuffer(d.exceptionAsString());
      final info = d.informationCollector?.call();
      if (info != null) {
        for (final n in info) {
          buf.write('\n@@ ' + n.toStringDeep());
        }
      }
      errs.add(buf.toString());
    }
    for (var k = 0; k < 40; k++) {
      if (t.takeException() == null) break;
    }
    return errs;
  }

  void report(String name, double scale, double zoom, List<String> errs) {
    if (errs.isEmpty) {
      // ignore: avoid_print
      print('OK|$name|$scale|$zoom');
      return;
    }
    // ignore: avoid_print
    print('RAW|$name|${errs.first}'.replaceAll('\n', ' ~ '));
    for (final e in errs) {
      final m = RegExp(r'overflowed by ([0-9.]+) pixels on the (\w+)')
          .firstMatch(e);
      var cause = '';
      final ci = e.indexOf('creator: ');
      if (ci >= 0) {
        final rest = e.substring(ci + 9);
        final nl = rest.indexOf('\n');
        cause = (nl > 0 ? rest.substring(0, nl) : rest).trim();
      }
      if (cause.isEmpty) {
        final c = RegExp(r'error-causing widget was:?\s*\n?\s*([^\n]{0,80})')
            .firstMatch(e);
        cause = (c?.group(1) ?? '').trim();
      }
      if (cause.isEmpty) {
        final first = e.split('\n').first.trim();
        cause = first.length > 70 ? first.substring(0, 70) : first;
      }
      if (cause.length > 400) cause = cause.substring(0, 400);
      final f = RegExp(r'[a-z_]+_screen\.dart:[0-9]+|[a-z_]+_screens\.dart:[0-9]+|[a-z_]+\.dart:[0-9]+')
          .firstMatch(e);
      // ignore: avoid_print
      print('OVF|$name|$scale|$zoom|${m?.group(1) ?? '?'}|'
          '${m?.group(2) ?? '?'}|${f?.group(0) ?? '-'}|$cause');
    }
  }

  testWidgets('fontprobe', (t) async {
    t.view.devicePixelRatio = 3.0;
    t.view.physicalSize = const Size(393, 778) * 3;
    addTearDown(t.view.reset);
    for (final fam in ['PingAR', 'Cairo', null]) {
      await t.pumpWidget(Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Text('الدخل 12,450.75 ج.م',
              style: TextStyle(fontSize: 20, fontFamily: fam)),
        ),
      ));
      final sz = t.getSize(find.byType(Text));
      // ignore: avoid_print
      print('FONT|$fam|${sz.width.toStringAsFixed(1)}x${sz.height.toStringAsFixed(1)}');
    }
  });

  final screens = <List<Object>>[
    ['home', () => HomeScreen(onGo: (_) {})],
    ['log', () => const LogScreen()],
    ['reports', () => ReportsScreen(onGo: (_) {})],
    ['wallets', () => const WalletsScreen()],
    ['plan', () => const PlanScreen()],
    ['settings', () => const SettingsScreen()],
    ['appearance', () => const AppearanceScreen()],
    ['colors', () => const ColorsScreen()],
    ['backup_hub', () => const BackupHubScreen()],
    ['backup', () => const BackupScreen()],
    ['cats', () => const CatsScreen()],
    ['crash_log', () => const CrashLogScreen()],
    ['debts', () => const DebtsScreen()],
    ['drive', () => const DriveBackupScreen()],
    ['help', () => const HelpScreen()],
    ['legal', () => const LegalScreen(privacy: true)],
    ['notif_apps', () => const NotifAppsScreen()],
    ['profile', () => const ProfileSettingsScreen()],
    ['profiles', () => const ProfilesScreen()],
    ['reminders', () => const RemindersScreen()],
    ['salary', () => const SalaryScreen()],
    ['sms', () => const BankSmsScreen()],
    ['sms_senders', () => const SmsSendersScreen()],
    ['sms_unread', () => const SmsUnreadScreen()],
    ['voice_memory', () => const VoiceMemoryScreen()],
    ['about', () => const AboutScreen()],
    ['adv_colors', () => const AdvancedColorsScreen()],
    ['card_colour', () => const CardColourScreen()],
    ['transfer', () => const TransferScreen()],
    ['notif_data', () => const NotifDataScreen()],
  ];

  const cfgs = <List<double>>[
    [1.0, 100],
    [1.3, 100],
    [2.0, 100],
    [1.0, 115],
    [1.0, 130],
    [2.0, 130],
    [1.3, 115],
    [1.3, 130],
    [2.0, 115],
  ];

  for (final s in screens) {
    for (final cfg in cfgs) {
      testWidgets('sweep ${s[0]} t${cfg[0]} z${cfg[1]}', (t) async {
        final errs = await sweep(t, (s[1] as Widget Function())(),
            scale: cfg[0], zoom: cfg[1]);
        report(s[0] as String, cfg[0], cfg[1], errs);
      });
    }
  }
}

