// (437) التسجيل في الكومبوزر: ✓ بيملّي الفورم (مش بيحفظ)، ✕ بيرمي التسجيل،
// والنص بيفضل معروض لحد ما الفورم يتغيّر.
//   flutter test test/voice_composer_437_test.dart
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/voice_composer.dart';

const _said = 'صرفت 40 جنيه قهوة';

AppData _d() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [
        Wallet(id: 'w1', name: 'كاش', open: 4200),
        Wallet(id: 'w2', name: 'بنك', open: 900),
      ],
      rest: const {'tourDone': true},
    );

Widget _app(AppData d, Widget home) => ProviderScope(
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
        home: home,
      ),
    );

List<double> _levels() => [
      for (var i = 0; i < kVoiceSlots; i++) i < 3 || i > kVoiceSlots - 4 ? 0.0 : .5,
    ];

Finder _inComposer(IconData icon) => find.descendant(
    of: find.byType(VoiceComposer), matching: find.byIcon(icon));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    VoiceComposer.debugRec =
        (wave: _levels(), clock: '00:03.40', text: _said);
  });
  tearDown(() => VoiceComposer.debugRec = null);

  Future<void> pumpForm(WidgetTester t, {bool voice = true}) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_d(), AddScreen(voice: voice)));
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('437 أثناء التسجيل: ✕ والموجة و✓، والنص اللي بيتسمع فوقهم',
      (t) async {
    await pumpForm(t);
    expect(_inComposer(CupertinoIcons.xmark), findsOneWidget);
    expect(_inComposer(CupertinoIcons.checkmark), findsOneWidget);
    expect(find.text(_said), findsOneWidget);
  });

  testWidgets('437 ✓ بيملّي الفورم ومش بيسجل عملية', (t) async {
    final d = _d();
    await pumpForm(t);
    await t.tap(_inComposer(CupertinoIcons.checkmark));
    await t.pump(const Duration(milliseconds: 400));

    // المبلغ اللي اتسمع بقى في خانة المبلغ
    expect(find.text('40'), findsWidgets);
    // والحفظ لسه في إيده: مفيش عملية اتسجلت
    expect(d.tx, isEmpty);
    // والكلام اللي اتسمع فاضل معروض
    expect(find.text(_said), findsOneWidget);
    // والشريط رجع ساكن: مفيش ✓/✕
    expect(_inComposer(CupertinoIcons.checkmark), findsNothing);
  });

  testWidgets('437 ✕ بيرمي التسجيل والفورم ما بيتغيّرش', (t) async {
    await pumpForm(t);
    await t.tap(_inComposer(CupertinoIcons.xmark));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text(_said), findsNothing);
    expect(_inComposer(CupertinoIcons.xmark), findsNothing);
    // خانة المبلغ لسه على «0»
    expect(find.text('40'), findsNothing);
  });

  testWidgets('437 النص بيختفي أول ما الفورم يتغيّر', (t) async {
    await pumpForm(t);
    await t.tap(_inComposer(CupertinoIcons.checkmark));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text(_said), findsOneWidget);

    // لمسة على «+50» بتغيّر المبلغ: النص القديم بيتشال
    await t.tap(find.text('+50'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text(_said), findsNothing);
  });

  testWidgets('437 الفورم بيقف عند الشريط في التسجيل وبعد ✓', (t) async {
    await pumpForm(t);
    expect(
        t.getBottomLeft(find.byKey(const Key('addFormScroll'))).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byType(VoiceComposer)).dy),
        reason: 'أثناء التسجيل مفيش محتوى تحت الشريط');

    await t.tap(_inComposer(CupertinoIcons.checkmark));
    await t.pump(const Duration(milliseconds: 400));

    expect(
        t.getBottomLeft(find.byKey(const Key('addFormScroll'))).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byType(VoiceComposer)).dy),
        reason: 'بعد ✓ سطر النص ظهر، والفورم لازم يفضل فوقه');
  });

  testWidgets('437 الشريط بيكبر لما سطر النص يظهر', (t) async {
    VoiceComposer.debugRec = null; // ساكن
    Widget wrap(String? heard) => _app(
        _d(),
        Scaffold(
            body: Align(
          alignment: Alignment.bottomCenter,
          child: VoiceComposer(onDone: (_) {}, heard: heard),
        )));
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrap(null));
    await t.pump(const Duration(milliseconds: 300));
    final rest = t.getSize(find.byType(VoiceComposer)).height;
    await t.pumpWidget(wrap('قهوة ٤٠ جنيه'));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.getSize(find.byType(VoiceComposer)).height, greaterThan(rest),
        reason: 'سطر النص ظهر فوق الشريط');
  });

  testWidgets('437 اللي مالوش عملية: النص بيفضل والسبب مكتوب تحته', (t) async {
    VoiceComposer.debugRec =
        (wave: _levels(), clock: '00:01.00', text: 'النهاردة يوم جميل');
    await pumpForm(t);
    await t.tap(_inComposer(CupertinoIcons.checkmark));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('النهاردة يوم جميل'), findsOneWidget);
    expect(find.text(const Tr('ar').t('voice_not_entry')), findsOneWidget);
    expect(find.text('0'), findsWidgets);
  });
}
