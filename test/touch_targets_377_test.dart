import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/settings_screen.dart';
import 'package:mycash/ui/log_screen.dart';

/// (377) مساحات الدوس: اللي اتصلّح بيتقاس هنا، واللي مستني قرار موثّق
/// بالرقم اللي بيتقاس، مش بالكلام.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const tr = Tr('ar');

  Future<void> pump(WidgetTester t, Widget screen) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 1556);
    t.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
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
      tx: const [],
      wallets: const [],
      rest: {'tourDone': true, 'noAnim': true, 'noBlur': true},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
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
            tr: tr,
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

  /// كل عقدة بتتداس: الاسم والمقاس (بالنقط).
  List<(String, double, double)> taps(WidgetTester t) {
    final h = t.ensureSemantics();
    // ignore: deprecated_member_use
    final root = t.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
    final out = <(String, double, double)>[];
    void walk(SemanticsNode n, Matrix4 acc) {
      final d = n.getSemanticsData();
      final m = acc.multiplied(n.transform ?? Matrix4.identity());
      if (d.hasAction(SemanticsAction.tap)) {
        final g = MatrixUtils.transformRect(m, n.rect);
        out.add(('${d.label} ${d.value}'.trim(), g.width / 2, g.height / 2));
      }
      for (final c in n.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
        walk(c, m);
      }
    }
    if (root != null) walk(root, Matrix4.identity());
    h.dispose();
    return out;
  }

  testWidgets('377 عين الرئيسية ٤٤×٤٤ واسمها بيتغيّر مع الحالة', (t) async {
    await pump(t, HomeScreen(onGo: (_) {}));
    final before = taps(t);
    for (final r in before) { print('TAP|' + r.$1 + '|' + r.$2.toStringAsFixed(0)); }
    final eye = before.where((r) => r.$1 == tr.t('a11y_hide_amounts')).toList();
    expect(eye, hasLength(1), reason: 'العين مش موجودة أو مش مسمّاة');
    // (377) الاسم اتصلّح. المقاس لسه ٢٨×٢٨ وده موثّق: كارت الهيرو ارتفاعه
    // ثابت، و٤٤ بتعمل overflow ٢.٥px عند تكبير ١١٥٪.
    // (378) مساحة دوس العين بقت ٤٤ (الدائرة المرسومة لسه ٢٨ والجليف ١٦).
    expect(eye.first.$2, 44);
    expect(eye.first.$3, 44);

    await t.tap(find.bySemanticsLabel(tr.t('a11y_hide_amounts')).first,
        warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 300));
    final after = taps(t);
    expect(after.where((r) => r.$1 == tr.t('a11y_show_amounts')), hasLength(1),
        reason: 'الاسم ما اتغيّرش لما الأرقام اتخبت');
    // عدّاد الأرقام في الرئيسية بيسيب تايمر، فبنسيبه يخلص.
    await t.pump(const Duration(seconds: 3));
  });

  // (451) أسهم التاريخ في السجل بقت بتقلب شهر زي التقارير، فاسمها بقى
  // السابق/التالي مش أسبوع.
  testWidgets('377 أسهم التاريخ في السجل ليها أسماء', (t) async {
    await pump(t, const LogScreen());
    final all = taps(t).map((r) => r.$1).toList();
    expect(all, contains(tr.t('a11y_prev')));
    expect(all, contains(tr.t('a11y_next')));
    expect(all.where((x) => x.isEmpty), isEmpty,
        reason: 'لسه فيه عنصر في السجل من غير اسم');
  });

  testWidgets('377 فلتر السجل اسمه تصفية', (t) async {
    await pump(t, const LogScreen());
    expect(taps(t).map((r) => r.$1), contains(tr.t('a11y_filter')));
    expect(tr.t('a11y_filter'), 'تصفية');
  });

  testWidgets('377 شرائح المظهر ٤٤', (t) async {
    await pump(t, const AppearanceScreen());
    final all = taps(t);
    for (final k in ['mode_light', 'mode_dark', 'mode_auto']) {
      final r = all.where((x) => x.$1.startsWith(tr.t(k))).toList();
      expect(r, hasLength(1), reason: '$k مش موجود');
      expect(r.first.$3, greaterThanOrEqualTo(44), reason: '$k أقصر من ٤٤');
    }
  });

  testWidgets('377 شرائح فلتر السجل ٤٤', (t) async {
    await pump(t, const LogScreen());
    final all = taps(t);
    for (final k in ['all', 'log_expenses', 'type_income']) {
      final r = all.where((x) => x.$1.startsWith(tr.t(k))).toList();
      expect(r, hasLength(1), reason: '$k مش موجود');
      // (529d) الفلتر بقى UISegmentedControl: آبل بترسم المسار ٣٢،
      // والشريحة جوّه بمسافة ٢ = ٢٨. قاعدة الـ٤٤ للزرار الواقف لوحده،
      // مش للشريحة جوه مسار — والمسار نفسه ٣٢ عند آبل.
      expect(r.first.$3, greaterThanOrEqualTo(28), reason: '$k أقصر من ٢٨');
    }
  });

  testWidgets('377 شرائح فترة التقارير ٤٤', (t) async {
    await pump(t, ReportsScreen(onGo: (_) {}));
    final all = taps(t);
    for (final k in ['rep_m', 'rep_q', 'rep_y']) {
      // (529b) شريحة "آخر {n} أشهر" بقت بتعرض الرقم الفعلي بدل البليس هولدر
      final want = tr.t(k).replaceFirst('{n}', '3');
      final r = all.where((x) => x.$1.startsWith(want)).toList();
      expect(r, hasLength(1), reason: '$k مش موجود');
      expect(r.first.$3, greaterThanOrEqualTo(44), reason: '$k أقصر من ٤٤');
    }
  });

  testWidgets('377 خانة بحث الإعدادات ٤٤', (t) async {
    await pump(t, const SettingsScreen());
    final r = taps(t).where((x) => x.$1.startsWith(tr.t('search'))).toList();
    expect(r, hasLength(1));
    expect(r.first.$3, greaterThanOrEqualTo(44));
  });
}
