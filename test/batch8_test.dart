import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/expr.dart';
import 'package:mycash/ui/row_drop.dart';
import 'package:mycash/ui/row_flash.dart';

void main() {
  group('293 row flash teardown', () {
    testWidgets('a row that never flashed can be removed without an error',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: RowFlash(
            txId: 'never',
            color: Colors.green,
            child: Text('row'),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      // الشاشة بتتقفل والسطر لسه مالمعش
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a row that did flash also tears down cleanly', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: RowFlash(txId: 'x1', color: Colors.green, child: Text('row')),
        ),
      ));
      lastSavedTx.value = 'x1';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(tester.takeException(), isNull);
    });
  });

  group('293 amount calculator (269 behaviour, kept honest)', () {
    test('the four operations, in order', () {
      expect(evalExpr('120+35'), 155);
      expect(evalExpr('200*3'), 600);
      expect(evalExpr('500-50'), 450);
      expect(evalExpr('340/4'), 85);
      expect(evalExpr('2+3*4'), 14, reason: 'multiplication first');
      expect(evalExpr('100/4/5'), 5, reason: 'left to right');
    });

    test('Arabic digits, the Arabic decimal mark and the operators', () {
      expect(evalExpr('١٢٠+٣٥'), 155);
      expect(evalExpr('٤٥٫٥+٤٫٥'), 50);
      expect(evalExpr('١٢٠٠×٢'), 2400);
      expect(evalExpr('٣٤٠÷٤'), 85);
      expect(evalExpr('1,200+50'), 1250, reason: 'a thousands comma');
      expect(evalExpr('12,5+0,5'), 13, reason: 'a decimal comma');
    });

    test('a broken expression is null, so the field keeps what he typed', () {
      for (final s in ['120+', '+35', '120..5', '12/0', 'abc', '12++3', '']) {
        expect(evalExpr(s), isNull, reason: s);
      }
    });

    test('isExpr only shows the = button when there is an operation', () {
      expect(isExpr('120+35'), isTrue);
      expect(isExpr('120'), isFalse);
      expect(isExpr('120.5'), isFalse);
    });

    test('the result text drops trailing zeros', () {
      expect(exprText(155), '155');
      expect(exprText(12.5), '12.5');
      expect(exprText(0.1 + 0.2), '0.3');
    });
  });

  group('295 row drop teardown', () {
    testWidgets('a row that never dropped can be removed without an error',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: RowDrop(txId: 'never', child: Text('row')),
        ),
      ));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(tester.takeException(), isNull);
    });
  });
}
