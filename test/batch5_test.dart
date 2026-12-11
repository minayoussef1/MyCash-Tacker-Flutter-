import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/sms/sms_unread.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/util/format.dart';

const MethodChannel _pp = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('287 parseAmount', () {
    test('a pasted thousands separator does not divide by 1000', () {
      expect(parseAmount('1,200'), 1200);
      expect(parseAmount('12,5'), 12.5);
      expect(parseAmount('1,200.50'), 1200.5);
      expect(parseAmount('1.200,50'), 1200.5);
      expect(parseAmount('١٢٫٥'), 12.5);
      expect(parseAmount('١,٢٠٠'), 1200);
      expect(parseAmount('500'), 500);
    });
  });

  group('286 wiping all data', () {
    late Directory tmp;
    late File img;
    late File voice;

    setUp(() async {
      tmp = Directory.systemTemp.createTempSync('mycash_wipe');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_pp, (call) async => tmp.path);
      img = File('${tmp.path}/receipts/r1.jpg')..createSync(recursive: true);
      voice = File('${tmp.path}/voice/v1.m4a')..createSync(recursive: true);
      img.writeAsBytesSync([1, 2, 3]);
      voice.writeAsBytesSync([4, 5, 6]);
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_pp, null);
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    test('the data comes back on undo, the attachments do not', () async {
      final n = AppNotifier(AppData(
        settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
        tx: [
          Tx(
            id: 'a',
            type: 'expense',
            amt: 100,
            date: '2026-12-01',
            w: 'w1',
            extra: {'img': img.path, 'voice': voice.path},
          ),
        ],
        wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
        rest: const {'lockMode': 'pin', 'pinH': 'x'},
      ));

      await n.wipeAll();

      expect(n.state.tx, isEmpty);
      expect(n.state.wallets, isEmpty);
      expect(n.state.rest['lockMode'], isNull, reason: 'the lock goes with the data');
      expect(img.existsSync(), isFalse);
      expect(voice.existsSync(), isFalse);

      n.undoLast();

      expect(n.state.tx.length, 1, reason: 'the ledger comes back');
      expect(n.state.wallets.length, 1);
      expect(n.state.rest['lockMode'], 'pin');
      // ده الفرق اللي لازم يبان للمستخدم: الحركة رجعت، الملف مش رجع
      expect(img.existsSync(), isFalse);
      expect(voice.existsSync(), isFalse);
    });
  });

  group('288 messages we could not read', () {
    AppNotifier fresh() => AppNotifier(AppData(
          settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
          tx: const [],
          wallets: const [],
          rest: const {},
        ));

    test('keeps the newest 20 and drops the oldest', () {
      final n = fresh();
      for (var i = 0; i < 25; i++) {
        SmsUnread.add(n, n.state, [
          {'s': 'ALEXBANK', 't': i}
        ]);
      }
      final list = SmsUnread.all(n.state);
      expect(list.length, 20);
      expect(list.first['t'], 24, reason: 'newest first');
      expect(list.last['t'], 5, reason: 'the five oldest fell off');
    });

    test('ignore drops one, clear empties the list', () {
      final n = fresh();
      SmsUnread.add(n, n.state, [
        {'s': 'ALEXBANK', 't': 1},
        {'s': 'Vodafone', 't': 2},
      ]);
      SmsUnread.drop(n, n.state, 0);
      expect(SmsUnread.all(n.state).single['s'], 'Vodafone');
      SmsUnread.clear(n);
      expect(SmsUnread.all(n.state), isEmpty);
    });

    test('wiping all data takes the unread messages with it', () async {
      final n = fresh();
      SmsUnread.add(n, n.state, [
        {'s': 'ALEXBANK', 't': 1}
      ]);
      await n.wipeAll();
      expect(SmsUnread.all(n.state), isEmpty);
      expect(n.state.rest['smsUnread'], isNull);
    });
  });

  group('294 no message text is stored', () {
    test('an unread entry holds the sender and the time only', () {
      final n = AppNotifier(AppData(
        settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
        tx: const [],
        wallets: const [],
        rest: const {},
      ));
      SmsUnread.add(n, n.state, [
        {'s': 'ALEXBANK', 't': 1765000000000}
      ]);
      final row = SmsUnread.all(n.state).single;
      expect(row.keys.toSet(), {'s', 't'});
      expect(row.containsKey('x'), isFalse);
      expect('${row.values.join(' ')}'.contains('تم'), isFalse,
          reason: 'nothing from the body');
    });
  });
}
