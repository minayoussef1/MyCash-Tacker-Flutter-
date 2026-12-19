// (446) مربعات العمليات تحت النص: جملة فيها عمليتين بتوري مربعين قبل ✓.
// الشيت القديم كان بيعمل سطر لكل عملية، والكومبوزر من ٤٣٧ كان بيعرض النص
// بس، ومن ٤٤١ (اتشال الشيت) مبقى فيه أي مكان بيوري التفصيل.
//   flutter test test/voice_chips_446_test.dart
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/voice_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/voice_composer.dart';

const _two = 'سلفت صاحبي عماد 1000 جنيه واشتريت ب 20 جنيه اكل';
const _one = 'اشتريت ب 20 جنيه اكل';
const _w = [Wallet(id: 'w1', name: 'كاش', open: 5000)];

AppData _d() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: _w,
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

class FakeEngine implements VoiceEngine {
  void Function(String, bool)? _res;
  @override
  Future<bool> init({
    required void Function(String code) onError,
    required void Function(String status) onStatus,
  }) async =>
      true;
  @override
  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    required void Function(double level) onLevel,
    required String localeId,
  }) async {
    _res = onResult;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
  void say(String s, {bool isFinal = false}) => _res?.call(s, isFinal);
}

List<VoiceItem> _parse(String txt) =>
    parseVoice(txt, _w, 'ar')?.items ?? const <VoiceItem>[];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeEngine fake;
  late List<String> done;

  setUp(() {
    fake = FakeEngine();
    done = <String>[];
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(VoiceComposer(
      autoStart: true,
      engine: fake,
      items: _parse,
      onDone: done.add,
      onCancel: () {},
    )));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
  }

  Future<void> unmount(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump();
  }

  testWidgets('446 جملة فيها عمليتين: مربعين تحت النص', (t) async {
    await pump(t);
    fake.say(_two, isFinal: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));

    final tr = const Tr('ar');
    expect(find.text(tr.t('type_loan')), findsOneWidget);
    expect(find.text(tr.t('type_expense')), findsOneWidget);
    // اسم الشخص والبند، مش النص كله
    expect(find.text('عماد'), findsOneWidget);
    // (458) كلمته هو الأول: «اكل» زي ما قالها، مش «أكل» من قاموس البنود.
    // البند بيتعرض بس لما مفيش كلمة منه.
    expect(find.text('اكل'), findsOneWidget);
    await unmount(t);
  });

  testWidgets('446 عملية واحدة: مفيش مربعات، الفورم بيكفي', (t) async {
    await pump(t);
    fake.say(_one, isFinal: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text(const Tr('ar').t('type_expense')), findsNothing);
    await unmount(t);
  });

  testWidgets('446 المربعات مش بتغيّر اللي بيتسلّم في ✓', (t) async {
    await pump(t);
    fake.say(_two, isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.descendant(
        of: find.byType(VoiceComposer),
        matching: find.byIcon(CupertinoIcons.checkmark)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(done.single, _two);
    await unmount(t);
  });

  testWidgets('446 المربعات بتتمسح مع ✕', (t) async {
    await pump(t);
    fake.say(_two, isFinal: true);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('عماد'), findsOneWidget);
    await t.tap(find.descendant(
        of: find.byType(VoiceComposer),
        matching: find.byIcon(CupertinoIcons.xmark)));
    await t.pump();
    expect(find.text('عماد'), findsNothing);
    await unmount(t);
  });
}
