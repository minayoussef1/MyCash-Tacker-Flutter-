// (562) شيت إجراءات رسائل البنك بشكل آبل + تاريخ آبل في بصمة الرسالة.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/names.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/sms_screen.dart';
import 'package:mycash/ui/sms_sheets.dart' show smsStamp;

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, accent: 'red'),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 9000)],
      rest: {
        'tourDone': true,
        'smsSources': [
          {'name': 'ALEXBANK', 'type': 'bank'},
        ],
        'smsPending': [
          {
            'k': 'tx',
            'b': {
              'id': 'm1',
              'kind': 'out',
              'amt': 505,
              'ts': DateTime(2026, 12, 25, 13, 30).millisecondsSinceEpoch,
              'src': 'alexbank',
              'term': 'HDB-ATM4',
            },
          },
        ],
      },
    );

Widget _app(AppData d) => ProviderScope(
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
        home: const BankSmsScreen(),
      ),
    );

void main() {
  tearDown(() => uiLang = 'ar');

  test('562 التاريخ باسم الشهر وترتيب اللغة، مفيش y/M/d', () {
    final d = DateTime(2026, 12, 25, 13, 30);
    digitStyle = 'western';
    expect(stampDateIn(d, 'ar'), '25 ديسمبر 2026');
    expect(stampDateIn(d, 'en'), 'December 25, 2026');
    expect(stampDateIn(d, 'fr'), '25 décembre 2026');
    expect(stampDateIn(d, 'es'), '25 de diciembre de 2026');
    uiLang = 'ar';
    expect(smsStamp(d), '25 ديسمبر 2026 · 13:30');
    expect(smsStamp(d).contains('/'), isFalse,
        reason: 'مفيش شرطة تاريخ بصيغة y/M/d');
  });

  test('562 الأرقام تتبع مفتاح digitStyle', () {
    digitStyle = 'arabic';
    expect(stampDateIn(DateTime(2026, 12, 25), 'ar'), '٢٥ ديسمبر ٢٠٢٦');
    digitStyle = 'western';
  });

  test('562 مسح المنتظر بيتشال ويرجع بالتراجع', () {
    final n = AppNotifier(_data());
    expect(n.state.rest['smsPending'], isA<List>());
    n.smsClear();
    expect((n.state.rest['smsPending'] as List), isEmpty);
    expect(undoEntry.value?.kind, UndoKind.restore);
    n.undoLast();
    expect((n.state.rest['smsPending'] as List).length, 1,
        reason: 'التراجع بيرجّع الرسالة المعلّقة');
  });

  testWidgets('562 «+» في الشريط بيفتح الشيت بالصفوف التلاتة وإلغاء',
      (t) async {
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));

    expect(find.text('الصق رسالة من الحافظة'), findsNothing,
        reason: 'مفيش بار في القايمة قبل ما يتفتح الشيت');

    final add = find.byIcon(CupertinoIcons.add);
    expect(add, findsOneWidget, reason: '«+» في شريط العنوان');

    final handle = t.ensureSemantics();
    expect(t.getSemantics(add).label, contains('إضافة رسالة'),
        reason: 'قارئ الشاشة بيقول اسم الزرار');

    await t.tap(add);
    await t.pumpAndSettle();

    expect(find.text('الصق رسالة من الحافظة'), findsOneWidget);
    expect(find.text('مسح كل اللي في الانتظار'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);

    final paste = t.getSemantics(find.text('الصق رسالة من الحافظة'));
    expect(paste.flagsCollection.isButton, isTrue);
    final cancel = t.getSemantics(find.text('إلغاء'));
    expect(cancel.flagsCollection.isButton, isTrue);
    handle.dispose();
  });

  testWidgets('562 «إلغاء» بيقفل الشيت', (t) async {
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(CupertinoIcons.add));
    await t.pumpAndSettle();
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();
    expect(find.text('الصق رسالة من الحافظة'), findsNothing);
  });
}
