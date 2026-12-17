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
import 'package:mycash/ui/today_card.dart';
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
            amt: 1234567.89,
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
  Future<void> gate(WidgetTester t, String name, Widget Function() make) async {
    final errs = await sweep(t, make(), scale: 1.3, zoom: 115);
    expect(errs, isEmpty,
        reason: 'overflow على «$name» عند خط ١٣٠٪ وزوم ١١٥٪: ${errs.join(' | ')}');
  }

  for (final s in screens) {
    testWidgets('خط ١٣٠٪ وزوم ١١٥٪: ${s[0]}', (t) async {
      await gate(t, s[0] as String, s[1] as Widget Function());
    });
  }


  // (379) كارت النهارده على المقاس العادي: نفس عرض الشاشة ناقص هوامش ١٦،
  // والارتفاع بقى ارتفاع الكارت الجديد مش نسبة موك الهيرو القديم.
  testWidgets('379 كارت النهارده على ١٠٠٪ بعرض المحتوى', (t) async {
    await sweep(t, HomeScreen(onGo: (_) {}), scale: 1.0, zoom: 100);
    final sz = t.getSize(find.byType(TodayCard));
    // ignore: avoid_print
    print('CARDSZ|${sz.width}x${sz.height}');
    expect(sz.width, closeTo(361, .6));
    expect(sz.height, greaterThan(120));
    expect(sz.height, lessThan(240));
  });

  // (378) أي Row فيه أكتر من Text ومفيش فيه Expanded/Flexible/Spacer:
  // بيسيب مساحة فاضية أقل من ٤px، يعني أي كلمة أطول بتكسره. التست بيمسك
  // الصفوف دي من المصدر بدل ما يستنى السويب يلاقيها.
  testWidgets('كل Row فيه أكتر من نص عنده سياسة فليكس', (t) async {
    final tight = <String>[];
    for (final s in screens) {
      await sweep(t, (s[1] as Widget Function())(), scale: 1.3, zoom: 115);
      final seen = <String>{};
      for (final row in t.widgetList<Row>(find.byType(Row))) {
        final texts = row.children.whereType<Text>().length;
        if (texts < 2) continue;
        final flexed = row.children.any((w) =>
            w is Expanded || w is Flexible || w is Spacer);
        if (flexed) continue;
        final box = t.renderObject<RenderBox>(find.byWidget(row));
        final max = box.constraints.maxWidth;
        if (!max.isFinite) continue;
        final slack = max - box.size.width;
        if (slack >= 4) continue;
        final label = row.children.whereType<Text>().map((e) => e.data).join(' + ');
        if (seen.add(label)) tight.add('${s[0]}: $label (فاضل ${slack.toStringAsFixed(1)}px)');
      }
    }
    // ignore: avoid_print
    for (final s in tight) {
      print('ROW|$s');
    }
    expect(tight, isEmpty, reason: 'صفوف نص من غير فليكس: ${tight.join(' | ')}');
  });
}
