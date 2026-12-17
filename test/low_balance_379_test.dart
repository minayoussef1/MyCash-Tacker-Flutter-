import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/util/format.dart';

/// (379) تنبيه «المتاح قل»: مرة واحدة عند كل عبور، وبيتصفّر فوق الحد.
AppData _data({int lowBal = 0}) {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(
          id: 'i1',
          type: 'income',
          cat: 'مرتب',
          amt: 1000,
          note: 'مرتب',
          date: d(5),
          t: 600,
          w: 'w1'),
      Tx(
          id: 'e1',
          type: 'expense',
          cat: 'أكل',
          amt: 600,
          note: 'سوبر ماركت',
          date: d(1),
          t: 600,
          w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 0)],
    rest: {'lowBal': lowBal},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('379 من غير حد: مفيش تنبيه ومفيش علم', () {
    final n = AppNotifier(_data());
    expect(n.state.rest['lowBalFired'], isNull);
  });

  test('379 المتاح تحت الحد: تنبيه مرة واحدة بس', () {
    // المتاح = ١٠٠٠ − ٦٠٠ = ٤٠٠، والحد ٥٠٠
    final n = AppNotifier(_data(lowBal: 500));
    expect(n.state.rest['lowBalFired'], isTrue);
    // فحص تاني وهو لسه تحت الحد: مفيش تنبيه جديد والعلم زي ما هو
    n.checkLowBal();
    expect(n.state.rest['lowBalFired'], isTrue);
  });

  test('379 رجع فوق الحد: العلم بيتصفّر والتنبيه يرجع تاني لو نزل', () {
    final n = AppNotifier(_data(lowBal: 500));
    expect(n.state.rest['lowBalFired'], isTrue);
    // الحد بقى ١٠٠ → المتاح ٤٠٠ فوقه
    n.setRest('lowBal', 100);
    expect(n.state.rest['lowBalFired'], isFalse);
    // ونزل تاني → تنبيه جديد
    n.setRest('lowBal', 500);
    expect(n.state.rest['lowBalFired'], isTrue);
  });

  test('379 صفر = مقفول', () {
    final n = AppNotifier(_data(lowBal: 500));
    expect(n.state.rest['lowBalFired'], isTrue);
    n.setRest('lowBal', 0);
    expect(n.state.rest['lowBalFired'], isFalse);
  });

  test('379 setLowBal: السالب بيبقى صفر، والفحص بيمشي مع التغيير', () {
    final n = AppNotifier(_data());
    expect(n.state.rest['lowBal'], 0);
    n.setLowBal(-50);
    expect(n.state.rest['lowBal'], 0);
    n.setLowBal(500);
    expect(n.state.rest['lowBal'], 500);
    expect(n.state.rest['lowBalFired'], isTrue);
  });
}
