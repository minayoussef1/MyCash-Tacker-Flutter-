import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/expr.dart';

// (388) النسبة في حاسبة المبلغ: رقم وراه ٪ أو % = الرقم على ١٠٠. القاعدة
// واحدة في الضرب والجمع، ومفيش تخمين: أي تعبير ناقص بيرجع null.
void main() {
  group('388 نسبة مئوية', () {
    test('عربي: ٥٠٠*٢٠٪ = ١٠٠', () {
      expect(evalExpr('٥٠٠*٢٠٪'), 100);
      expect(evalExpr('١٢٠٠*٢٥٪'), 300);
      expect(evalExpr('١٠٠٪*٥٠'), 50);
    });

    test('إنجليزي: 500*20% = 100', () {
      expect(evalExpr('500*20%'), 100);
      expect(evalExpr('1200*25%'), 300);
    });

    test('الجمع بنفس القاعدة: ٢٠٪ = ٠٫٢', () {
      expect(evalExpr('٥٠٠+٢٠٪'), 500.2);
      expect(evalExpr('١٠٠٠-١٠٪'), 999.9);
      expect(evalExpr('٢٠٪'), 0.2);
    });

    test('تعبير مركّب: ٪ جوه الطرح والضرب', () {
      // ٤٥+٣٠+٢٠ = ٩٥، وناقص ١٠٪ من ٩٥ = ٨٥٫٥
      expect(evalExpr('٤٥+٣٠+٢٠-٩٥*١٠٪'), 85.5);
    });

    test('المش سليم بيرجع null', () {
      expect(evalExpr('٪'), isNull);
      expect(evalExpr('%'), isNull);
      expect(evalExpr('٥٠٠*٪'), isNull);
      expect(evalExpr('٢٠٪٪'), isNull);
      expect(evalExpr('٥٠٠+٢٠٪+'), isNull);
      expect(evalExpr('٥٠٠٪٢٠'), isNull);
    });

    test('السلوك القديم زي ما هو', () {
      expect(evalExpr('٤٥+٣٠+٢٠'), 95);
      expect(evalExpr('٣٤٠/٣'), closeTo(113.333333, 0.000001));
      expect(evalExpr('١٢٠٠*٢'), 2400);
      expect(evalExpr('1,200+50'), 1250);
      expect(evalExpr(''), isNull);
    });

    test('زرار = بيظهر مع النسبة', () {
      expect(isExpr('٥٠٠*٢٠٪'), isTrue);
      expect(isExpr('٢٠٪'), isTrue);
      expect(isExpr('٥٠٠'), isFalse);
    });
  });
}
