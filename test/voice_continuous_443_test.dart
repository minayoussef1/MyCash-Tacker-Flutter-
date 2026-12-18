// (443) المايك ما بيستعجلش: الجلسة بتفضل مفتوحة لحد ✓.
// المحرك بيقفل بعد أول نتيجة نهائية أو بعد سكوت، فالجلسة بتفتحه تاني
// وبتجمّع اللي اتسمع، والشريط بيفضل في شكل التسجيل.
//   flutter test test/voice_continuous_443_test.dart
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/voice_composer.dart';

AppData _d() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
      rest: const {'tourDone': true},
    );

Widget _app(Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(_d()))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(_d().settings),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: Scaffold(body: Center(child: home)),
      ),
    );

/// محرك مزيف: بيسجّل كل نداء، والاختبار بيقلّد اللي المنصة بتبعته.
class FakeEngine implements VoiceEngine {
  int listens = 0;
  int stops = 0;
  int cancels = 0;
  bool initOk = true;

  void Function(String, bool)? _res;
  void Function(double)? _lvl;
  void Function(String)? _err;
  void Function(String)? _status;

  @override
  Future<bool> init({
    required void Function(String code) onError,
    required void Function(String status) onStatus,
  }) async {
    _err = onError;
    _status = onStatus;
    return initOk;
  }

  @override
  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    required void Function(double level) onLevel,
    required String localeId,
  }) async {
    listens++;
    _res = onResult;
    _lvl = onLevel;
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> cancel() async {
    cancels++;
  }

  void say(String s, {bool isFinal = false}) => _res?.call(s, isFinal);
  void level(double v) => _lvl?.call(v);
  void status(String s) => _status?.call(s);
  void error(String s) => _err?.call(s);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeEngine fake;
  late List<String> done;
  late int cancelled;

  setUp(() {
    fake = FakeEngine();
    done = <String>[];
    cancelled = 0;
  });

  Future<void> pumpComposer(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(VoiceComposer(
      autoStart: true,
      engine: fake,
      onDone: done.add,
      onCancel: () => cancelled++,
    )));
    // البداية بتحصل في post-frame.
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
  }

  /// نهاية الاختبار: الشجرة بتتشال فالتايمرات بتتقفل.
  Future<void> unmount(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump();
  }

  Finder inComposer(IconData i) => find.descendant(
      of: find.byType(VoiceComposer), matching: find.byIcon(i));

  testWidgets('443 أول نتيجة نهائية مش بتقفل الجلسة: المحرك بيتفتح تاني',
      (t) async {
    await pumpComposer(t);
    expect(fake.listens, 1);

    fake.say('اشتريت بـ70 جنيه أكل', isFinal: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));

    expect(fake.listens, 2, reason: 'الجلسة لازم تفتح المحرك تاني');
    expect(find.textContaining('70'), findsOneWidget);
    expect(inComposer(CupertinoIcons.checkmark), findsOneWidget);
    await unmount(t);
  });

  testWidgets('443 سكوت المنصة (done) بيفتح المحرك تاني', (t) async {
    await pumpComposer(t);
    fake.status('done');
    await t.pump(const Duration(milliseconds: 200));
    expect(fake.listens, 2);
    await unmount(t);
  });

  testWidgets('443 سكوت بدون كلام (error_no_match) مش عطل', (t) async {
    await pumpComposer(t);
    fake.error('error_no_match');
    await t.pump(const Duration(milliseconds: 400));
    expect(fake.listens, 2);
    expect(inComposer(CupertinoIcons.checkmark), findsOneWidget,
        reason: 'الشريط بيفضل في شكل التسجيل');
    expect(inComposer(CupertinoIcons.xmark), findsOneWidget);
    await unmount(t);
  });

  testWidgets('443 عطل حقيقي بيوقف: مفيش إعادة فتح', (t) async {
    await pumpComposer(t);
    fake.error('error_permission');
    await t.pump(const Duration(milliseconds: 400));
    expect(fake.listens, 1);
    expect(inComposer(CupertinoIcons.checkmark), findsNothing);
    expect(find.text(const Tr('ar').t('voice_unavailable')), findsOneWidget);
    await unmount(t);
  });

  testWidgets('443 جملتين ورا بعض: ✓ بياخد الاتنين', (t) async {
    await pumpComposer(t);
    fake.say('صرفت 40', isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    fake.say('قهوة', isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    expect(fake.listens, 3);

    await t.tap(inComposer(CupertinoIcons.checkmark));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(done.single, 'صرفت 40 قهوة');
    expect(fake.stops, greaterThanOrEqualTo(1));
    await unmount(t);
  });

  testWidgets('443 بعد ✓ مفيش إعادة فتح تانية', (t) async {
    await pumpComposer(t);
    fake.say('صرفت 40', isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    final before = fake.listens;
    await t.tap(inComposer(CupertinoIcons.checkmark));
    await t.pump(const Duration(seconds: 1));
    expect(fake.listens, before);
    await unmount(t);
  });

  testWidgets('443 ✕ بيرمي اللي اتسمع ومش بيرجّع الجلسة', (t) async {
    await pumpComposer(t);
    fake.say('صرفت 40', isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    final before = fake.listens;
    await t.tap(inComposer(CupertinoIcons.xmark));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(cancelled, 1);
    expect(done, isEmpty);
    expect(fake.listens, before);
    await unmount(t);
  });

  testWidgets('443 نص لسه بيتقال لحظة ✓ بيتحسب', (t) async {
    await pumpComposer(t);
    fake.say('صرفت', isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    fake.say(' 40 جنيه', isFinal: false);
    await t.pump();
    await t.tap(inComposer(CupertinoIcons.checkmark));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(done.single, 'صرفت 40 جنيه');
    await unmount(t);
  });

  testWidgets('443 محرك مش موجود: جملة واحدة والفورم بيفضل', (t) async {
    fake.initOk = false;
    await pumpComposer(t);
    expect(fake.listens, 0);
    expect(find.text(const Tr('ar').t('voice_unavailable')), findsOneWidget);
    await unmount(t);
  });
}
