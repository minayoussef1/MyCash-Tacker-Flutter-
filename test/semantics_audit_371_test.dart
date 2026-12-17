import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/about_screen.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/plan_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/wallets_screen.dart';
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/backup_hub_screen.dart';
import 'package:mycash/ui/backup_screen.dart';
import 'package:mycash/ui/cats_screen.dart';
import 'package:mycash/ui/crash_log_screen.dart';
import 'package:mycash/ui/debts_screen.dart';
import 'package:mycash/ui/drive_backup_screen.dart';
import 'package:mycash/ui/help_screen.dart';
import 'package:mycash/ui/legal_screen.dart';
import 'package:mycash/ui/notif_apps_screen.dart';
import 'package:mycash/ui/profile_screen.dart';
import 'package:mycash/ui/profiles_screen.dart';
import 'package:mycash/ui/reminders_screen.dart';
import 'package:mycash/ui/salary_screen.dart';
import 'package:mycash/ui/settings_screen.dart';
import 'package:mycash/ui/sms_screen.dart';
import 'package:mycash/ui/sms_senders_screen.dart';
import 'package:mycash/ui/sms_unread_screen.dart';
import 'package:mycash/ui/voice_memory_screen.dart';

/// (371) جرد الوصولية: بيمشي شجرة الـSemantics لكل شاشة ويطلّع كل عنصر
/// بيتداس عليه ومفيش له اسم. ده الجرد اللي بيتصلّح عليه، مش رأي.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpScreen(WidgetTester t, Widget screen) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 1556);
    t.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    const record = MethodChannel('com.llfbandit.record/messages');
    final dir = Directory.systemTemp.createTempSync('mycash-371');
    File('${dir.path}/legal.json').writeAsStringSync('{"v":"$legalVersion"}');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    messenger.setMockMethodCallHandler(record, (_) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(record, null);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final d = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: {'tourDone': true, 'noAnim': true, 'noBlur': true},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        // (374) مطابقة التطبيق: main.dart بيعمل MaterialApp(locale: ar)، واتجاه
        // شجرة الوصول بيتحدد من جوه الـMaterialApp. من غيره الهارنس كان بيقيس
        // اتجاه LTR فالـWrap كان بيتقرا من الشمال لليمين — وده كان أصل «ترتيب
        // ١٦» في card_colour، مش الجريد.
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF306B60), Color(0xFF25574E)],
            child: w!,
          ),
        ),
        home: screen,
      ),
    ));
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    for (var i = 0; i < 40; i++) {
      if (t.takeException() == null) break;
    }
  }

  final screens = <(String, Widget Function())>[
    // (377) الخمس تابات كانت برّه الجرد خالص: الجرد كان بيغطي ٢٦ شاشة
    // فرعية بس، و«١٦٠ عنصر كلهم باسم» كانت حقيقية على الفرعيات بس.
    ('tab_home', () => HomeScreen(onGo: (_) {})),
    ('tab_log', () => const LogScreen()),
    ('tab_reports', () => ReportsScreen(onGo: (_) {})),
    ('tab_wallets', () => const WalletsScreen()),
    ('tab_plan', () => const PlanScreen()),
    ('about', () => const AboutScreen()),
    ('appearance', () => const AppearanceScreen()),
    ('adv_colors', () => const AdvancedColorsScreen()),
    ('colors', () => const ColorsScreen()),
    ('widgets', () => const WidgetsScreen()),
    ('card_colour', () => const CardColourScreen()),
    ('backup_hub', () => const BackupHubScreen()),
    ('backup', () => const BackupScreen()),
    ('transfer', () => const TransferScreen()),
    ('cats', () => const CatsScreen()),
    ('crash_log', () => const CrashLogScreen()),
    ('debts', () => const DebtsScreen()),
    ('drive', () => const DriveBackupScreen()),
    ('help', () => const HelpScreen()),
    ('legal', () => const LegalScreen(privacy: true)),
    ('notif_apps', () => const NotifAppsScreen()),
    ('profile', () => const ProfileSettingsScreen()),
    ('profiles', () => const ProfilesScreen()),
    ('reminders', () => const RemindersScreen()),
    ('salary', () => const SalaryScreen()),
    ('about_hub', () => const SettingsScreen()),
    ('sms', () => const BankSmsScreen()),
    ('sms_senders', () => const SmsSendersScreen()),
    ('sms_unread', () => const SmsUnreadScreen()),
    ('voice_memory', () => const VoiceMemoryScreen()),
    ('notif', () => const NotifDataScreen()),
  ];

  for (final s in screens) {
    testWidgets('جرد ${s.$1}', (t) async {
      final handle = t.ensureSemantics();
      await pumpScreen(t, s.$2());
      // ignore: deprecated_member_use
      final root = t.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
      expect(root, isNotNull, reason: '${s.$1}: مفيش شجرة Semantics');
      var taps = 0;
      var named = 0;
      final missing = <String>[];
      final detail = <String>[];
      final headings = <String>[];
      void walk(SemanticsNode n) {
        final d = n.getSemanticsData();
        final tap = d.hasAction(SemanticsAction.tap);
        if (tap) {
          taps++;
          final name = '${d.label} ${d.value}'.trim();
          if (name.isEmpty) {
            final r = n.rect;
            missing.add('${r.width.toInt()}x${r.height.toInt()}');
            // (372) تفصيل: مين الأب، وفي أطفال بيتقراوا إيه
            final parent = n.parent;
            final pl = parent?.getSemanticsData().label ?? '';
            final kids = <String>[];
            n.visitChildren((c) {
              final cd = c.getSemanticsData();
              final l = '${cd.label}${cd.value}'.trim();
              if (l.isNotEmpty) kids.add(l);
              return true;
            });
            final g = MatrixUtils.transformRect(n.transform ?? Matrix4.identity(), r);
            // (373) مين الودجت فعلاً: بنضرب hit test في مركز العقدة وبنمشي
            // فوق من الـRenderObject للـElement، فبنعرف الودجت مش بس العقدة.
            var who = '?';
            try {
              final hit = t.hitTestOnBinding(g.center);
              for (final e in hit.path) {
                final tgt = e.target;
                if (tgt is! RenderObject) continue;
                final c = tgt.debugCreator;
                if (c is DebugCreator) {
                  final names = <String>[c.element.widget.runtimeType.toString()];
                  c.element.visitAncestorElements((anc) {
                    names.add(anc.widget.runtimeType.toString());
                    return names.length < 6;
                  });
                  who = names.join(' < ');
                  break;
                }
              }
            } catch (_) {}
            detail.add('WIDGET[$who] @${g.left.toInt()},${g.top.toInt()} ${r.width.toInt()}x${r.height.toInt()} '
                'kind=${n.getSemanticsData().flagsCollection.isButton ? "button" : "-"} '
                'parent="${pl.length > 40 ? pl.substring(0, 40) : pl}" '
                'kids=${kids.join(" | ")}');
          } else {
            named++;
          }
        }
        // ignore: deprecated_member_use
        if (d.hasFlag(SemanticsFlag.isHeader)) headings.add(d.label);
        n.visitChildren((c) {
          walk(c);
          return true;
        });
      }

      walk(root!);

      // (372) ترتيب التركيز: العقد اللي بتتداس بترتيب الشجرة مقابل ترتيب
      // الرسم (من فوق لتحت، وفي العربي من اليمين للشمال).
      final tapsRects = <(double, double)>[];
      final labels = <String>[];
      final invisible = <String>[];
      void collect(SemanticsNode n, Matrix4 acc) {
        final d = n.getSemanticsData();
        final m = acc.multiplied(n.transform ?? Matrix4.identity());
        if (d.hasAction(SemanticsAction.tap)) {
          final g = MatrixUtils.transformRect(m, n.rect);
          tapsRects.add((g.top, g.left));
          labels.add(d.label);
          if (g.height < 2 || g.width < 2) {
            invisible.add('${g.width.toInt()}x${g.height.toInt()} '
                '@${g.left.toInt()},${g.top.toInt()} "${d.label}"');
          }
        }
        // (373) ترتيب قارئ الشاشة هو traversalOrder، مش ترتيب الأطفال الخام.
        for (final c in n.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
          collect(c, m);
        }
      }

      collect(root, Matrix4.identity());
      final sorted = [...tapsRects]
        ..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : b.$2.compareTo(a.$2));
      var inversions = 0;
      for (var i = 0; i < tapsRects.length; i++) {
        if (tapsRects[i] != sorted[i]) inversions++;
      }
      final detectors = t
          .widgetList<GestureDetector>(find.byType(GestureDetector))
          .where((g) => g.onTap != null)
          .length;
      // (373) مكان زرار الرجوع في الترتيب: لازم أول محطة.
      var backPos = -1;
      for (var i = 0; i < labels.length; i++) {
        if (labels[i] == Tr('ar').t('back')) {
          backPos = i;
          break;
        }
      }
      print('A11Y ${s.$1} taps=$taps named=$named unnamed=${missing.length} '
          'headings=${headings.length} order=$inversions '
          'invisible=${invisible.length} detectors=$detectors '
          'back=$backPos/$taps');
      for (final m in invisible) {
        print('A11Y-INVIS ${s.$1} $m');
      }
      for (final m in detail) {
        print('A11Y-MISS ${s.$1} $m');
      }
      handle.dispose();
    });
  }
}
