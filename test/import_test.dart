import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/storage/backup.dart';

Map<String, dynamic> _ledger({int tx = 3, bool full = true}) => {
      'tx': [
        for (var i = 0; i < tx; i++)
          {
            'id': 't$i',
            'type': 'expense',
            'cat': i.isEven ? 'أكل' : 'قهوة',
            'amt': 10 + i,
            'date': '2026-12-0${i + 1}',
            't': 100 + i,
          },
      ],
      'wallets': [
        {'id': 'w1', 'name': 'محفظتي', 'open': 100},
      ],
      if (full) 'settings': {'cur': 'ج.م', 'lang': 'ar', 'done': true},
      if (full) 'rest': <String, dynamic>{},
    };

void main() {
  test('import: a normal backup is read and counted', () {
    final r = Backup.readText(jsonEncode(_ledger()));
    expect(r.ok, isTrue);
    expect(r.kind, ImportKind.ok);
    expect(r.older, isFalse);
    expect(r.data!.tx.length, 3);
    expect(r.data!.wallets.length, 1);
  });

  test('import: an empty file is its own kind', () {
    expect(Backup.readText('').kind, ImportKind.empty);
    expect(Backup.readText('   \n ').kind, ImportKind.empty);
  });

  test('import: damaged JSON is corrupt, not a silent empty app', () {
    expect(Backup.readText('{oops').kind, ImportKind.corrupt);
    expect(Backup.readText('{"tx": [').kind, ImportKind.corrupt);
  });

  test('import: a file of another type is rejected as wrong type', () {
    expect(Backup.readText('[1,2,3]').kind, ImportKind.wrongType);
    expect(Backup.readText('{"hello":"world"}').kind, ImportKind.wrongType);
    expect(Backup.readText('{"tx":"not a list"}').kind, ImportKind.wrongType);
    expect(Backup.readText('just some text').kind, ImportKind.corrupt);
  });

  test('import: an older backup is read and flagged', () {
    final r = Backup.readText(jsonEncode(_ledger(full: false)));
    expect(r.ok, isTrue);
    expect(r.older, isTrue);
    expect(r.data!.tx.length, 3);
  });

  test('import: a backup with attachments still parses its ledger', () {
    final m = _ledger();
    m['files'] = {'a.png': 'AAAA'};
    final r = Backup.readText(jsonEncode(m));
    expect(r.ok, isTrue);
    expect(r.data!.tx.length, 3);
  });
}
