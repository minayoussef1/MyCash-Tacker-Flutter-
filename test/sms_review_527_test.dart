import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/sms_ask.dart';
import 'package:mycash/core/sms/sms_review.dart';
import 'package:mycash/core/state/app_state.dart';

// (527) مراجعة أول تشغيل: التجميع من غير تليفون، وسقف الاقتراحات.
// القواعد اللي بتتحرس هنا:
//   • صف واحد لكل مرسل، وعدد الرسايل، وآخر تاريخ.
//   • الرصيد من أحدث رسالة فيها رصيد — مش من أول واحدة.
//   • المرسل اللي المستخدم شاله مش بيرجع.
//   • المرسل اللي مش متعرّف بيتعلّم «مش متأكد».
//   • اقتراح المرسل المجهول: ١٠ بالكتير، أول ٨٠ حرف، ومفيش تكرار.

AppData _d({List<dynamic> dismissed = const []}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: {
        'smsSenders': const [
          {'name': 'ALEXBANK', 'type': 'bank'},
        ],
        if (dismissed.isNotEmpty) 'smsDismissed': dismissed,
      },
    );

Map<String, dynamic> _m(String sender, String body, int ts) =>
    {'sender': sender, 'body': body, 'ts': ts};

void main() {
  test('527 صف لكل مرسل + العدد + آخر تاريخ', () {
    final rows = SmsReview.aggregate(_d(), [
      _m('ALEXBANK', 'تم خصم 100 ج.م', 1000),
      _m('ALEXBANK', 'تم خصم 250 ج.م', 2000),
      _m('CIB', 'تم خصم 40 ج.م', 1500),
    ]);
    expect(rows.length, 2);
    final alex = rows.firstWhere((r) => r.sender == 'ALEXBANK');
    expect(alex.count, 2);
    expect(alex.last.millisecondsSinceEpoch, 2000);
  });

  test('527 الرصيد من أحدث رسالة فيها رصيد', () {
    final rows = SmsReview.aggregate(_d(), [
      _m('ALEXBANK', 'تم خصم 100 ج.م الرصيد 900 ج.م', 1000),
      _m('ALEXBANK', 'تم خصم 250 ج.م', 2000),
      _m('ALEXBANK', 'تم خصم 50 ج.م الرصيد 850 ج.م', 3000),
    ]);
    final alex = rows.first;
    expect(alex.balance, 850);
    expect(alex.balanceAt!.millisecondsSinceEpoch, 3000);
  });

  test('527 مرسل مش معروف: بيتعلّم مش متأكد ومش بيتبلع', () {
    final rows = SmsReview.aggregate(_d(), [
      _m('123456', 'تم خصم 40 ج.م من حسابك', 1000),
    ]);
    expect(rows.length, 1);
    expect(rows.first.known, isFalse);
    expect(rows.first.type, 'bank');
  });

  test('527 المرسل اللي اتشال مش بيرجع', () {
    final rows = SmsReview.aggregate(
        _d(dismissed: ['CIB']), [_m('CIB', 'تم خصم 40 ج.م', 1000)]);
    expect(rows, isEmpty);
  });

  test('527 اقتراح المرسل: سقف ١٠، ٨٠ حرف، ومفيش تكرار', () {
    final d = _d();
    final n = AppNotifier(d);
    final long = 'ا' * 200;
    for (var i = 0; i < 12; i++) {
      SmsAsk.add(n, n.state, 'num$i', long);
    }
    expect(SmsAsk.all(n.state).length, 10);
    expect('${SmsAsk.all(n.state).first['b']}'.length, 80);
    // نفس المرسل تاني: مبيتكررش
    final before = SmsAsk.all(n.state).length;
    SmsAsk.add(n, n.state, 'num0', 'تم خصم 5 ج.م');
    expect(SmsAsk.all(n.state).length, before);
  });
}
