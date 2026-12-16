import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/retry.dart';
import 'package:mycash/ui/cats_screen.dart';
import 'package:mycash/ui/ios_feedback.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/sms_screen.dart';

/// (307) الإحساس: إعادة المحاولة، والحالات الفاضية الموحّدة، والقوايم الكسولة.
AppData _data({Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: {'tourDone': true, ...rest},
    );

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        // الخط الحقيقي: خط الاختبار الافتراضي بيخلي كل حرف مربع، فبيطلع overflow وهمي

        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  fontSize: 14,
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  group('قرار إعادة المحاولة في مكان واحد', () {
    test('أخطاء الشبكة والـ5xx والـ429 بتستاهل محاولة تانية', () {
      expect(isRetryable(Exception('SocketException: failed')), isTrue);
      expect(isRetryable(StateError('Drive 500')), isTrue);
      expect(isRetryable(StateError('Drive 503')), isTrue);
      expect(isRetryable(StateError('Drive 429')), isTrue);
      expect(isRetryable(Exception('Connection closed before full header')), isTrue);
    });

    test('أخطاء المنطق والصلاحيات مابتتكررش', () {
      expect(isRetryable(StateError('Drive 400')), isFalse);
      expect(isRetryable(StateError('Drive 401')), isFalse);
      expect(isRetryable(StateError('not signed in')), isFalse);
      expect(isRetryable(const FormatException('bad json')), isFalse);
      expect(isRetryable(null), isFalse);
    });

    test('withRetry بتعيد على المؤقت وتنجح في الآخر', () async {
      var calls = 0;
      final v = await withRetry(() async {
        calls++;
        if (calls < 3) throw StateError('Drive 503');
        return 'ok';
      }, base: const Duration(milliseconds: 1));
      expect(v, 'ok');
      expect(calls, 3);
    });

    test('withRetry مابتكررش خطأ مش قابل للمحاولة', () async {
      var calls = 0;
      await expectLater(
        withRetry(() async {
          calls++;
          throw StateError('Drive 400');
        }, base: const Duration(milliseconds: 1)),
        throwsA(isA<StateError>()),
      );
      expect(calls, 1);
    });

    test('withRetry بتوقف بعد عدد المحاولات', () async {
      var calls = 0;
      await expectLater(
        withRetry(() async {
          calls++;
          throw StateError('Drive 500');
        }, tries: 3, base: const Duration(milliseconds: 1)),
        throwsA(isA<StateError>()),
      );
      expect(calls, 3);
    });
  });

  group('حالة فاضية واحدة', () {
    testWidgets('التقارير: فترة مفيهاش حركات بتطلع EmptyState', (t) async {
      t.view.physicalSize = const Size(393, 800);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(_data(), ReportsScreen(onGo: (_) {})));
      await t.pump(const Duration(milliseconds: 400));

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(const Tr('ar').t('rep_empty')), findsOneWidget);
    });

    // (360) «مفيش تصنيفات» بقى سطر واحد صغير بدل صفحة فاضية كاملة —
    // التصنيفات الجاهزة هي المحتوى، مش الحالة الفاضية.
    testWidgets('التصنيفات: مفيش تصنيفات → سطر واحد مش EmptyState', (t) async {
      t.view.physicalSize = const Size(393, 800);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(_data(), const CatsScreen()));
      await t.pump(const Duration(milliseconds: 400));

      expect(find.byType(EmptyState), findsNothing);
      expect(find.text(const Tr('ar').t('cat_none_yet')), findsOneWidget);
    });
  });

  group('قايمة الرسائل كسولة', () {
    testWidgets('٤٠ رسالة معلّقة: القايمة بتتبني بالطلب مش مرة واحدة', (t) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final pend = [
        for (var i = 0; i < 40; i++)
          {
            'k': 'tx',
            'b': {
              'id': 'm$i',
              'kind': 'out',
              'amt': 10 + i,
              'ts': now - i * 60000,
              'src': 'alexbank',
            },
          },
      ];
      t.view.physicalSize = const Size(393, 800);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(_data(rest: {'smsPending': pend}), const BankSmsScreen()));
      await t.pump(const Duration(milliseconds: 400));

      // (331) القايمة المعلّقة بقت تحت الطية في 393x800، والفايندر بيرمي
      // السلافرز اللي بره الفيو بورت لما skipOffstage شغال — فبندوّر في الشجرة
      // كلها. الشاشة نفسها سليمة: SliverList.builder بعدد ٤٠.
      final builders = t
          .widgetList<SliverList>(find.byType(SliverList, skipOffstage: false))
          .where((s) => s.delegate is SliverChildBuilderDelegate)
          .toList();
      expect(builders, isNotEmpty, reason: 'مفيش SliverList builder في الشجرة');
      final counts = builders
          .map((s) => (s.delegate as SliverChildBuilderDelegate).childCount)
          .toList();
      expect(counts.contains(40), isTrue,
          reason: 'العدد اللي البيلدر شايله لازم يبقى ٤٠، لقيت $counts');
    });
  });
}
