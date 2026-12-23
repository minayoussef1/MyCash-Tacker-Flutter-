import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/cats.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';

AppData _d({List<Tx> tx = const [], Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: tx,
      wallets: const [],
      rest: rest,
    );

void main() {
  group('292 user categories', () {
    test('a new category is stored with its icon, colour and type', () {
      final n = AppNotifier(_d());
      n.saveCat(const CatDef(name: 'مصاريف مدرسة', icon: '🎓', color: 'EC4899', type: 'expense'));
      final saved = n.state.rest['cats'] as List;
      expect(saved.length, 1);
      expect((saved.first as Map)['name'], 'مصاريف مدرسة');
      expect((saved.first as Map)['color'], 'EC4899');
    });

    test('renaming rewrites the transactions, the split parts and the budget', () {
      final n = AppNotifier(_d(
        tx: [
          Tx(id: 'a', type: 'expense', cat: 'أقساط', amt: 500, date: '2026-12-01'),
          Tx(
            id: 'b',
            type: 'expense',
            cat: 'أكل',
            amt: 300,
            date: '2026-12-02',
            parts: const [
              TxPart(cat: 'أكل', amt: 100),
              TxPart(cat: 'أقساط', amt: 200),
            ],
          ),
        ],
        rest: {
          'cats': [
            {'name': 'أقساط', 'icon': '🏦', 'type': 'expense'}
          ],
          'budgets': {'أقساط': 1000, 'أكل': 800},
        },
      ));
      n.editCat('أقساط', const CatDef(name: 'أقساط البيت', icon: '🏦', type: 'expense'));
      expect(n.state.tx[0].cat, 'أقساط البيت');
      expect(n.state.tx[1].cat, 'أكل', reason: 'other categories are untouched');
      expect(n.state.tx[1].parts.map((p) => p.cat), ['أكل', 'أقساط البيت']);
      final b = n.state.rest['budgets'] as Map;
      expect(b['أقساط البيت'], 1000);
      expect(b.containsKey('أقساط'), isFalse);
      expect((n.state.rest['cats'] as List).first['name'], 'أقساط البيت');
    });

    test('deleting moves the transactions and the budget, or leaves them uncategorised', () {
      final n = AppNotifier(_d(
        tx: [
          Tx(id: 'a', type: 'expense', cat: 'أقساط', amt: 500, date: '2026-12-01'),
        ],
        rest: {
          'cats': [
            {'name': 'أقساط', 'icon': '🏦'}
          ],
          'budgets': {'أقساط': 1000},
        },
      ));
      n.deleteCat('أقساط', moveTo: 'أخرى');
      expect(n.state.tx.single.cat, 'أخرى');
      expect((n.state.rest['budgets'] as Map)['أخرى'], 1000);
      expect(n.state.rest['cats'], isEmpty);

      final m = AppNotifier(_d(
        tx: [Tx(id: 'b', type: 'expense', cat: 'أقساط', amt: 10, date: '2026-12-01')],
        rest: {
          'cats': [
            {'name': 'أقساط', 'icon': '🏦'}
          ],
        },
      ));
      m.deleteCat('أقساط');
      expect(m.state.tx.single.cat, '');
      expect(m.state.rest['cats'], isEmpty);
    });

    test('the new labels exist in Arabic and in English', () {
      final s = File('lib/core/i18n/strings.dart').readAsStringSync();
      for (final k in [
        'cat_manage',
        'cat_add',
        'cat_name',
        'cat_icon',
        'cat_color',
        'cat_kind',
        'cat_del_q',
        'cat_del_move',
        'cat_del_go',
        'cat_mine',
        'cat_usage',
      ]) {
        expect("'$k':".allMatches(s).length, 4, reason: '$k in ar, en and fr');
      }
    });
  });
}
