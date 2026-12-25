// (558) «رسائل مقدرناش نقراها»: تجميع بالأيام، سبب مفهوم لكل رسالة، والنص
// الأصلي بيتفتح بالدوس. التستات بتتحقق من الشاشة نفسها ومن المحلّل الحقيقي
// (مش من نصوص مكتوبة بالإيد).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/bank_sms.dart';
import 'package:mycash/core/sms/bill_sms.dart';
import 'package:mycash/core/sms/sms_fail.dart';
import 'package:mycash/core/sms/sms_unread.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/sms_unread_screen.dart';

const _tr = Tr('ar');

int _at(int daysAgo, {int hour = 10}) {
  final d = DateTime.now().subtract(Duration(days: daysAgo));
  return DateTime(d.year, d.month, d.day, hour, 30).millisecondsSinceEpoch;
}

Map<String, dynamic> _m(String sender, int ms, String? reason, {String body = ''}) => {
      's': sender,
      't': ms,
      if (reason != null) 'r': reason,
      if (body.isNotEmpty) 'b': body,
    };

AppData _data(List<Map<String, dynamic>> list) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [],
      rest: {'tourDone': true, 'smsUnread': list},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: _tr,
            perf: Perf.high,
            acc: const [Color(0xFF007AFF), Color(0xFF5856D6)],
            child: w!,
          ),
        ),
        home: const SmsUnreadScreen(),
      ),
    );

Future<void> _boot(WidgetTester t, AppData d) async {
  t.view.physicalSize = const Size(393, 852);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(d));
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ---------- المحلّل بيقول السبب الحقيقي ----------

  test('558 المحلّل: رسالة قصيرة / مفيش اتجاه / مفيش مبلغ', () {
    String? why;
    BankSmsParser.parse('تحويل', family: 'alexbank', fail: (r) => why = r);
    expect(why, SmsFail.short);

    why = null;
    BankSmsParser.parse('مبلغ 100 ج.م اتخصم من حسابك',
        family: 'alexbank', fail: (r) => why = r);
    expect(why, SmsFail.direction, reason: 'المبلغ موجود بس مفيش كلمة اتجاه');

    why = null;
    BankSmsParser.parse('تم خصم مبلغ من حسابك',
        family: 'alexbank', fail: (r) => why = r);
    expect(why, SmsFail.amount);
  });

  test('558 المحلّل: صيغة الفاتورة / مبلغ الفاتورة / رقم الخط', () {
    String? why;
    BillSmsParser.parse('فاتورة الانترنت لرقم 12345678',
        sender: 'ORANGE', fail: (r) => why = r);
    expect(why, SmsFail.billShape);

    why = null;
    BillSmsParser.parse('فاتورة الانترنت بمبلغ لرقم 12345678',
        sender: 'ORANGE', fail: (r) => why = r);
    expect(why, SmsFail.billAmount);

    why = null;
    BillSmsParser.parse('فاتورة الانترنت بمبلغ 250 لرقم 12',
        sender: 'ORANGE', fail: (r) => why = r);
    expect(why, SmsFail.billLine);
  });

  test('558 كل كود ليه جملة مختلفة، والمجهول ليه جملته', () {
    final keys = {for (final c in SmsFail.all) SmsFail.keyOf(c)};
    expect(keys.length, SmsFail.all.length, reason: 'مفيش كودين ليهم نفس الجملة');
    expect(SmsFail.keyOf(null), 'unread_r_unknown');
    expect(SmsFail.keyOf('حاجة غريبة'), 'unread_r_unknown');
    // والرسالة القديمة من غير كود بتتقرا مجهولة، مش بتكسر
    expect(SmsFail.of({'s': 'BANK', 't': 1}), SmsFail.unknown);
  });

  test('558 الصف الجديد بيخزن السبب والنص، والنص بيتقص عند الحد', () {
    final e = SmsUnread.entry('BANK', '  تم خصم 100 ج.م  ', SmsFail.amount);
    expect(e['s'], 'BANK');
    expect(e['r'], SmsFail.amount);
    expect(e['b'], 'تم خصم 100 ج.م');
    expect(e['t'], isA<int>());

    final long = SmsUnread.entry('BANK', 'ا' * 900, null);
    expect((long['b'] as String).length, SmsUnread.bodyMax);
    expect(long['r'], SmsFail.unknown, reason: 'سبب فاضي = مجهول');
  });

  test('558 التجميع بالأيام: الأحدث الأول والترتيب جوه اليوم محفوظ', () {
    final items = [
      _m('A', _at(0, hour: 12), SmsFail.amount),
      _m('B', _at(0, hour: 9), SmsFail.direction),
      _m('C', _at(1), SmsFail.unknown),
      _m('D', _at(5), SmsFail.short),
    ];
    final g = SmsUnread.byDay(items);
    expect(g.length, 3);
    expect(g[0].$1, isoDay(DateTime.now()));
    expect(g[0].$2.map((e) => e['s']), ['A', 'B']);
    expect(g[1].$1, isoDay(DateTime.now().subtract(const Duration(days: 1))));
    expect(g[2].$1, isoDay(DateTime.now().subtract(const Duration(days: 5))));
  });

  // ---------- الشاشة ----------

  testWidgets('558 الشاشة بتجمع بالأيام وتحط عنوان لكل يوم', (t) async {
    await _boot(
        t,
        _data([
          _m('ALEXBANK', _at(0), SmsFail.amount, body: 'تم خصم مبلغ من حسابك'),
          _m('VODAFONE', _at(1), SmsFail.direction, body: 'مبلغ 100 ج.م'),
          _m('ORANGE', _at(4), SmsFail.billShape, body: 'فاتورة الانترنت'),
        ]));

    // ٣ عناوين أيام: النهارده، امبارح، وتاريخ
    expect(find.textContaining(_tr.t('log_today')), findsOneWidget);
    expect(find.textContaining(_tr.t('log_yesterday')), findsOneWidget);
    expect(find.textContaining('ALEXBANK'), findsOneWidget);
    expect(find.textContaining('VODAFONE'), findsOneWidget);
    expect(find.textContaining('ORANGE'), findsOneWidget);
    // وكل صف بيقول سببه
    expect(find.text(_tr.t('unread_r_amount')), findsOneWidget);
    expect(find.text(_tr.t('unread_r_direction')), findsOneWidget);
    expect(find.text(_tr.t('unread_r_bill_shape')), findsOneWidget);
    // والنص مش في القايمة
    expect(find.textContaining('تم خصم مبلغ من حسابك'), findsNothing);
  });

  testWidgets('558 السبب المجهول بيتقال صريح', (t) async {
    await _boot(t, _data([_m('BANK', _at(0), null, body: 'نص قديم')]));
    expect(find.text(_tr.t('unread_r_unknown')), findsOneWidget);
  });

  testWidgets('558 القايمة فاضية = مفيش حاجة بتترسم', (t) async {
    await _boot(t, _data(const []));
    // مفيش كارت فاضي ومفيش صفوف ومفيش عنوان يوم
    expect(find.text(_tr.t('sms_unread_empty')), findsNothing);
    expect(find.textContaining(_tr.t('log_today')), findsNothing);
    expect(find.byKey(const ValueKey('unreadRow-0')), findsNothing);
  });

  testWidgets('558 الدوس بيفتح الرسالة الأصلية', (t) async {
    await _boot(t, _data([
      _m('ALEXBANK', _at(0), SmsFail.amount, body: 'تم خصم مبلغ 0 من حسابك')
    ]));
    expect(find.byKey(const ValueKey('unreadRawBody')), findsNothing);

    await t.tap(find.byKey(const ValueKey('unreadRow-0')));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    expect(find.text(_tr.t('unread_raw_title')), findsOneWidget);
    expect(find.byKey(const ValueKey('unreadRawBody')), findsOneWidget);
    expect(find.textContaining('تم خصم مبلغ 0 من حسابك'), findsOneWidget);
  });

  testWidgets('558 الرسالة القديمة من غير نص: الورقة بتقول كده', (t) async {
    await _boot(t, _data([_m('BANK', _at(0), SmsFail.amount)]));
    await t.tap(find.byKey(const ValueKey('unreadRow-0')));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text(_tr.t('unread_raw_none')), findsOneWidget);
  });

  testWidgets('558 السيمانتكس: اليوم عنوان، والصف بيقرا سببه', (t) async {
    await _boot(t, _data([_m('ALEXBANK', _at(0), SmsFail.amount, body: 'x')]));

    // عقدة واحدة بس في الشاشة بتعلن نفسها عنوان قسم — باند اليوم.
    final heads = t
        .widgetList<Semantics>(find.byType(Semantics))
        .where((s) => s.properties.header == true)
        .toList();
    // الشاشة فيها عناوين تانية (شريط العنوان)، فبندوّر على اللي بيقول
    // «النهارده» ويتأكد إنه معلن كعنوان قسم.
    expect(
        heads.any((s) => '${s.properties.label}'.contains(_tr.t('log_today'))),
        isTrue,
        reason: 'باند اليوم لازم يتقرا كعنوان');

    final row = t.widget<Semantics>(find.byKey(const ValueKey('unreadRow-0')));
    expect(row.properties.button, isTrue);
    expect(row.properties.label, 'ALEXBANK');
    expect(row.properties.value, _tr.t('unread_r_amount'),
        reason: 'السبب بيتقرا مع الصف');
  });
}
