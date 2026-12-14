import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/plan_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/store.dart';

/// (306) سلامة البيانات: فشل الحفظ مايتاكلش في السكوت، والملف التالف مايتستبدلش
/// بملف فاضي، والعمليات المدمّرة ليها تراجع.
AppData _data({
  List<Tx> tx = const [],
  Map<String, dynamic> rest = const {},
}) =>
    AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: tx,
      wallets: const [],
      rest: rest,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('mycash306');
    Store.resetForTest();
    undoEntry.value = null;
  });

  tearDown(() {
    Store.resetForTest();
    undoEntry.value = null;
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('فشل الحفظ', () {
    test('بيرجّع false وبيسجّل الحالة، مش بيبلع الخطأ', () async {
      // مجلد مش موجود كـ مجلد: مسار جواه ملف عادي، فأي كتابة جواه بتفشل
      final blocker = File('${tmp.path}/not_a_dir')..writeAsStringSync('x');
      Store.dirOverride = Directory(blocker.path);

      final ok = await Store.saveNow(_data());

      expect(ok, isFalse, reason: 'الحفظ المفشول مايرجعش نجاح');
      expect(storeHealth.value.fault, StoreFault.saveFailed);
      expect(storeHealth.value.attempts, greaterThan(0));
      expect(storeHealth.value.ok, isFalse);
    });

    test('الحفظ الناجح بيرجّع true وبيشيل العلم', () async {
      Store.dirOverride = tmp;
      expect(await Store.saveNow(_data()), isTrue);
      expect(storeHealth.value.ok, isTrue);
      expect(File('${tmp.path}/mycash.json').existsSync(), isTrue);
    });

    test('writeProfile بترجّع false بدل ما ترمي', () async {
      final blocker = File('${tmp.path}/not_a_dir2')..writeAsStringSync('x');
      Store.dirOverride = Directory(blocker.path);
      expect(await Store.writeProfile('p1', _data()), isFalse);
      expect(storeHealth.value.fault, StoreFault.saveFailed);
    });
  });

  group('ملف تالف', () {
    test('بيتحفظ في .bad ومابيتستبدلش بفاضي', () async {
      final f = File('${tmp.path}/mycash.json')..writeAsStringSync('{مش json');
      Store.dirOverride = tmp;

      final d = await Store.load();

      expect(d.tx.isEmpty, isTrue);
      expect(storeHealth.value.fault, StoreFault.loadCorrupt);
      expect(storeHealth.value.blocked, isFalse);
      expect(storeHealth.value.badPath, isNotNull);
      // النص القديم زي ما هو في مكانه الآمن
      expect(File('${tmp.path}/mycash.json.bad').readAsStringSync(), '{مش json');
      expect(f.existsSync(), isFalse, reason: 'الملف التالف اتنقل، مش اتمسح');
    });

    test('لو مقدرناش ننقله: الحفظ بيقفل والملف بيفضل زي ما هو', () async {
      final f = File('${tmp.path}/mycash.json')..writeAsStringSync('{مش json');
      // مكان النسخة الآمنة مشغول بمجلد، فالنقل والنسخ بيفشلوا
      Directory('${tmp.path}/mycash.json.bad').createSync();
      Store.dirOverride = tmp;

      await Store.load();
      expect(storeHealth.value.fault, StoreFault.loadCorrupt);
      expect(storeHealth.value.blocked, isTrue);
      expect(Store.writeBlocked, isTrue);

      final ok = await Store.saveNow(_data());
      expect(ok, isFalse);
      expect(f.readAsStringSync(), '{مش json',
          reason: 'الملف التالف مايتكتبش فوقه بيانات فاضية');
    });

    test('«ابدأ فاضي» بيفك القفل ويكتب', () async {
      final f = File('${tmp.path}/mycash.json')..writeAsStringSync('{مش json');
      Directory('${tmp.path}/mycash.json.bad').createSync();
      Store.dirOverride = tmp;
      await Store.load();
      expect(Store.writeBlocked, isTrue);

      final ok = await Store.startFresh(_data());

      expect(ok, isTrue);
      expect(Store.writeBlocked, isFalse);
      expect(storeHealth.value.ok, isTrue);
      expect(f.readAsStringSync(), isNot('{مش json'));
      expect(f.readAsStringSync(), contains('"cur"'));
    });
  });

  group('تراجع العمليات المدمّرة', () {
    test('حذف تصنيف بيرجّع الحركات والميزانية', () {
      final n = AppNotifier(_data(
        tx: [
          const Tx(id: '1', type: 'expense', cat: 'قهوة', amt: 25, date: '2026-03-01'),
          const Tx(id: '2', type: 'expense', cat: 'سوبر', amt: 40, date: '2026-03-02'),
        ],
        rest: {
          'budgets': {'قهوة': 100, 'سوبر': 200},
        },
      ));

      n.deleteCat('قهوة');

      expect(n.state.tx.first.cat, isNot('قهوة'));
      expect((n.state.rest['budgets'] as Map).containsKey('قهوة'), isFalse);
      expect(undoEntry.value?.label, 'undo_cat');

      n.undoLast();

      expect(n.state.tx.first.cat, 'قهوة');
      expect((n.state.rest['budgets'] as Map)['قهوة'], 100);
      expect(n.state.tx.length, 2);
      expect(undoEntry.value, isNull);
    });

    test('مسح الرسائل المعلّقة بيرجع بالتراجع', () {
      final n = AppNotifier(_data(rest: {
        'smsPending': [
          {'pid': 'a', 'amt': 100},
          {'pid': 'b', 'amt': 200},
        ],
      }));

      n.smsClear();
      expect((n.state.rest['smsPending'] as List).isEmpty, isTrue);
      expect(undoEntry.value?.label, 'undo_sms_clear');

      n.undoLast();
      expect((n.state.rest['smsPending'] as List).length, 2);
    });

    test('مسح هدف بيرجع الهدف والعملية اللي اتشالت', () {
      final g = Goal.fromJson({'id': 'g1', 'name': 'سفر', 'target': 1000});
      final n = AppNotifier(_data(
        tx: [
          const Tx(id: '1', type: 'save', amt: 200, date: '2026-03-01', goal: 'g1'),
        ],
        rest: {
          'goals': [g.toJson()],
        },
      ));

      n.delGoal(g, 200);
      expect((n.state.rest['goals'] as List).isEmpty, isTrue);
      expect(n.state.tx.length, 2, reason: 'عملية سحب للفلوس اللي اتدخرت');
      expect(undoEntry.value?.label, 'undo_goal');

      n.undoLast();
      expect((n.state.rest['goals'] as List).length, 1);
      expect(n.state.tx.length, 1);
    });

    test('تجاهل رسالة بيرجعها هي وقايمة اللي اتشاف', () {
      final n = AppNotifier(_data(rest: {
        'smsPending': [
          {'pid': 'a', 'amt': 100},
        ],
        'smsSeen': <String>[],
      }));

      n.smsDismiss('a');
      expect((n.state.rest['smsPending'] as List).isEmpty, isTrue);
      expect(undoEntry.value?.label, 'undo_sms_dismiss');

      n.undoLast();
      expect((n.state.rest['smsPending'] as List).length, 1);
    });

    test('حذف مصدر رسائل بيرجع بالتراجع', () {
      final n = AppNotifier(_data(rest: {
        'smsSenders': [
          {'name': 'CIB', 'type': 'bank'},
          {'name': 'Vodafone', 'type': 'wallet'},
        ],
      }));

      n.delSmsSource('CIB');
      expect((n.state.rest['smsSenders'] as List).length, 1);
      expect(undoEntry.value?.label, 'undo_sms_src');

      n.undoLast();
      expect((n.state.rest['smsSenders'] as List).length, 2);
    });
  });
}
