import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/home_screen.dart';

const _q = 'دفعت 45 جنيه في الكافيه؟';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000)],
      rest: {
        'tourDone': true,
        // (527) كارت السؤال اليومي بقى بيتفتح من مفتاح المظهر — مقفول افتراضيًا.
        'homeWidgets': const {'daily': true},
        'dailyQs': [
          {'id': 'q1', 'q': _q, 'cat': 'قهوة', 'amt': 45, 'on': true, 'lastDone': '', 'time': '00:00'},
        ],
      },
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('492 زرارين نص متساويين بـ٥٠ من غير خلفية', (t) async {
    final d = _data();
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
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
        home: HomeScreen(onGo: (_) {}),
      ),
    ));
    await t.pump(const Duration(milliseconds: 400));
    t.takeException();

    final yes = find.text(const Tr('ar').t('dq_yes'));
    final no = find.text(const Tr('ar').t('dq_no'));
    expect(yes, findsOneWidget);
    expect(no, findsOneWidget);
    expect(const Tr('ar').t('dq_yes'), 'أيوه');

    for (final f in [yes, no]) {
      final w = t.widget<Text>(f);
      expect(w.style?.color, accentPair(d.settings)[0]);
      expect(w.style?.backgroundColor, isNull);
      final box = t.getRect(find.ancestor(of: f, matching: find.byType(SizedBox)).first);
      expect(box.height, closeTo(50, .5));
    }
    // «لأ» على اليمين و«أيوه» على الشمال
    expect(t.getCenter(no).dx, greaterThan(t.getCenter(yes).dx));
  });
}
