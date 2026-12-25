// (559) نص رسائل البنك اللي مقدرناش نقراها بيفضل على التليفون: أي نسخة
// بتطلع من التطبيق (درايف مشفّر، ملف، كليبورد) بتشيل النص وبتسيب المرسل
// والوقت والسبب. الاختبارات هنا بتحرس الحد ده.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/sms_unread.dart';
import 'package:mycash/core/storage/backup.dart';

const _text = 'تم خصم 505.00 ج.م من حسابك رقم 4471 بكارت فيزا، الرصيد 561.89';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 9000)],
      rest: {
        'tourDone': true,
        SmsUnread.key: [
          {'s': 'ALEXBANK', 't': 1766570000000, 'r': 'amount', 'b': _text},
        ],
      },
    );

Map<String, dynamic> _rowOf(String json) {
  final j = jsonDecode(json) as Map<String, dynamic>;
  final list = j[SmsUnread.key] as List;
  return Map<String, dynamic>.from(list.first as Map);
}

void main() {
  test('559 النسخة مفيش فيها نص الرسالة خالص', () {
    final out = Backup.exportJson(_data());
    expect(out.contains('4471'), isFalse, reason: 'رقم الكارت جوه النص');
    expect(out.contains('561.89'), isFalse, reason: 'الرصيد جوه النص');
    expect(out.contains(_text), isFalse);
  });

  test('559 نفس النسخة فيها المرسل والوقت والسبب', () {
    final row = _rowOf(Backup.exportJson(_data()));
    expect(row['s'], 'ALEXBANK');
    expect(row['t'], 1766570000000);
    expect(row['r'], 'amount');
    expect(row.containsKey(SmsUnread.bodyKey), isFalse);
  });

  test('559 النسخة الكاملة (اللي بتروح الدرايف والملف) كمان من غير نص', () async {
    final out = await Backup.exportFull(_data());
    expect(out.contains(_text), isFalse);
    final row = _rowOf(out);
    expect(row['s'], 'ALEXBANK');
    expect(row['r'], 'amount');
    expect(row.containsKey(SmsUnread.bodyKey), isFalse);
  });

  test('559 التخزين على التليفون لسه فيه النص قبل النسخة وبعدها', () async {
    final d = _data();
    await Backup.exportFull(d);
    Backup.exportJson(d);
    final onPhone = (d.rest[SmsUnread.key] as List).first as Map;
    expect(onPhone[SmsUnread.bodyKey], _text,
        reason: 'التصدير مابيمسحش اللي على الجهاز');
    expect(SmsUnread.bodyOf(Map<String, dynamic>.from(onPhone)), _text);
  });

  test('559 الاسترجاع بيرجّع صفوف من غير نص، والشيت بيعرف يقول كده', () {
    final back = Backup.parse(Backup.exportJson(_data()));
    expect(back, isNotNull);
    final rows = back!.rest[SmsUnread.key] as List;
    expect(rows.length, 1);
    final row = Map<String, dynamic>.from(rows.first as Map);
    expect(row['s'], 'ALEXBANK');
    expect(row['t'], 1766570000000);
    expect(row['r'], 'amount');
    expect(SmsUnread.bodyOf(row), isEmpty,
        reason: 'الشيت بيعرض «النص مش موجود» لما النص فاضي');
  });

  test('559 حارس: أي مفتاح جديد في الصف لازم ياخد قرار', () {
    final keys = SmsUnread.entry('X', 'y', 'amount').keys.toSet();
    final decided = {...SmsUnread.exportKeys, SmsUnread.bodyKey};
    expect(keys.difference(decided), isEmpty,
        reason: 'مفتاح جديد في صف الرسالة من غير قرار: يطلع في النسخة ولا لأ؟ '
            'ضيفه في SmsUnread.exportKeys لو بيطلع، أو استثنيه صريح.');
    expect(keys.contains(SmsUnread.bodyKey), isTrue);
    expect(SmsUnread.exportKeys.contains(SmsUnread.bodyKey), isFalse,
        reason: 'النص مابيطلعش من الجهاز');
  });

  test('559 حارس: النص بيتقص عند الحد ومابيتخزنش أطول منه', () {
    final long = 'ا' * 900;
    final row = SmsUnread.entry('X', long, 'short');
    expect((row[SmsUnread.bodyKey] as String).length, SmsUnread.bodyMax);
  });
}
