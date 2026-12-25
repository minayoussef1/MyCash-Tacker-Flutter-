// (559) تاريخ الرسالة: اللي بيتعرض هو وقت وصولها، مش تاريخ مقروء من نصها.
// الحالة اللي كشفها مينا: رسالة وصلت ٢٥ ديسمبر ٢٠٢٦ الساعة ١٣:١٩، والشيت كان
// بيعرض 2025/12/26 — سنة ويوم غلط. السبب: المحلّل كان بيقرا التاريخ من النص
// ويكتبه في السجل مرة واحدة، والسجل ما بيتحدّثش بعد كده.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/bank_sms.dart';
import 'package:mycash/core/sms/sms_inbox.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/sms_sheets.dart';

/// نص رسالة سحب حقيقي (ALEXBANK): التاريخ جواها «26/12/25» — يوم/شهر/سنة.
const _body = 'تم خصم مبلغ EGP 505.00 من حسابك من ماكينة السحب HDB-ATM4 '
    'يوم 26/12/25 الساعة 13:19. الرصيد الحالي هو EGP 561.89';

final _arrived = DateTime(2026, 12, 25, 13, 19);

Widget _app(Widget child) => ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(AppData(
              settings:
                  const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
              tx: const [],
              wallets: const [],
              rest: const {'tourDone': true},
            )))
      ],
      child: MaterialApp(
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF007AFF), Color(0xFF5856D6)],
            child: Scaffold(body: child),
          ),
        ),
      ),
    );

void main() {
  test('559 وقت الوصول بيكسب تاريخ النص — ٢٥/١٢/٢٠٢٦ مش ٢٦/١٢/٢٠٢٥', () {
    final b = BankSmsParser.parse(_body,
        sender: 'ALEXBANK', family: 'alexbank', arrivedAt: _arrived)!;
    expect(b.when, _arrived);
    expect(b.whenKnown, isTrue);
    // (562) البصمة بقت بشكل آبل: اسم الشهر مش y/M/d.
    uiLang = 'ar';
    digitStyle = 'western';
    expect(smsStamp(b.when), '25 ديسمبر 2026 · 13:19');
  });

  test('559 من غير وقت وصول: تاريخ النص هو اللي بيتقرا', () {
    final b = BankSmsParser.parse(_body,
        sender: 'ALEXBANK', family: 'alexbank')!;
    expect(b.when, DateTime(2025, 12, 26, 13, 19));
    expect(b.whenKnown, isTrue, reason: 'تاريخ اتقرا من النص، فهو معروف');
  });

  test('559 صيغة سنة-شهر-يوم: 2026/12/25 مش بتتقرا 26/12/25', () {
    const iso = 'تم خصم مبلغ EGP 300.00 من حسابك من ماكينة السحب ATM1 '
        'يوم 2026/12/25 الساعة 09:05';
    final b = BankSmsParser.parse(iso, sender: 'ALEXBANK', family: 'alexbank')!;
    expect(b.when, DateTime(2026, 12, 25, 9, 5));
  });

  test('559 مفيش وقت وصول ومفيش تاريخ في النص: بيقول مش معروف', () {
    const noDate = 'تم خصم مبلغ EGP 120.00 من حسابك رقم 2001.';
    final b = BankSmsParser.parse(noDate,
        sender: 'ALEXBANK', family: 'alexbank')!;
    expect(b.whenKnown, isFalse, reason: 'وقت القراءة مش وقت الوصول');
  });

  test('559 التخزين بيحفظ إن الوقت مش معروف', () {
    const noDate = 'تم خصم مبلغ EGP 120.00 من حسابك رقم 2001.';
    final b = BankSmsParser.parse(noDate,
        sender: 'ALEXBANK', family: 'alexbank')!;
    final back = BankSms.fromJson(b.toJson())!;
    expect(back.whenKnown, isFalse);
    // والرسالة القديمة اللي فيها تاريخ بتفضل معروفة
    final known = BankSmsParser.parse(_body,
        sender: 'ALEXBANK', family: 'alexbank', arrivedAt: _arrived)!;
    expect(BankSms.fromJson(known.toJson())!.whenKnown, isTrue);
  });

  testWidgets('559 الشيت بيعرض الوقت الحقيقي، و«مش معروف» لو مش معروف',
      (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    final known = BankSmsParser.parse(_body,
        sender: 'ALEXBANK', family: 'alexbank', arrivedAt: _arrived)!;
    await t.pumpWidget(_app(SmsReviewSheet(item: known)));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    // (562) الشكل الجديد: اسم الشهر وترتيب اللغة.
    uiLang = 'ar';
    digitStyle = 'western';
    expect(find.textContaining('25 ديسمبر 2026'), findsOneWidget);
    expect(find.textContaining('2025'), findsNothing);

    const noDate = 'تم خصم مبلغ EGP 120.00 من حسابك رقم 2001.';
    final unknown = BankSmsParser.parse(noDate,
        sender: 'ALEXBANK', family: 'alexbank')!;
    await t.pumpWidget(_app(SmsReviewSheet(item: unknown)));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.textContaining(const Tr('ar').t('sms_when_unknown')),
        findsOneWidget);
  });

  test('559 الرسالة المعلّقة بتوصل لوقت وصولها', () {
    final b = BankSmsParser.parse(_body,
        sender: 'ALEXBANK', family: 'alexbank', arrivedAt: _arrived)!;
    final p = SmsPending.tx(b);
    expect(p.when, _arrived);
    expect(SmsPending.fromJson(p.toJson())!.when, _arrived);
  });
}
