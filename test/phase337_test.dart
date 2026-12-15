import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/security/screen_secure.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/settings_screen.dart';

// (337) منع لقطات الشاشة: كان ثابت في MainActivity من 269، وبقى مفتاح واحد في
// الإعدادات مقفول افتراضيًا. الاختبارات دي بتحرس الحاجتين اللي ممكن يكسروا
// المفتاح: القيمة الافتراضية، والرسالة اللي بتطلع على القناة.

AppData _data({Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: {'tourDone': true, ...rest},
    );

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: w!,
          ),
        ),
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    digitStyle = 'western';
    noAnim = false;
    glassShaderOk = false;
  });

  tearDown(() {
    ScreenSecure.resetForTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mycash/priv'), null);
  });

  test('337 the switch is off when nothing is saved', () {
    expect(ScreenSecure.of(const {}), isFalse);
    expect(ScreenSecure.of(const {'screenSecure': false}), isFalse);
    // نص مش bool مايتقريش كـ«شغال» بالغلط
    expect(ScreenSecure.of(const {'screenSecure': 'true'}), isFalse);
    expect(ScreenSecure.of(const {'screenSecure': true}), isTrue);
  });

  test('337 apply sends the value to the android side', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mycash/priv'), (c) async {
      calls.add(c);
      return c.arguments as bool?;
    });
    await ScreenSecure.apply(false);
    await ScreenSecure.apply(true);
    expect(calls.length, 2);
    expect(calls.first.method, 'secure');
    expect(calls.first.arguments, false);
    expect(calls.last.arguments, true);
  });

  test('337 the same value is not sent twice', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mycash/priv'), (c) async {
      calls.add(c);
      return c.arguments as bool?;
    });
    await ScreenSecure.apply(true);
    await ScreenSecure.apply(true);
    expect(calls.length, 1);
  });

  test('337 no android side is not an error', () async {
    // من غير mock خالص: القناة بترمي MissingPluginException ولازم تتوه
    await ScreenSecure.apply(true);
    await ScreenSecure.apply(false);
  });

  testWidgets('337 settings has one screenshot switch, off by default', (t) async {
    await t.pumpWidget(_app(_data(), const SettingsScreen()));
    await t.pump(const Duration(milliseconds: 300));

    final row = find.text('منع لقطات الشاشة');
    await t.scrollUntilVisible(row, 120,
        scrollable: find.byType(Scrollable).first);
    expect(row, findsOneWidget);

    // السويتش جوه نفس الصف، مش جوه النص: بنطلعه من الـRow اللي فيه الاسم.
    final sw = find.descendant(
        of: find.ancestor(of: row, matching: find.byType(Row)).first,
        matching: find.byType(IosSwitch));
    expect(sw, findsOneWidget);
    expect(t.widget<IosSwitch>(sw).value, isFalse);
  });

  testWidgets('337 tapping the switch saves it', (t) async {
    final d = _data();
    final c = ProviderContainer(overrides: [
      appProvider.overrideWith((ref) => AppNotifier(d)),
    ]);
    addTearDown(c.dispose);
    expect(ScreenSecure.of(c.read(appProvider).rest), isFalse);

    // (350) الضبط بقى ١٣ صف بدل ٢٥، فالصف بيبان من غير سكرول — بنكبّر
    // سطح الاختبار عشان الصف يبقى جوه الشاشة كامل والسويتش يتداس صح.
    t.view.physicalSize = const Size(420, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        builder: (ctx, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: w!,
          ),
        ),
        home: const SettingsScreen(),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));

    final row = find.text('منع لقطات الشاشة');
    await t.tap(find.descendant(
        of: find.ancestor(of: row, matching: find.byType(Row)).first,
        matching: find.byType(IosSwitch)));
    // الحفظ (Store.saveSoon 700ms) والتذكيرات (3s) بيسيبوا مؤقتات مفتوحة
    await t.pump(const Duration(seconds: 4));

    expect(c.read(appProvider).rest['screenSecure'], isTrue);
    expect(ScreenSecure.of(c.read(appProvider).rest), isTrue);
  });
}
