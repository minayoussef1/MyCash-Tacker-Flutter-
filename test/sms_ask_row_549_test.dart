// (549) اقتراح المصدر: صف في آخر «حساباتك» بيفتح شيت، «أضفه كمصدر» بيضيفه،
// و«تجاهل» بيشيله خالص ومش بيرجع تاني لنفس المرسل.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/sms_ask.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/reminders_screen.dart' show bellAnchor;

const _sender = 'Vodafone365';

AppData _data({bool withAsk = true}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [
        Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 6000),
      ],
      rest: {
        'tourDone': true,
        'homeWidgets': {'subs': false},
        if (withAsk)
          'smsAsk': [
            {'s': _sender, 'b': 'الرقم ده مش متسجل في المصادر'}
          ],
      },
    );

Widget _app(AppNotifier n) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => n)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Colors.blue, Colors.indigo],
            child: w!,
          ),
        ),
        home: HomeScreen(onGo: (_) {}),
      ),
    );

// (557) الصف خرج من كارت «حساباتك» (الكارت نفسه خرج من الرئيسية) واتنقل
// لشيت الجرس — فالتست بيفتح الجرس الأول.
Future<void> _bell(WidgetTester t) async {
  await t.tap(find.byKey(bellAnchor));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

Future<void> _boot(WidgetTester t, AppNotifier n) async {
  t.view.physicalSize = const Size(393, 852);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(n));
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

void main() {
  test('549 الاقتراح بيظهر، والتجاهل بيشيله للأبد', () {
    final n = AppNotifier(_data(withAsk: false));
    expect(SmsAsk.all(n.state), isEmpty);

    expect(SmsAsk.add(n, n.state, _sender, 'حوّلت 100 ج.م'), isTrue);
    expect(SmsAsk.all(n.state).length, 1);

    SmsAsk.skip(n, n.state, _sender);
    expect(SmsAsk.all(n.state), isEmpty, reason: 'الصف اختفى');
    expect(SmsAsk.skipped(n.state), contains(_sender.toUpperCase()));

    // «مش بيرجع تاني»: رسالة جديدة من نفس المرسل مش بتعمل اقتراح جديد.
    expect(SmsAsk.add(n, n.state, _sender.toLowerCase(), 'حوّلت 200 ج.م'),
        isFalse);
    expect(SmsAsk.all(n.state), isEmpty);
  });

  testWidgets('549 الصف في الجرس وبيعرض اسم المرسل', (t) async {
    await _boot(t, AppNotifier(_data()));
    await _bell(t);
    expect(find.byKey(const ValueKey('smsAskRow')), findsOneWidget);
    expect(find.text(_sender), findsOneWidget);
  });

  testWidgets('549 الضغط بيفتح الشيت، و«تجاهل» بيشيل الصف', (t) async {
    final n = AppNotifier(_data());
    await _boot(t, n);
    await _bell(t);

    await t.tap(find.byKey(const ValueKey('smsAskRow')));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    expect(find.textContaining('بيبعتلك رسايل فلوس'), findsOneWidget);
    expect(find.byKey(const ValueKey('smsAskAdd')), findsOneWidget);
    expect(find.byKey(const ValueKey('smsAskSkip')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('smsAskSkip')));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    expect(find.byKey(const ValueKey('smsAskRow')), findsNothing);
    expect(SmsAsk.all(n.state), isEmpty);
    expect(SmsAsk.skipped(n.state), contains(_sender.toUpperCase()));
    // (549) تغيير الحالة بيجدول مزامنة (Reminders/WidgetSync) بعد نص ثانية —
    // بنسيبها تخلص قبل ما التست يقفل، وإلا الفريمورك بيشوف تايمر معلّق.
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('549 «أضفه كمصدر» بيضيف المرسل كـ«بنك» ويشيل الصف', (t) async {
    final n = AppNotifier(_data());
    await _boot(t, n);
    await _bell(t);

    await t.tap(find.byKey(const ValueKey('smsAskRow')));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    await t.tap(find.byKey(const ValueKey('smsAskAdd')));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    // شيت النوع (527) — النوع مش بيتفترض.
    await t.tap(find.text('بنك'));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    final senders = (n.state.rest['smsSenders'] as List)
        .map((e) => '${(e as Map)['name']}')
        .toList();
    expect(senders, contains(_sender));
    expect(SmsAsk.all(n.state), isEmpty);
    expect(find.byKey(const ValueKey('smsAskRow')), findsNothing);
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(seconds: 1));
  });

  test('549 مفيش اقتراح = مفيش صف', () {
    final n = AppNotifier(_data(withAsk: false));
    expect(SmsAsk.all(n.state), isEmpty);
    expect(isoDay(DateTime(2026, 12, 24)), '2026-12-24');
  });
}
