// (484) صفحة تفاصيل التحويل: طرفين، من غير نوع متكرر ولا فئة ولا شرطة.
//   flutter test test/tx_detail_transfer_484_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/tx_detail.dart';

const _tr = Tr('ar');

AppData _data() {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'a3', type: 'transfer', amt: 96, date: d0, t: 656, w: 'w1', w2: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'Cash', open: 4200),
      Wallet(id: 'w2', name: 'Bank', open: 2000),
    ],
    rest: const {'tourDone': true},
  );
}

Widget _app(Widget home, AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: _tr,
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: ColoredBox(
              color: Pal.light.page,
              child: DefaultTextStyle.merge(
                style: TextStyle(
                    fontFamily: 'PingAR',
                    color: Pal.light.text,
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
        ),
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
    final ic = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/CupertinoIcons.ttf').readAsBytesSync())));
    await ic.load();
    final mi = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
    await mi.load();
  });

  testWidgets('484 تفاصيل التحويل بتقول الطرفين', (t) async {
    final d = _data();
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(TxDetailPage(tx: d.tx.first, cur: 'ج.م'), d));
    await t.pump(const Duration(milliseconds: 400));

    // النوع مكتوب مرة واحدة: العنوان. مفيش صف «النوع» ولا سطر تحتاني بيكرره.
    expect(find.text(_tr.t('type_transfer')), findsOneWidget);
    expect(find.text(_tr.t('tx_type')), findsNothing,
        reason: 'التحويل مالوش صف نوع، العنوان بيقول تحويل');

    // الطرفين
    expect(find.text(_tr.t('from')), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text(_tr.t('to')), findsOneWidget);
    expect(find.text('Bank'), findsOneWidget);

    // مفيش فئة ولا شرطة
    expect(find.text(_tr.t('category')), findsNothing);
    final dashes = t
        .widgetList<Text>(find.byType(Text))
        .where((x) => (x.data ?? '').trim() == '-')
        .length;
    expect(dashes, 0, reason: 'صف فاضي بشّرطة ممنوع');

    // المبلغ من غير سالب
    final neg = t
        .widgetList<Text>(find.byType(Text))
        .where((x) => (x.data ?? '').startsWith('-'))
        .length;
    expect(neg, 0, reason: 'التحويل مش مصروف: ممنوع سالب');
  });
}
