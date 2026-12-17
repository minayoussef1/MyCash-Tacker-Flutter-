import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/util/format.dart';

Tx _tx(String id,
        {String type = 'expense',
        num amt = 100,
        String? w,
        String? w2,
        String cur = '',
        num? amtBase}) =>
    Tx(
      id: id,
      type: type,
      amt: amt,
      date: '2026-12-01',
      w: w,
      w2: w2,
      cur: cur,
      amtBase: amtBase,
    );

AppData _data({List<Tx> tx = const [], Map<String, dynamic> rest = const {}}) =>
    AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: tx,
      wallets: const [
        Wallet(id: 'w1', name: 'كاش', open: 1000),
        Wallet(id: 'w2', name: 'بنك', open: 500),
      ],
      rest: rest,
    );

void main() {
  group('283 migration', () {
    test('null wallet becomes the first wallet, orphans become empty', () {
      final d = AppData.fromJson({
        'settings': {'cur': 'ج.م', 'lang': 'ar', 'done': true},
        'wallets': [
          {'id': 'w1', 'name': 'كاش', 'open': 1000},
          {'id': 'w2', 'name': 'بنك', 'open': 500},
        ],
        'tx': [
          {'id': 'a', 'type': 'expense', 'amt': 10, 'date': '2026-12-01'},
          {
            'id': 'b',
            'type': 'expense',
            'amt': 20,
            'date': '2026-12-01',
            'w': 'deleted-wallet',
          },
          {'id': 'c', 'type': 'income', 'amt': 30, 'date': '2026-12-01', 'w': 'w2'},
        ],
        'rest': <String, dynamic>{},
      });
      expect(d.tx[0].w, 'w1', reason: 'legacy null was counted on the first wallet');
      expect(d.tx[1].w, '', reason: 'a wallet that no longer exists leaves no wallet');
      expect(d.tx[2].w, 'w2');
      expect(d.rest['schema'], 3);
      expect(d.rest['cats'], isA<List>());
      expect((d.rest['cats'] as List), isEmpty);
    });

    test('an already migrated file is left alone', () {
      final d = AppData.fromJson({
        'settings': {'cur': 'ج.م', 'lang': 'ar', 'done': true},
        'wallets': [
          {'id': 'w1', 'name': 'كاش', 'open': 0},
        ],
        'tx': [
          {'id': 'a', 'type': 'expense', 'amt': 10, 'date': '2026-12-01', 'w': ''},
        ],
        'rest': {'schema': 3, 'cats': []},
      });
      expect(d.tx[0].w, '');
    });

    test('no wallets at all keeps the transaction unassigned', () {
      final d = AppData.fromJson({
        'settings': {'cur': 'ج.م', 'lang': 'ar', 'done': true},
        'wallets': <dynamic>[],
        'tx': [
          {'id': 'a', 'type': 'expense', 'amt': 10, 'date': '2026-12-01'},
        ],
        'rest': <String, dynamic>{},
      });
      expect(d.tx[0].w, isNull);
    });
  });

  group('283 wallet balances', () {
    test('a transaction belongs to its wallet only', () {
      final tx = [
        _tx('a', amt: 100, w: 'w1'),
        _tx('b', type: 'income', amt: 50, w: 'w2'),
        _tx('c', amt: 999, w: ''),
      ];
      final w1 = const Wallet(id: 'w1', name: 'كاش', open: 1000);
      final w2 = const Wallet(id: 'w2', name: 'بنك', open: 500);
      expect(walletBalance(w1, tx), 900);
      expect(walletBalance(w2, tx), 550);
    });

    test('a transfer leaves one wallet and enters the other', () {
      final tx = [_tx('t', type: 'transfer', amt: 200, w: 'w1', w2: 'w2')];
      expect(walletBalance(const Wallet(id: 'w1', open: 1000), tx), 800);
      expect(walletBalance(const Wallet(id: 'w2', open: 500), tx), 700);
    });

    test('a foreign transaction moves the wallet by its base value', () {
      final tx = [
        _tx('u', amt: 100, w: 'w1', cur: 'USD', amtBase: 4800),
      ];
      expect(walletBalance(const Wallet(id: 'w1', open: 5000), tx), 200);
    });

    test('netOf skips a foreign amount that has no rate', () {
      final tx = [
        _tx('a', amt: 100, w: 'w1'),
        _tx('b', amt: 100, w: 'w1', cur: 'USD'),
        _tx('c', amt: 100, w: 'w1', cur: 'USD', amtBase: 4800),
      ];
      expect(netOf(tx), -4900);
    });
  });

  group('283 money labels', () {
    test('a foreign row shows its own currency and the converted value', () {
      final t = _tx('u', amt: 100, cur: 'USD', amtBase: 4800);
      // (402) moneyLabel بقت بتحمل إشارة العملية من الفورماتر نفسه.
      expect(moneyLabel(t, 'ج.م'), '${signedNum(100, -1)} USD');
      expect(baseLabel(t, 'ج.م'), '4,800 ج.م');
    });

    test('a base-currency row has no second label', () {
      final t = _tx('a', amt: 100);
      expect(moneyLabel(t, 'ج.م'), '${signedNum(100, -1)} ج.م');
      expect(baseLabel(t, 'ج.م'), isNull);
    });

    test('a foreign row with no rate has no converted value', () {
      expect(baseLabel(_tx('u', cur: 'USD'), 'ج.م'), isNull);
    });
  });

  group('283 deleting a wallet with transactions', () {
    test('moving the transactions rewrites both sides, and undo puts it back',
        () {
      fakeAsync((async) {
        final n = AppNotifier(_data(tx: [
          _tx('a', amt: 100, w: 'w1'),
          _tx('t', type: 'transfer', amt: 50, w: 'w1', w2: 'w2'),
          _tx('b', amt: 20, w: 'w2'),
        ]));
        expect(n.walletTxCount('w1'), 2);
        n.deleteWalletMove('w1', 'w2');
        expect(n.state.wallets.map((w) => w.id), ['w2']);
        expect(n.state.tx[0].w, 'w2');
        expect(n.state.tx[1].w, 'w2');
        expect(n.state.tx[1].w2, 'w2');
        expect(n.state.tx[2].w, 'w2');

        n.undoLast();
        expect(n.state.wallets.map((w) => w.id), ['w1', 'w2']);
        expect(n.state.tx[0].w, 'w1');
        expect(n.state.tx[1].w, 'w1');
        expect(n.state.tx[1].w2, 'w2');
      });
    });

    test('keeping the transactions leaves them with no wallet', () {
      fakeAsync((async) {
        final n = AppNotifier(_data(tx: [
          _tx('a', amt: 100, w: 'w1'),
          _tx('b', amt: 20, w: 'w2'),
        ]));
        n.deleteWalletKeep('w1');
        expect(n.state.wallets.map((w) => w.id), ['w2']);
        expect(n.state.tx[0].w, '');
        expect(n.state.tx[1].w, 'w2');
        expect(netOf(n.state.tx), -120,
            reason: 'the amount still counts in the period totals');

        n.undoLast();
        expect(n.state.tx[0].w, 'w1');
      });
    });

    test('an empty wallet still deletes in one step', () {
      fakeAsync((async) {
        final n = AppNotifier(_data(tx: [_tx('b', amt: 20, w: 'w2')]));
        expect(n.walletTxCount('w1'), 0);
        n.deleteWallet('w1');
        expect(n.state.wallets.map((w) => w.id), ['w2']);
      });
    });
  });
}
