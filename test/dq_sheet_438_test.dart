// (438) شيت «تعديل السؤال»: تعتيم ورا الشيت، ملزوق في القاع، صفوف بحقول
// وعناوين، ✕ جنب القيمة، مخرج من غير حفظ، والعملة مع المبلغ.
//   flutter test test/dq_sheet_438_test.dart
import 'dart:io';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/reminders_screen.dart';
import 'package:mycash/ui/stack_menu.dart';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
      rest: {
        'tourDone': true,
        'rem': {'on': true, 'daily': true, 'time': '21:00', 'due': true},
        'dailyQs': [
          {
            'id': 'dq1',
            'q': 'رحت القهوة النهارده؟',
            'cat': 'أكل',
            'amt': 50,
            'on': true,
            'lastDone': '',
          },
        ],
      },
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: const RemindersScreen(),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppData> open(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final dir = Directory.systemTemp.createTempSync('mycash-438t');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final d = _data();
    await t.pumpWidget(_app(d));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('رحت القهوة النهارده؟'));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    return d;
  }

  testWidgets('438 الشيت بيعتّم اللي وراه', (t) async {
    await open(t);
    final scrim = find.byKey(const Key('sheetScrim'));
    expect(scrim, findsOneWidget);
    final veil = t.widget<ColoredBox>(scrim);
    expect(veil.color.a, greaterThan(.1),
        reason: 'الصفحة ورا الشيت لازم تتعتم زي UIKit');
  });

  testWidgets('439 الشيت على ارتفاع محتواه وعايم بزوايا مدوّرة', (t) async {
    await open(t);
    final surface = t.getRect(find.byType(GlassSheetSurface).first);
    // عايم: فراغ صغير تحت الشيت زي شيتات iOS 26
    expect(surface.bottom, closeTo(852 - kSheetFloatInset, .5));
    // وارتفاعه على قد المحتوى: مش مليان الشاشة ومسيب ثلث فاضي
    expect(surface.height, lessThan(852 * .9));
    // آخر صف (حذف) جوه الشيت مش مقصوص تحته
    final del = t.getRect(find.text(const Tr('ar').t('delete')));
    expect(del.bottom, lessThanOrEqualTo(surface.bottom));
  });

  testWidgets('438 فيه إلغاء بيقفل من غير حفظ', (t) async {
    final d = await open(t);
    final before = d.rest['dailyQs'];
    await t.tap(find.text(const Tr('ar').t('cancel')));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('تعديل السؤال'), findsNothing);
    expect(d.rest['dailyQs'], before);
  });

  testWidgets('438 المبلغ معاه العملة، و✕ بيمسح حقله بس', (t) async {
    await open(t);
    // العملة جنب الرقم
    expect(find.text('ج.م'), findsOneWidget);
    // ✕ واحد لكل صف فيه نص
    final clears = find.byIcon(CupertinoIcons.xmark_circle_fill);
    expect(clears, findsNWidgets(2));

    await t.tap(clears.first);
    await t.pump(const Duration(milliseconds: 200));
    // الصف اللي فيه السؤال فضى، والتاني زي ما هو
    expect(find.byIcon(CupertinoIcons.xmark_circle_fill), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
  });

}
