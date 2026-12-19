// (484) حذف عملية نقل عبر دورة التخزين: حذف -> حفظ -> قراءة تانية.
//   flutter test test/delete_roundtrip_484_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/store.dart';
import 'package:mycash/core/util/format.dart';

AppData _data() {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'a1', type: 'expense', cat: 'مواصلات', note: 'مواصلات الشغل', amt: 46, date: d0, t: 770, w: 'w1'),
      Tx(id: 'a2', type: 'expense', cat: 'أكل', note: 'أكل', amt: 50, date: d0, t: 771, w: 'w1'),
      Tx(id: 'a3', type: 'transfer', amt: 96, date: d0, t: 656, w: 'w1', w2: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'Cash', open: 4200),
      Wallet(id: 'w2', name: 'Bank', open: 2000),
    ],
    rest: const {'tourDone': true},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mycash484');
    Store.resetForTest();
    Store.dirOverride = dir;
  });

  tearDown(() {
    Store.resetForTest();
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('484 حذف عملية نقل ما بترجعش بعد إعادة القراءة', () async {
    final n = AppNotifier(_data());
    await Store.saveNow(n.state);
    final loaded = await Store.load();
    expect(loaded.tx.map((x) => x.id), contains('a3'),
        reason: 'العملية لازم تكون في الملف قبل الحذف');

    // نفس اللي بيحصل في الواجهة: الشاشة بتقرأ من الحالة المحمّلة.
    final n2 = AppNotifier(loaded);
    n2.deleteTx('a3');
    expect(n2.state.tx.map((x) => x.id), isNot(contains('a3')));
    await Store.saveNow(n2.state);

    final again = await Store.load();
    expect(again.tx.map((x) => x.id), isNot(contains('a3')),
        reason: 'بعد إعادة القراءة ممنوع ترجع العملية');
    expect(again.tx.length, 2);
  });

  test('484 التراجع ما بيكررش العملية لو لسه موجودة', () async {
    final n = AppNotifier(_data());
    n.deleteTx('a3');
    expect(n.state.tx.where((x) => x.id == 'a3').length, 0);
    n.undoLast();
    expect(n.state.tx.where((x) => x.id == 'a3').length, 1);
    // ضغطة تراجع تانية بعد ما الشريط اتشال: مفيش تكرار
    n.undoLast();
    expect(n.state.tx.where((x) => x.id == 'a3').length, 1);
  });
}
