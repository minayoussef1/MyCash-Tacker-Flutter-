/// (558) أسباب إن المحلّل ميقدرش يقرا رسالة بنك/فاتورة.
///
/// الأكواد دي مش تخمين: كل واحد بيتحط في المكان اللي المحلّل بيرجع فيه `null`
/// فعلاً (شوف `BankSmsParser.parse` و`BillSmsParser.parse` و`GenericSmsParser`)،
/// و`sms_auto` بيخزنه مع الرسالة عشان الشاشة تقول السبب الحقيقي بعدين.
///
/// القاعدة: مفيش كود عام بيغطي كل حاجة. لو السبب مش معروف فعلًا، الكود
/// بيبقى [unknown] والجملة بتقول كده بصراحة بدل كلمة مطاطة.
abstract final class SmsFail {
  /// مفيش مبلغ في الرسالة خالص.
  static const amount = 'amount';

  /// المبلغ اتلقى، بس مفيش كلمة تقول داخلة ولا خارجة.
  static const direction = 'direction';

  /// الرسالة مش حركة فلوس: كود تحقق، إعلان، أو تأكيد.
  static const notMoney = 'notmoney';

  /// الرسالة قصيرة أوي، مفيش فيها حاجة تتقرا.
  static const short = 'short';

  /// فيه تاريخ، بس الأرقام مش تاريخ صحيح.
  static const date = 'date';

  /// رسالة فاتورة بصيغة مش مفهومة (مفيش «فاتورة» + «بمبلغ»).
  static const billShape = 'bill_shape';

  /// فاتورة من غير مبلغ.
  static const billAmount = 'bill_amount';

  /// فاتورة من غير رقم خط/حساب نربطها بيه.
  static const billLine = 'bill_line';

  /// مقدرناش نحدد السبب.
  static const unknown = 'unknown';

  /// كل الأكواد اللي الشاشة بتعرف تشرحها.
  static const List<String> all = [
    amount,
    direction,
    notMoney,
    short,
    date,
    billShape,
    billAmount,
    billLine,
    unknown,
  ];

  /// كود السبب → مفتاح الجملة اللي المستخدم بيقراها.
  static String keyOf(String? code) {
    switch (code) {
      case amount:
        return 'unread_r_amount';
      case direction:
        return 'unread_r_direction';
      case notMoney:
        return 'unread_r_notmoney';
      case short:
        return 'unread_r_short';
      case date:
        return 'unread_r_date';
      case billShape:
        return 'unread_r_bill_shape';
      case billAmount:
        return 'unread_r_bill_amount';
      case billLine:
        return 'unread_r_bill_line';
      default:
        return 'unread_r_unknown';
    }
  }

  /// الرسائل المحفوظة قبل (558) ملهاش كود — بتتقرا [unknown] مش بتتكسر.
  static String of(Map<String, dynamic> m) {
    final r = '${m['r'] ?? ''}';
    return all.contains(r) ? r : unknown;
  }
}
