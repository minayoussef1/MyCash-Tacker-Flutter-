// (567) المستخرج العام: المبلغ والاتجاه والرصيد من المفردات المشتركة بين البنوك
// المصرية، عربي وإنجليزي وأرقام عربية — مش قالب لكل بنك.
//
// كل حالة فشل مكتوب جنبها **ليه** المفروض تفشل، عشان لو الرسالة اتقريت غلط
// يبان إن السبب في المحلّل مش في التست.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/sms/bank_sms.dart';
import 'package:mycash/core/sms/sms_detect.dart';
import 'package:mycash/core/sms/sms_extract.dart';
import 'package:mycash/core/sms/sms_fail.dart';

/// قراءة عبر القالب (لو المصدر معروف) أو العام.
/// نفس مسار التطبيق: قالب المصدر لو معروف، وبعده المفكّك العام في الوضع
/// الصارم (زي `SmsRoute.parseAutoParsed`).
BankSms? _p(String body,
    {String? sender,
    String? family,
    DateTime? arrived,
    void Function(String)? fail}) {
  final fam = family ?? _familyOf(sender);
  if (fam != null) {
    return BankSmsParser.parse(body,
        sender: sender, family: fam, arrivedAt: arrived, fail: fail);
  }
  if (sender != null && !BankSmsParser.isBank(sender)) {
    fail?.call(SmsFail.unknown);
    return null;
  }
  final s = SmsText.prepare(body);
  if (s.length < 12) {
    fail?.call(SmsFail.short);
    return null;
  }
  final p = GenericSmsParser.parse(s, SmsRoute.keyFor(sender ?? 'other'), 'bank',
      now: arrived, strict: true);
  if (!p.ok) fail?.call(p.why);
  return p.tx;
}

String? _familyOf(String? sender) {
  if (sender == null) return null;
  final k = SmsRoute.keyFor(sender);
  return (k == 'alexbank' || k == 'vfcash') ? k : null;
}

void main() {
  group('567 نجاح: أنماط مختلفة', () {
    test('1 ALEXBANK تحويل وارد', () {
      final b = _p(
          'لقد استقبلت تحويل لحظي بمبلغ 1,500.00 جم من AHMED ALI يوم 11/27/26 في 17:12 رقم المعاملة 8f7007ac',
          sender: 'ALEXBANK',
          family: 'alexbank')!;
      expect(b.kind, 'in');
      expect(b.amount, 1500);
      expect(b.party, 'AHMED ALI');
      expect(b.when, DateTime(2026, 11, 27, 17, 12));
    });

    test('2 ALEXBANK تحويل صادر', () {
      final b = _p(
          'قمت بتحويل لحظي بمبلغ 200.00 جم من حسابك 2001 يوم 11/26/26 في 11:00 رقم المعاملة 246b7f6c',
          sender: 'ALEXBANK',
          family: 'alexbank')!;
      expect(b.kind, 'out');
      expect(b.amount, 200);
      expect(b.account, '2001');
    });

    test('3 ALEXBANK سحب من ماكينة + رصيد', () {
      final b = _p(
          'تم خصم مبلغ EGP 505.00 من حسابك من ماكينة السحب HDB-ATM4 يوم 25/11/26 الساعة 17:38. الرصيد الحالي هو EGP 561.89',
          sender: 'ALEXBANK',
          family: 'alexbank')!;
      expect(b.kind, 'atm');
      expect(b.amount, 505);
      expect(b.balance, 561.89);
      expect(b.terminal, 'HDB-ATM4');
      expect(b.when, DateTime(2026, 11, 25, 17, 38));
    });

    test('4 VF-Cash استرداد', () {
      final b = _p(
          'تم استرجاع العملية رقم 026266718257 واسترداد مبلغ 30.34 جنيه من 7assal رصيد محفظتك الحالي: 99.97 تاريخ العملية 13:30 28-11-26',
          sender: 'VF-CASH',
          family: 'vfcash')!;
      expect(b.kind, 'refund');
      expect(b.amount, 30.34);
      expect(b.balance, 99.97);
      expect(b.when, DateTime(2026, 11, 28, 13, 30));
    });

    test('5 VF-Cash تحويل صادر بمصاريف', () {
      final b = _p(
          'تم تحويل 31 جنيه لرقم 01038713459 مصاريف الخدمة 1 جنيه رصيد حسابك في فودافون كاش الحالي 67.97. تاريخ العملية 13:35 28-11-26',
          sender: 'VF-CASH',
          family: 'vfcash')!;
      expect(b.kind, 'out');
      expect(b.amount, 31);
      expect(b.fee, 1);
      expect(b.balance, 67.97);
      expect(b.total, 32, reason: 'الإجمالي = المبلغ + المصاريف');
    });

    test('6 VF-Cash دفع لتاجر', () {
      final b = _p(
          'تم دفع مبلغ 30.34جنية ل7assal. رصيد محفظتك الحالي 69.63 تاريخ العملية 13:29 28-11-26',
          sender: 'VF-CASH',
          family: 'vfcash')!;
      expect(b.kind, 'out');
      expect(b.amount, 30.34);
      expect(b.party, '7assal');
      expect(b.balance, 69.63);
    });

    test('7 NBE إنجليزي: خصم + رصيد متاح', () {
      final b = _p(
          'Dear Customer, your account ****1234 was debited EGP 250.00 on 26/12/26 at 14:05. Available Balance EGP 1,200.50',
          sender: 'NBE')!;
      expect(b.kind, 'out');
      expect(b.amount, 250);
      expect(b.currency, 'EGP');
      expect(b.balance, 1200.50);
      expect(b.when, DateTime(2026, 12, 26, 14, 5));
    });

    test('8 CIB عربي بأرقام هندية وفواصل عربية', () {
      final b = _p(
          'عزيزي العميل، تم خصم مبلغ ٢٥٠٫٥٠ جم من حسابك ١٢٣٤ بتاريخ ٢٦/١٢/٢٠٢٦. الرصيد المتاح ١٬٢٠٠٫٥٠ جم',
          sender: 'CIB')!;
      expect(b.kind, 'out');
      expect(b.amount, 250.50, reason: '٢٥٠٫٥٠ = 250.50');
      expect(b.balance, 1200.50, reason: '١٬٢٠٠٫٥٠ = 1200.50');
      expect(b.when, DateTime(2026, 12, 26));
    });

    test('9 Banque Misr إنجليزي: شراء + BAL', () {
      final b = _p(
          'BM Online: PURCHASE EGP 99.00 AT CARREFOUR ON 26-12-2026. BAL 500.00',
          sender: 'BANQUE MISR')!;
      expect(b.kind, 'out');
      expect(b.amount, 99);
      expect(b.balance, 500);
      expect(b.when, DateTime(2026, 12, 26));
    });

    test('10 InstaPay: استلام + رصيدك', () {
      final b = _p('تم استلام 500.00 ج.م من AHMED عبر انستا باي. رصيدك 3,000.00 ج.م',
          sender: 'INSTAPAY')!;
      expect(b.kind, 'in');
      expect(b.amount, 500);
      expect(b.balance, 3000);
    });

    test('11 رقم بالفاصلة الأوروبية 1.500,00 = 1500', () {
      // ده اللي القارئ القديم بتاع bank_sms (بيشيل الفاصلة بس) كان بيقراه
      // 1.500 → 1.5 أو بيرفضه.
      final b = _p(
          'Your card was debited EUR 1.500,00 at AMAZON on 12/12/26',
          sender: 'HSBC')!;
      expect(b.amount, 1500);
      expect(b.currency, 'EUR');
    });

    test('12 تاريخ بأسماء الشهور + CREDITED', () {
      final b = _p(
          'CREDIT AGRICOLE: Your account was credited EGP 5,000.00 on 28 NOV 2026. BALANCE EGP 12,340.00',
          sender: 'CREDIT AGRICOLE')!;
      expect(b.kind, 'in');
      expect(b.amount, 5000);
      expect(b.balance, 12340);
      expect(b.when, DateTime(2026, 11, 28));
    });

    test('13 عملة غير الجنيه: ما بتتحوّلش', () {
      final b = _p('HSBC: You spent USD 45.00 at NETFLIX on 20/12/26. Balance USD 300.00',
          sender: 'HSBC')!;
      expect(b.amount, 45);
      expect(b.currency, 'USD');
      expect(b.balance, 300);
      expect(b.kind, 'out');
    });

    test('14 اختصارات DR و CR', () {
      final dr = _p('ALERT: DR 120.00 EGP on your card. Date 21/12/26', sender: 'CIB')!;
      expect(dr.kind, 'out');
      final cr = _p('ALERT: CR 120.00 EGP on your card. Date 21/12/26', sender: 'CIB')!;
      expect(cr.kind, 'in');
    });
  });

  group('567 فشل: رسائل مكسورة أو مش حركة', () {
    test('15 كود تحقق فيه مبلغ ← notmoney (مش حركة فلوس)', () {
      String? why;
      final b = _p(
          'كود التحقق الخاص بك هو 483920. مبلغ العملية 100.00 ج.م. لا تشاركه مع أحد',
          sender: 'CIB', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.notMoney);
    });

    test('16 إعلان ملزوق: القطع بيشيل العرض، والباقي من غير مبلغ ← amount', () {
      String? why;
      final b = _p('عرض جديد من البنك: ادفع كل حاجة في أي مكان',
          sender: 'CIB', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.amount, reason: 'بعد القطع مفيش مبلغ خالص');
    });

    test('17 مبلغ من غير كلمة اتجاه ← direction (مش بنخمّن)', () {
      String? why;
      final b = _p('مبلغ 500.00 ج.م في حسابك يوم 26/12/26',
          sender: 'CIB', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.direction);
    });

    test('18 رصيد من غير مبلغ ← amount (الرصيد ما يتقريش مبلغ)', () {
      String? why;
      final b = _p('الرصيد الحالي 1,500.00 ج.م',
          sender: 'CIB', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.amount,
          reason: 'الرقم اللي في الرسالة رصيد، مش حركة');
    });

    test('19 رسالة قصيرة ← short', () {
      String? why;
      final b = _p('تم خصم 5', sender: 'CIB', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.short);
    });

    test('20 تاريخ مستحيل (32/13/26) ← date، والرسالة تروح «مقدرناش نقراها»',
        () {
      String? why;
      final b = _p('تم خصم مبلغ 200.00 ج.م يوم 32/13/26',
          sender: 'ALEXBANK', family: 'alexbank', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.date,
          reason: 'النص مش موثوق فيه، والمستخدم لازم يشوف السبب');
    });

    test('20b نفس القاعدة في المفكّك العام (الوضع الصارم)', () {
      final p = GenericSmsParser.parse(
          'PURCHASE EGP 99.00 AT SHOP ON 32/13/26', 'cib', 'bank',
          strict: true);
      expect(p.ok, isFalse);
      expect(p.why, SmsFail.date);
    });

    test('20c VF بتاريخ مستحيل: السبب بقى date مش unknown', () {
      String? why;
      final b = _p(
          'تم تحويل 31 جنيه لرقم 01038713459 مصاريف الخدمة 1 جنيه رصيد حسابك 67.97. تاريخ العملية 13:35 32-13-26',
          sender: 'VF-CASH', family: 'vfcash', fail: (r) => why = r);
      expect(b, isNull);
      expect(why, SmsFail.date);
    });

    test('21 مرسل مجهول + شكل فلوس ← كارت السؤال', () {
      expect(GenericSmsParser.looksLikeMoney('مبلغ 100.00 ج.م'), isTrue);
      expect(GenericSmsParser.looksLikeMoney('EGP 100.00'), isTrue);
    });

    test('22 مرسل مجهول من غير شكل فلوس ← مش بيتخزن', () {
      expect(GenericSmsParser.looksLikeMoney('أهلاً بيك في خدمة العملاء'), isFalse);
      expect(GenericSmsParser.looksLikeMoney('تم تحديث بياناتك بنجاح'), isFalse);
    });
  });

  group('567 توحيد المسار', () {
    test('23 مرسل كان بيتجاهل قبل وبقى بيتحلل (CIB وNBE)', () {
      // قبل 567 قايمة المرسلين في bank_sms كانت ٥ أسماء، فـCIB كان بيرجع
      // unknown من غير ما يتحلل خالص.
      expect(BankSmsParser.isBank('CIB'), isTrue);
      expect(BankSmsParser.isBank('NBE'), isTrue);
      expect(BankSmsParser.isBank('WE PAY'), isTrue);
      expect(BankSmsParser.isBank('123456'), isFalse);
      // الوضع الصارم بيطلب دليل إنها حركة (تاريخ/مرجع/رصيد) — الرسالة
      // الواقعية فيها تاريخ، والرسالة العريانة بترفض زي ما هي.
      final b = _p('تم خصم مبلغ 100.00 ج.م من حسابك بتاريخ 26/12/2026',
          sender: 'CIB')!;
      expect(b.amount, 100);
      expect(b.kind, 'out');
    });

    test('24 القالب والمفكّك العام بيدّوا نفس النتيجة', () {
      const body = 'تم خصم مبلغ EGP 505.00 من حسابك من ماكينة السحب HDB-ATM4 '
          'يوم 25/11/26 الساعة 17:38. الرصيد الحالي هو EGP 561.89';
      final t = _p(body, sender: 'ALEXBANK', family: 'alexbank')!;
      final g = GenericSmsParser.parse(
          SmsText.prepare(body), 'alexbank', 'bank',
          now: DateTime(2026, 11, 25, 17, 38), strict: true);
      expect(g.ok, isTrue);
      expect(g.tx!.amount, t.amount);
      expect(g.tx!.kind, t.kind);
      expect(g.tx!.balance, t.balance);
    });

    test('25 الأرقام العربية والفارسية والفاصلة العربية', () {
      expect(SmsNum.parse('٢٥٠٫٥٠'), 250.5);
      expect(SmsNum.parse('۱۲۳۴'), 1234);
      expect(SmsNum.parse('1,500.00'), 1500);
      expect(SmsNum.parse('1.500,00'), 1500);
      expect(SmsNum.parse('30,5'), 30.5);
      expect(SmsNum.parse('abc'), isNull);
      expect(SmsText.normalize('مبلغ ١٬٢٠٠٫٥٠'), 'مبلغ 1,200.50');
    });
  });
}
