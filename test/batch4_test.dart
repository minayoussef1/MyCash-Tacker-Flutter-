import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/util/format.dart';

void main() {
  group('286 arabic plurals', () {
    test('the five forms land where Arabic puts them', () {
      String p(num n) => arPlural(n, 'عملية', 'عمليتين', 'عمليات', 'عملية');
      expect(p(0), 'عملية');
      expect(p(1), 'عملية');
      expect(p(2), 'عمليتين');
      expect(p(3), 'عمليات');
      expect(p(10), 'عمليات');
      expect(p(11), 'عملية');
      expect(p(100), 'عملية');
      expect(p(102), 'عملية', reason: '102 falls in the many form');
    });

    test('the count keeps its digits outside the plural', () {
      expect(arCount(5, 'يوم', 'يومين', 'أيام', 'يوم'), '5 أيام');
    });
  });

  group('286 settings', () {
    test('week start defaults to Saturday in Arabic and Monday in English', () {
      expect(Settings.fromJson({'lang': 'ar'}).weekStart, 6);
      expect(Settings.fromJson({'lang': 'en'}).weekStart, 1);
    });

    test('a stored week start is kept and clamped', () {
      expect(Settings.fromJson({'lang': 'ar', 'weekStart': 1}).weekStart, 1);
      expect(Settings.fromJson({'lang': 'ar', 'weekStart': 9}).weekStart, 7);
    });

    test('a language that was removed falls back to English, not Arabic', () {
      expect(Settings.fromJson({'lang': 'fr'}).lang, 'en');
      expect(Settings.fromJson({'lang': 'ja'}).lang, 'en');
      expect(Settings.fromJson({'lang': 'ar'}).lang, 'ar');
      expect(Settings.fromJson({}).lang, 'ar');
    });

    test('the new keys do not leak into rest', () {
      // الإعدادات بتتقرا من جذر الملف (منبسطة) مش من مفتاح جواه
      final d = AppData.fromJson({
        'lang': 'ar',
        'weekStart': 3,
        'tx': <dynamic>[],
        'wallets': <dynamic>[],
        'rest': <String, dynamic>{},
      });
      expect(d.settings.weekStart, 3);
      expect(d.rest.containsKey('weekStart'), isFalse);
    });
  });
}
