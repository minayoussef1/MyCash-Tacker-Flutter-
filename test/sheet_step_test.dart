// (506) شيت جوّه شيت: المنتقي بيبدّل محتوى الشيت بدل ما يفتح شيت تاني فوقه،
// وموضع السكرول بيرجع زي ما كان بعد الرجوع.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_select.dart';
import 'package:mycash/ui/stack_menu.dart';

AppData _data() => const AppData(
      settings: Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: [],
      wallets: [Wallet(id: 'w1', name: 'كاش', open: 1000, extra: {'kind': 'cash'})],
      rest: {'tourDone': true},
    );

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: DefaultTextStyle(
              style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: home,
      ),
    );

String? _picked;

Widget _form() => Builder(builder: (ctx) {
      final t = AppScope.of(ctx).tr.t;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 15; i++)
            SizedBox(height: 40, child: Text('صف $i')),
          IosSelectField<String>(
            title: t('acc_kind'),
            items: const [
              IosSelectItem('wallet', 'محفظة إلكترونية'),
              IosSelectItem('bank', 'حساب بنكي'),
            ],
            current: 'wallet',
            onChanged: (v) => _picked = v,
          ),
          for (var i = 15; i < 30; i++)
            SizedBox(height: 40, child: Text('صف $i')),
          const Text('الرصيد'),
        ],
      );
    });

ScrollPosition _pos(WidgetTester t) => t
    .state<ScrollableState>(find
        .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable))
        .first)
    .position;

void main() {
  testWidgets('506 المنتقي بيبدّل محتوى الشيت ومفيش شيت تاني', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
      _data(),
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showAppSheet(ctx, _form(),
                  fitContent: true, sheetTitle: 'محفظة جديدة'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    // منسكرول الشيت لموضع معروف (السحب بيستهلكه تكبير الشيت أول مرة).
    _pos(t).jumpTo(150);
    await t.pumpAndSettle();
    final before = _pos(t).pixels;
    expect(before, greaterThan(0), reason: 'الشيت لسه ما سكرولش');

    await t.tap(find.byType(IosSelectField<String>));
    await t.pumpAndSettle();
    expect(find.text('حساب بنكي'), findsOneWidget);
    expect(find.text('النوع'), findsOneWidget);
    expect(find.text('محفظة جديدة'), findsOneWidget);
    expect(find.text('الرصيد'), findsNothing);
    expect(find.text('صف 0'), findsNothing);

    await t.tap(find.text('محفظة جديدة'));
    await t.pumpAndSettle();
    expect(find.text('الرصيد'), findsOneWidget);
    expect(_pos(t).pixels, closeTo(before, 1.0),
        reason: 'موضع السكرول رجع زي ما كان');
  });

  testWidgets('506 الاختيار بيرجع للفورم وبيسلّم القيمة', (t) async {
    _picked = null;
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
      _data(),
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showAppSheet(ctx, _form(),
                  fitContent: true, sheetTitle: 'محفظة جديدة'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byType(IosSelectField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('حساب بنكي'));
    await t.pumpAndSettle();
    expect(_picked, 'bank');
    expect(find.text('الرصيد'), findsOneWidget);
    expect(find.text('حساب بنكي'), findsNothing);
  });
}
