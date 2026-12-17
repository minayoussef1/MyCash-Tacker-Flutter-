import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// (412) سحب الرجوع في iOS: الشاشة بتتبع الصباع، وتقدر تلغي في النص.
/// الاختبار ده بيحرس إن ده شغال في إعدادات التطبيق نفسها
/// (CupertinoPageTransitionsBuilder لكل المنصات) — يعني مش محتاجين شريط
/// EdgeBack بتاعنا اللي كان بيستنى 64px وبعدين يعمل pop.
Widget _app(GlobalKey<NavigatorState> nav) => MaterialApp(
      navigatorKey: nav,
      theme: ThemeData(
        useMaterial3: true,
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),
      ),
      home: const Scaffold(body: Text('first')),
    );

Future<void> _drag(WidgetTester t, double distance) async {
  final g = await t.startGesture(const Offset(4, 300));
  await t.pump(const Duration(milliseconds: 20));
  final steps = (distance / 30).round();
  for (var i = 0; i < steps; i++) {
    await g.moveBy(const Offset(30, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await t.pumpAndSettle();
}

void main() {
  testWidgets('412 سحبة كاملة من الطرف بترجّع الصفحة', (t) async {
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(_app(nav));
    nav.currentState!
        .push(CupertinoPageRoute<void>(builder: (_) => const Scaffold(body: Text('second'))));
    await t.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    await _drag(t, 600);
    expect(find.text('second'), findsNothing);
    expect(find.text('first'), findsOneWidget);
  });

  testWidgets('412 سحبة قصيرة بترجع الشاشة مكانها', (t) async {
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(_app(nav));
    nav.currentState!
        .push(CupertinoPageRoute<void>(builder: (_) => const Scaffold(body: Text('second'))));
    await t.pumpAndSettle();
    await _drag(t, 60);
    expect(find.text('second'), findsOneWidget, reason: 'تحت العتبة ترجع');
  });

  testWidgets('412 السحب بيتبع الصباع قبل ما يسيب', (t) async {
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(_app(nav));
    nav.currentState!
        .push(CupertinoPageRoute<void>(builder: (_) => const Scaffold(body: Text('second'))));
    await t.pumpAndSettle();
    final before = t.getTopLeft(find.text('second')).dx;
    final g = await t.startGesture(const Offset(4, 300));
    await t.pump(const Duration(milliseconds: 20));
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(30, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    final during = t.getTopLeft(find.text('second')).dx;
    expect(during, greaterThan(before + 20),
        reason: 'الشاشة لازم تكون اتحركت مع الصباع مش استنت بس');
    await g.up();
    await t.pumpAndSettle();
  });
}
