// (561) خلية الديون في الكارت الأزرق: التسمية «الديون» زي ما هي، والاتجاه
// في كلام جنب الرقم («ليك» / «عليك»)، واللون بيمشي مع الاتجاه. الكلمة
// والرقم في سطر واحد بيتصغّر، فمبلغ كبير ما بيكسرش العمود في أي لغة.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/blue_accounts.dart';
import 'package:mycash/ui/today_card.dart';

AppData _data(String lang) => AppData(
      settings: Settings(cur: 'ج.م', lang: lang, done: true, accent: 'red'),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 4200)],
      rest: {'tourDone': true},
    );

Widget _app(num debtsNet, {String lang = 'ar', double width = 393}) => ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(_data(lang)))
      ],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: Tr(lang),
            perf: Perf.high,
            acc: accentPair(_data(lang).settings),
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
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: TodayCard(
                daily: 210,
                state: DailyState.ok,
                spentToday: 0,
                available: 2100,
                cur: 'ج.م',
                balance: 13000,
                debtsNet: debtsNet,
                wallets: const [
                  BlueWallet(name: 'كاش', amount: 4200, weight: 4200),
                ],
              ),
            ),
          ),
        ),
      ),
    );

Text _value(WidgetTester t, String needle) =>
    t.widget<Text>(find.textContaining(needle));

void main() {
  testWidgets('561 موجب: الرقم و«ليك» والأخضر', (t) async {
    await t.pumpWidget(_app(2300));
    await t.pumpAndSettle();
    final w = _value(t, 'ليك');
    expect(w.data, contains('+2,300'));
    expect(w.style?.color, const Color(0xFF4BE07A));
    expect(w.maxLines, 1);
    expect(find.textContaining('عليك'), findsNothing);
  });

  testWidgets('561 سالب: الرقم و«عليك» والأحمر', (t) async {
    await t.pumpWidget(_app(-2300));
    await t.pumpAndSettle();
    final w = _value(t, 'عليك');
    expect(w.data, contains('-2,300'));
    expect(w.style?.color, const Color(0xFFFF7B72));
    expect(w.maxLines, 1);
    // «عليك» نفسها جواها «ليك»، فبندوّر على الكلمة لوحدها بمسافة قبلها.
    expect(find.textContaining(' ليك'), findsNothing);
  });

  testWidgets('561 صفر: مفيش كلمة ولون الخلية العادي', (t) async {
    await t.pumpWidget(_app(0));
    await t.pumpAndSettle();
    expect(find.textContaining('ليك'), findsNothing);
    expect(find.textContaining('عليك'), findsNothing);
    final zero = t.widget<Text>(find.textContaining('0 ج.م').first);
    expect(zero.style?.color, Colors.white);
  });

  testWidgets('561 التسمية فضلت «الديون»', (t) async {
    await t.pumpWidget(_app(2300));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('nav_debts')), findsOneWidget);
  });

  testWidgets('561 مبلغ ضخم ما بيكسرش العمود ولا بيعمل overflow', (t) async {
    await t.pumpWidget(_app(98765432));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'مفيش overflow');
    final w = _value(t, 'ليك');
    expect(w.maxLines, 1, reason: 'سطر واحد دايمًا');
  });

  testWidgets('561 الأربع لغات عندها الكلمتين والاتجاه بيتكتب', (t) async {
    for (final lang in ['ar', 'en', 'fr', 'es']) {
      final tr = Tr(lang);
      await t.pumpWidget(_app(2300, lang: lang));
      await t.pumpAndSettle();
      expect(find.textContaining(tr.t('debts_for_you')), findsOneWidget,
          reason: 'موجب في $lang');
      await t.pumpWidget(_app(-2300, lang: lang));
      await t.pumpAndSettle();
      expect(find.textContaining(tr.t('debts_you_owe')), findsOneWidget,
          reason: 'سالب في $lang');
      expect(t.takeException(), isNull, reason: 'مفيش overflow في $lang');
    }
  });

  test('561 الكلمتين موجودين في الأربع لغات ومش فاضيين', () {
    for (final lang in ['ar', 'en', 'fr', 'es']) {
      final tr = Tr(lang);
      expect(tr.t('debts_for_you').trim(), isNotEmpty, reason: lang);
      expect(tr.t('debts_you_owe').trim(), isNotEmpty, reason: lang);
    }
  });
}
