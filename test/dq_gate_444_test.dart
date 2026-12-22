// (444) السؤال اليومي: البوابة (وقته عدّى + لسه ما اتجاوبش النهارده) والكارت
// مركّب على الرئيسية، وبيتحدّث كل ٢٠ ثانية والتطبيق مفتوح.
//   flutter test test/dq_gate_444_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/daily_questions.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/shell.dart';

const _q = 'دفعت ٨٠ جنيه أكل النهارده؟';

AppData _data({required String time, String lastDone = ''}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
      rest: {
        'tourDone': true,
        // (527) كارت السؤال اليومي بقى بيتفتح من مفتاح المظهر — مقفول افتراضيًا.
        'homeWidgets': const {'daily': true},
        'dailyQs': dailyQsToJson([
          DailyQ(
              id: 'd1',
              q: _q,
              cat: 'أكل',
              amt: 80,
              on: true,
              lastDone: lastDone,
              time: time),
        ]),
      },
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF2F6BFF), Color(0xFF2557D6)],
            child: w!,
          ),
        ),
        home: const Shell(),
      ),
    );

String _hhmm(DateTime x) =>
    '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final real = homeNow;
  tearDown(() => homeNow = real);

  setUpAll(() {
    digitStyle = 'western';
    noAnim = false;
    glassShaderOk = false;
    liquidGlass = true;
  });

  group('444 البوابة', () {
    final d = _data(time: '21:00');

    test('قبل وقته مفيش سؤال', () {
      expect(pendingQuestion(d, DateTime(2026, 12, 18, 20, 59), '21:00'), isNull);
    });

    test('في دقيقته بيفتح', () {
      final q = pendingQuestion(d, DateTime(2026, 12, 18, 21, 0), '21:00');
      expect(q?.id, 'd1');
    });

    test('اتجاوب النهارده: مفيش سؤال تاني', () {
      final a = _data(time: '21:00', lastDone: '2026-12-18');
      expect(pendingQuestion(a, DateTime(2026, 12, 18, 22, 0), '21:00'), isNull);
    });

    test('وقت فاضي = وقت التذكير اليومي', () {
      final a = _data(time: '');
      expect(pendingQuestion(a, DateTime(2026, 12, 18, 20, 59), '21:00'), isNull);
      expect(pendingQuestion(a, DateTime(2026, 12, 18, 21, 1), '21:00')?.id, 'd1');
    });
  });

  testWidgets('444 الكارت مركّب: السؤال المستحق بيبان على الرئيسية', (t) async {
    final now = DateTime.now();
    homeNow = () => now;
    await t.pumpWidget(_app(_data(time: '00:00')));
    await t.pump();
    expect(find.textContaining(_q), findsOneWidget,
        reason: 'الكارت مكانش مركّب على الرئيسية خلاص');
    // نسيب تايمرات التطبيق (حفظ/مزامنة) تخلص قبل ما الشجرة تتشال.
    await t.pump(const Duration(seconds: 4));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('444 وقته لسه مجاش: مش بيبان', (t) async {
    final now = DateTime.now();
    if (now.hour == 23 && now.minute > 55) return;
    homeNow = () => now;
    final later = now.add(const Duration(minutes: 2));
    await t.pumpWidget(_app(_data(time: _hhmm(later))));
    await t.pump();
    expect(find.textContaining(_q), findsNothing);
    // نسيب تايمرات التطبيق (حفظ/مزامنة) تخلص قبل ما الشجرة تتشال.
    await t.pump(const Duration(seconds: 4));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('444 الوقت بيعدّي والتطبيق مفتوح: الكارت بيظهر من غير إعادة تشغيل',
      (t) async {
    final now = DateTime.now();
    if (now.hour == 23 && now.minute > 55) return;
    var clock = now;
    homeNow = () => clock;
    await t.pumpWidget(_app(_data(time: _hhmm(now.add(const Duration(minutes: 1))))));
    await t.pump();
    expect(find.textContaining(_q), findsNothing);

    // الساعة بتعدّي دقيقة، والتايمر بيلقطها من غير أي تفاعل.
    clock = now.add(const Duration(minutes: 1));
    await t.pump(const Duration(seconds: 21));
    expect(find.textContaining(_q), findsOneWidget,
        reason: 'البوابة لازم تتقيّم والتطبيق مفتوح');
    // نسيب تايمرات التطبيق (حفظ/مزامنة) تخلص قبل ما الشجرة تتشال.
    await t.pump(const Duration(seconds: 4));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
