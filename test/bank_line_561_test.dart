// (561) سطر البنك تحت كارت المحفظة: آخر رصيد من رسالة البنك وفرقه عن رصيد
// المحفظة. مفيش رسالة رصيد = مفيش سطر. والفرق بيتقال مرة واحدة.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/sms_inbox.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/wallets_screen.dart';

AppData _data({Map<String, dynamic> anchor = const {}, List<Tx> tx = const []}) =>
    AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, accent: 'red'),
      tx: tx,
      wallets: const [
        Wallet(id: 'w1', name: 'بنك', ico: '🏦', open: 11300),
        Wallet(id: 'w2', name: 'كاش', ico: '💵', open: 2400),
      ],
      rest: {'tourDone': true, if (anchor.isNotEmpty) 'balAnchor': anchor},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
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
        home: const WalletsScreen(),
      ),
    );

Tr get _tr => const Tr('ar');

void main() {
  test('561 مفيش رسالة رصيد = مفيش سطر', () {
    final d = _data();
    expect(SmsInbox.lineOf(d, 'w1', 11300), isNull);
  });

  test('561 الفرق = آخر رصيد − رصيد المحفظة', () {
    final d = _data(anchor: {
      'w1': {'amt': 12430, 'ts': 1000, 'id': 'm1'}
    });
    final line = SmsInbox.lineOf(d, 'w1', 11300)!;
    expect(line.bank, 12430);
    expect(line.diff, 1130);
  });

  test('561 متطابق: الفرق صفر', () {
    final d = _data(anchor: {
      'w1': {'amt': 11300, 'ts': 1000, 'id': 'm1'}
    });
    expect(SmsInbox.lineOf(d, 'w1', 11300)!.diff, 0);
  });

  test('561 حركة بنك مؤكدة بعد الرسالة ما بتغيّرش الفرق', () {
    final anchor = {
      'w1': {'amt': 12430, 'ts': 1000, 'id': 'm1'}
    };
    final before = SmsInbox.lineOf(_data(anchor: anchor), 'w1', 11300)!.diff;
    final after = SmsInbox.lineOf(
        _data(
            anchor: anchor,
            tx: [
              Tx(
                  id: 't1',
                  type: 'expense',
                  cat: 'x',
                  note: '',
                  date: '2026-12-25',
                  amt: 500,
                  t: 2000,
                  w: 'w1',
                  extra: const {'sms': 'm1'}),
            ]),
        'w1',
        10800)!.diff;
    expect(after, before, reason: 'الحركة بتزوّد الطرفين، فالفرق ثابت');
  });

  testWidgets('561 السطر بيظهر تحت الكارت برقم الرسالة والفرق', (t) async {
    await t.pumpWidget(_app(_data(anchor: {
      'w1': {'amt': 12430, 'ts': 1000, 'id': 'm1'}
    })));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('12,430'), findsWidgets);
    expect(find.textContaining('الفرق'), findsOneWidget);
  });

  testWidgets('561 مفيش سطر خالص لو مفيش رسالة رصيد', (t) async {
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('الفرق'), findsNothing);
    expect(find.textContaining('آخر رصيد'), findsNothing);
  });

  testWidgets('561 متطابق: مفيش «+0» والكلام بيقول مطابق', (t) async {
    await t.pumpWidget(_app(_data(anchor: {
      'w1': {'amt': 11300, 'ts': 1000, 'id': 'm1'}
    })));
    await t.pump(const Duration(milliseconds: 300));
    final txt = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').join('\n');
    expect(txt.contains(_tr.t('bank_line_same').split('{').first.trim()), isTrue,
        reason: 'نص «مطابق» ظاهر');
    expect(txt.contains('+0'), isFalse);
  });
}
