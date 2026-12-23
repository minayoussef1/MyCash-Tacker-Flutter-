// (529bb) الإيصال: صورة مصغّرة بمساحة لمس ٤٤ في الصف، وصورة في صفحة التفاصيل.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/attach.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/tx_detail.dart';

const _photo = '/tmp/does-not-exist-receipt.jpg';

final _data = AppData(
  settings: const Settings(lang: 'en', startDay: 1, done: true),
  tx: [
    Tx(
        id: 'p',
        type: 'expense',
        cat: 'Food',
        amt: 62,
        note: 'lunch',
        date: '2026-12-22',
        t: 1,
        w: 'w1',
        extra: const {'img': _photo}),
  ],
  wallets: const [Wallet(id: 'w1', name: 'cash', open: 0)],
  rest: const {},
);

Widget _wrap(Widget child) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(_data))],
      child: MaterialApp(
        builder: (c, w) => Directionality(
          textDirection: TextDirection.ltr,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('en'),
            perf: Perf.low,
            acc: accentPair(_data.settings),
            child: w!,
          ),
        ),
        home: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('529bb the receipt in a row is a 44 pt target that opens the image',
      (t) async {
    await t.pumpWidget(_wrap(AttachIcons(
        extra: const {'img': _photo}, color: Pal.light.mut)));
    await t.pump();

    final thumb = find.byKey(const ValueKey('tx-photo'));
    expect(thumb, findsOneWidget);
    // مساحة اللمس ٤٤×٤٤ مش أيقونة ١٨
    final box = t.getSize(thumb);
    expect(box.width, 44);
    expect(box.height, 44);

    await t.tap(thumb);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    // الإيصال بكامل الشاشة
    expect(find.byType(ImgView), findsOneWidget);
  });

  testWidgets('529bb the photo is on the detail page too', (t) async {
    await t.pumpWidget(_wrap(TxDetailPage(
        tx: _data.tx.first, cur: 'ج.م')));
    await t.pump();

    final pic = find.byKey(const ValueKey('tx-detail-photo'));
    expect(pic, findsOneWidget);

    await t.tap(pic);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(ImgView), findsOneWidget);
  });

  testWidgets('529bb an entry with no photo shows no photo target', (t) async {
    await t.pumpWidget(_wrap(AttachIcons(
        extra: const {}, color: Pal.light.mut)));
    await t.pump();
    expect(find.byKey(const ValueKey('tx-photo')), findsNothing);
  });
}
