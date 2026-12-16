import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/backup.dart';
import 'package:mycash/core/storage/drive_sync.dart';

/// (369) رحلة كاملة على مسار الدرايف: بيانات مليانة -> Backup.exportFull
/// -> تشفير بكلمة سر -> فك التشفير -> Backup.parseFull -> نفس البيانات.
///
/// دي نفس الدالة اللي شاشة النسخ بتستخدمها بالحرف (drive_backup_screen):
/// exportFull -> encryptText -> upload، و download -> decryptText -> parseFull
/// -> restoreData. اللي مش داخل هنا هو طبقة الشبكة (http + GoogleSignIn)،
/// لأنها مش بتتاخد في تست؛ اللي بيتقاس هو اللي بيتحط في السحابة واللي بيتقرا منها.
void main() {
  AppData populated() => AppData(
        settings: const Settings(
          name: 'مينا',
          theme: 'dark',
          lang: 'en',
          cur: 'USD',
          accent: 'custom',
          accC: ['112233', '445566'],
          startDay: 5,
          weekStart: 1,
          tithe: 12.5,
          hide: true,
          done: true,
        ),
        tx: const [
          Tx(
              id: 't1',
              type: 'expense',
              cat: 'أكل',
              amt: 180,
              date: '2026-12-01',
              w: 'cash',
              note: 'غدا',
              payee: 'سوبر ماركت',
              cur: 'USD',
              amtBase: 180),
          Tx(id: 't2', type: 'income', cat: 'شغل', amt: 5000, date: '2026-12-02', w: 'bank'),
        ],
        wallets: const [
          Wallet(id: 'cash', name: 'كاش', open: 1000),
          Wallet(id: 'bank', name: 'البنك', open: 25000),
        ],
        rest: {
          'cats': [
            {'name': 'قهوة', 'icon': '☕', 'color': '8B5CF6', 'type': 'expense'},
            {'name': 'سفر', 'icon': '✈️', 'color': '0EA5E9', 'type': 'expense'},
          ],
          'bills': [
            {'id': 'b1', 'name': 'كهربا', 'amt': 400, 'day': 12, 'on': true},
          ],
          'budgets': [
            {'cat': 'أكل', 'amt': 3000, 'on': true},
          ],
          'rec': [
            {'id': 'r1', 'type': 'expense', 'cat': 'إيجار', 'amt': 6000, 'day': 1, 'on': true},
          ],
          'subs': [
            {'id': 's1', 'name': 'نتفليكس', 'amt': 200, 'every': 30, 'next': '2026-12-20'},
          ],
          'goals': [
            {'id': 'g1', 'name': 'لابتوب', 'target': 40000, 'saved': 5000},
          ],
          'rates': {'USD': 50.0},
          'tourDone': true,
        },
      );

  test('369 رحلة الدرايف: كل حاجة ترجع زي ما كانت', () async {
    final d = populated();
    final plain = await Backup.exportFull(d);
    final envelope = await DriveSync.encryptText(plain, 'كلمة سر 123');
    final back = await DriveSync.decryptText(envelope, 'كلمة سر 123');
    expect(back, isNotNull, reason: 'فك التشفير رجّع null');
    final r = await Backup.parseFull(back!);
    expect(r, isNotNull, reason: 'parseFull رجّع null');

    expect(r!.tx.length, d.tx.length);
    expect(r.wallets.length, d.wallets.length);
    expect(r.wallets.map((w) => w.id).toList(), d.wallets.map((w) => w.id).toList());
    expect(r.tx.first.payee, 'سوبر ماركت');
    expect(r.tx.first.note, 'غدا');
    expect(r.tx.first.cur, 'USD');
    expect(r.tx.last.amt, 5000);

    expect(r.settings.cur, 'USD');
    expect(r.settings.lang, 'en');
    expect(r.settings.name, 'مينا');
    expect(r.settings.theme, 'dark');
    expect(r.settings.startDay, 5);
    expect(r.settings.weekStart, 1);
    expect(r.settings.tithe, 12.5);
    expect(r.settings.accC, ['112233', '445566']);

    for (final k in const ['cats', 'bills', 'budgets', 'rec', 'subs', 'goals']) {
      expect(jsonEncode(r.rest[k]), jsonEncode(d.rest[k]), reason: 'الجزء اللي ضاع: $k');
    }
    expect(r.rest['rates'], d.rest['rates']);

    expect(r.tx.length, 2);
    expect(r.wallets.length, 2);
  });

  test('369 كلمة سر غلط: مفيش استرجاع ومفيش تغيير', () async {
    final d = populated();
    final plain = await Backup.exportFull(d);
    final envelope = await DriveSync.encryptText(plain, 'صح');
    expect(await DriveSync.decryptText(envelope, 'غلط'), isNull);

    final n = AppNotifier(d);
    final before = jsonEncode(n.state.toJson());
    final back = await DriveSync.decryptText(envelope, 'غلط');
    if (back != null) n.restoreData((await Backup.parseFull(back))!);
    expect(jsonEncode(n.state.toJson()), before);
  });

  test('369 نسخة تالفة: parseFull بترفض والحالة زي ما هي', () async {
    final d = populated();
    final plain = await Backup.exportFull(d);
    final cut = plain.substring(0, plain.length ~/ 2);
    expect(await Backup.parseFull(cut), isNull);

    final n = AppNotifier(d);
    final before = jsonEncode(n.state.toJson());
    final parsed = await Backup.parseFull(cut);
    if (parsed != null) n.restoreData(parsed);
    expect(jsonEncode(n.state.toJson()), before, reason: 'الحالة اتغيّرت من نسخة تالفة');
  });

  test('369 الاسترجاع بيحل محل كل حاجة مرة واحدة', () async {
    final target = populated();
    final n = AppNotifier(const AppData(
      settings: Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: [],
      wallets: [],
      rest: {'lockMode': 'pin', 'pinS': 'abc', 'pinH': 'h', 'pinLen': 4},
    ));
    n.restoreData(target);
    expect(n.state.tx.length, target.tx.length);
    expect(n.state.wallets.length, target.wallets.length);
    expect(n.state.settings.cur, 'USD');
    expect(n.state.settings.lang, 'en');
    expect(n.state.rest['lockMode'], 'pin');
    expect(n.state.rest['pinLen'], 4);
    expect(jsonEncode(n.state.rest['cats']), jsonEncode(target.rest['cats']));
  });
}
