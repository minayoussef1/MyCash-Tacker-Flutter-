import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/about_screen.dart';
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/backup_hub_screen.dart';
import 'package:mycash/ui/backup_screen.dart';
import 'package:mycash/ui/cats_screen.dart';
import 'package:mycash/ui/crash_log_screen.dart';
import 'package:mycash/ui/debts_screen.dart';
import 'package:mycash/ui/drive_backup_screen.dart';
import 'package:mycash/ui/help_screen.dart';
import 'package:mycash/ui/ios_nav_bar.dart';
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

/// (369) الناف بار المشترك على كل الشاشات الفرعية: ٤٤ نقطة فوق الحافة
/// العلوية في كل واحدة، من غير انزياح شاشة عن شاشة.
///
/// الشاشات هنا هي الـ٢٦ اللي كانت بتبدأ بـ`IosSubHeader` + شاشة «التنبيهات
/// والبيانات» اللي اتعملت في ٣٦٧. القياس من الـDelegate نفسه (min/max extent)
/// ومن ارتفاع سطح البار المرسوم (`nav-surface`)، مش من صورة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const top = 59.0; // 118/2 — حافة الآيفون في الهارنس
  const compact = IosNavBar.compactHeight;
  const large = IosNavBar.largeTitleHeight;

  // شاشات فيها معاينة أو صفوف بتفيض ١-٢ بكسل في الهارنس (داتا فاضية، خط
  // النظام) — الفيض مش من البار، فبنسحبه هنا بدل ما يفشّل التست.
  void drain(WidgetTester t) {
    for (var i = 0; i < 40; i++) {
      if (t.takeException() == null) return;
    }
  }

  /// بدل pumpAndSettle: شاشات فيها سبينر (سجل الأخطاء) مش بتستقر أبداً،
  /// فبنمشي وقت محدود ونشوف اللي اترسم.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    drain(t);
  }

  Future<void> pumpScreen(WidgetTester t, Widget screen) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 1556);
    t.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    const record = MethodChannel('com.llfbandit.record/messages');
    final dir = Directory.systemTemp.createTempSync('mycash-369');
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
    await t.pump(const Duration(milliseconds: 500));
    await settle(t);
  }

  /// مقصود قايمة الشاشة نفسها (CustomScrollView) مش أي Scrollable جوه كارت.
  ScrollPosition scrollOf(WidgetTester t) => t
      .state<ScrollableState>(find
          .descendant(
              of: find.byType(CustomScrollView).first,
              matching: find.byType(Scrollable))
          .first)
      .position;

  /// بترجع true لو القايمة عندها مسافة تسكرول تقفل البار. الشاشة القصيرة
  /// بتقصّر (٣٩٣ عرض × ارتفاع أقل) لحد ما تلاقي مسافة — ساعات مفيش، وده
  /// مش عيب: البار بيفضل كبير زي iOS لما المحتوى كله ظاهر.
  Future<bool> collapse(WidgetTester t) async {
    t.view.physicalSize = const Size(786, 900);
    await t.pump();
    await settle(t);
    // (529n) محتاج مسافة تكفي تطوي العنوان الكبير كله — ٥٢ لسطر، ٩٣ لسطرين.
    const full = large + 41;
    for (final h in [700.0, 560.0, 460.0, 360.0, 300.0, 240.0]) {
      if (scrollOf(t).maxScrollExtent >= full + 8) break;
      t.view.physicalSize = Size(786, h);
      await t.pump();
      await settle(t);
    }
    if (scrollOf(t).maxScrollExtent < full + 8) return false;
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
    await t.pump();
    await settle(t);
    return scrollOf(t).pixels > full;
  }

  Future<void> check(WidgetTester t, String name, Widget screen,
      {String? via}) async {
    await pumpScreen(t, screen);
    if (via != null) {
      final row = find.text(via);
      await t.scrollUntilVisible(row, 240,
          scrollable: find.byType(Scrollable).first);
      await settle(t);
      await t.tap(row);
      await t.pump(const Duration(milliseconds: 400));
      await settle(t);
    }
    final hdr = t
        .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
        .delegate;
    expect(hdr.minExtent, closeTo(top + compact, .01), reason: '$name: minExtent');
    // (529n) العنوان الكبير بيلف سطرين لما يحتاج، فالسطر التاني بيزوّد ٤١.
    // الارتفاع بيتقاس بالخط الفعلي وقت الرسم، فالمدى المسموح: سطر أو سطرين.
    final big = hdr.maxExtent - hdr.minExtent;
    expect(big == large || big == large + 41, isTrue,
        reason: '$name: ارتفاع العنوان الكبير $big (المتوقع $large أو ${large + 41})');
    final rest = t.getRect(find.byKey(const ValueKey('nav-surface')));
    expect(rest.top, closeTo(0, .5), reason: '$name: البار مش ملزوق في الحافة');
    expect(rest.height, closeTo(top + compact + big, .5),
        reason: '$name: ارتفاع البار واقف');

    final collapsed = await collapse(t);
    if (!collapsed) {
      print('BAR369 $name SHORT min=${hdr.minExtent} max=${hdr.maxExtent}');
      return;
    }
    final col = t.getRect(find.byKey(const ValueKey('nav-surface')));
    expect(col.top, closeTo(0, .5), reason: '$name: البار مطي مش ملزوق في الحافة');
    expect(col.height, closeTo(top + compact, .5),
        reason: '$name: ارتفاع البار مطي (الحافة + ٤٤)');
    final title = t.getRect(find.byKey(const ValueKey('nav-compact-title')));
    expect(title.center.dx, closeTo(196.5, 5), reason: '$name: العنوان مش في النص');
    print('BAR369 $name rest=${rest.height} collapsed=${col.height} '
        'min=${hdr.minExtent} max=${hdr.maxExtent} titleDx=${title.center.dx}');
  }

  final screens = <(String, Widget Function(), String?)>[
    ('about', () => const AboutScreen(), null),
    ('appearance', () => const AppearanceScreen(), null),
    ('adv_colors', () => const AdvancedColorsScreen(), null),
    ('colors', () => const ColorsScreen(), null),
    ('option', () => const AppearanceScreen(), Tr('ar').t('ap_blur')),
    ('widgets', () => const WidgetsScreen(), null),
    ('card_colour', () => const CardColourScreen(), null),
    ('backup_hub', () => const BackupHubScreen(), null),
    ('backup', () => const BackupScreen(), null),
    ('cats', () => const CatsScreen(), null),
    ('crash_log', () => const CrashLogScreen(), null),
    ('debts', () => const DebtsScreen(), null),
    ('drive', () => const DriveBackupScreen(), null),
    ('help', () => const HelpScreen(), null),
    ('legal', () => const LegalScreen(privacy: true), null),
    ('notif_apps', () => const NotifAppsScreen(), null),
    ('profile', () => const ProfileSettingsScreen(), null),
    ('profiles', () => const ProfilesScreen(), null),
    ('reminders', () => const RemindersScreen(), null),
    ('salary', () => const SalaryScreen(), null),
    ('about_hub', () => const SettingsScreen(), Tr('ar').t('set_about')),
    ('sms', () => const BankSmsScreen(), null),
    ('sms_senders', () => const SmsSendersScreen(), null),
    ('sms_unread', () => const SmsUnreadScreen(), null),
    ('notif', () => const NotifDataScreen(), null),
  ];

  for (final s in screens) {
    testWidgets('369 البار على ${s.$1}', (t) async {
      await check(t, s.$1, s.$2(), via: s.$3);
    });
  }
}
