import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/wealth/assets.dart';
import 'package:mycash/ui/wealth_screen.dart';

const _d = AppData(
  settings: Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
  tx: [],
  wallets: [
    Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 64000, extra: {'kind': 'cash'}),
    Wallet(id: 'w2', name: 'قرض', ico: '🤝', open: 400, extra: {'kind': 'loan'}),
  ],
  rest: {
    'tourDone': true,
    'assets': {
      'gold': 412000,
      'silver': 100000,
      'stocks': 246500,
      'fund': 140000,
      'lent': 500,
      'goods': 62000,
      'property': 320000,
      'personal': 45000,
    },
  },
);

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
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
        home: const WealthScreen(),
      ),
    );

void main() {
  test('529l الأصول: قراءة وكتابة وصافي', () {
    expect(WealthAssets.total(_d), 1326000);
    expect(WealthAssets.valueOf(_d, 'gold'), 412000);
    expect(WealthAssets.valueOf(_d, 'missing'), 0);
    expect(WealthAssets.monthKey(DateTime(2026, 3, 9)), '2026-03');
  });

  test('529l مفيش شهر سابق = مفيش رقم متخترع', () {
    expect(WealthAssets.lastMonthNet(_d, DateTime(2026, 3, 9)), isNull);
    const withSnap = AppData(
      settings: Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: [],
      wallets: [],
      rest: {
        'wealthMonths': [
          {'m': '2026-01', 'net': 1000},
          {'m': '2026-02', 'net': 1500},
        ],
      },
    );
    expect(WealthAssets.lastMonthNet(withSnap, DateTime(2026, 3, 9)), 1500);
  });

  testWidgets('529l الشاشة: الصافي والنسب والمستحق', (t) async {
    await t.pumpWidget(_app(_d));
    await t.pumpAndSettle();
    // صافي = 64,000 + 1,326,000 − 400
    expect(find.text('1,389,600'), findsOneWidget);
    // النسب بأكبر باقي: مجموعها ١٠٠
    var sum = 0;
    for (final s in ['4%', '37%', '28%', '23%', '8%']) {
      expect(find.text(s), findsOneWidget, reason: s);
      sum += int.parse(s.replaceAll('%', ''));
    }
    expect(sum, 100);
    // المستحق بالسالب
    expect(find.text('−400 ج.م'), findsNWidgets(2));
    // الأصول الثمانية موجودة بأسمائها
    for (final k in WealthAssets.kinds) {
      expect(find.text(const Tr('ar').t(k.$2)), findsAtLeastNWidgets(1));
    }
    // سجل الشهر بيتكتب بعد الفريم — بنسيب مؤقت الحفظ يخلص.
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
  });
}
