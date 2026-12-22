// (530) فهم السؤال: النية من أول كلمة، والنوع والشهر والمبلغ، والفلترة.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/ask_logic.dart';

class _T {
  final String cat, date;
  final Map<String, dynamic> extra;
  final num amt;
  _T(this.cat, this.date, this.extra, this.amt);
}

List<_T> _match(List<_T> l, AskQuery q) => matchAsk<_T>(l,
    q: q,
    catOf: (x) => x.cat,
    dateOf: (x) => x.date,
    extraOf: (x) => x.extra,
    amtOf: (x) => x.amt);

void main() {
  group('530 النية من أول كلمة', () {
    test('السؤال بيتعرف من أول كلمة', () {
      expect(isQuestion('فين إيصال المية بتاع شهر ٦/٢٠٢٦'), isTrue);
      expect(isQuestion('هل دفعت الكهربا'), isTrue);
      expect(isQuestion('كام صرفت على المياه'), isTrue);
      expect(isQuestion('إمتى دفعت النت'), isTrue);
      expect(isQuestion('وريني فاتورة الغاز'), isTrue);
    });

    test('العملية مش سؤال', () {
      expect(isQuestion('دفعت ٢٥٠ جنيه كهربا'), isFalse);
      expect(isQuestion('قهوة ٣٥'), isFalse);
      expect(isQuestion(''), isFalse);
    });
  });

  group('530 فهم السؤال', () {
    test('نوع الفاتورة والشهر بالسنة', () {
      final q = parseAsk('فين إيصال المية بتاع شهر ٦/٢٠٢٦');
      expect(q.bill, 'مياه');
      expect(q.month, 6);
      expect(q.year, 2026);
    });

    test('اسم الشهر بالكلام كافي', () {
      final q = parseAsk('وريني فاتورة الكهرباء شهر مايو');
      expect(q.bill, 'كهربا');
      expect(q.month, 5);
      expect(q.year, isNull);
    });

    test('المبلغ بيتفهم', () {
      final q = parseAsk('هل دفعت فاتورة غاز ١٨٠');
      expect(q.bill, 'غاز');
      expect(q.amount, 180);
    });

    test('جملة مش سؤال بترجع فاضية', () {
      expect(parseAsk('قهوة ٣٥').isEmpty, isTrue);
    });
  });

  group('530 الفلترة', () {
    final l = [
      _T('فواتير', '2026-06-14', {'img': 'a.jpg', 'bill': 'مياه'}, 180),
      _T('فواتير', '2026-06-20', {'img': 'b.jpg', 'bill': 'كهربا'}, 320),
      _T('فواتير', '2026-05-03', {'img': 'c.jpg', 'bill': 'مياه'}, 150),
      _T('فواتير', '2026-06-21', {'bill': 'مياه'}, 90), // من غير إيصال
      _T('أكل', '2026-06-22', {'img': 'd.jpg'}, 60),
    ];

    test('النوع والشهر بيرجعوا الإيصال الصح', () {
      final r = _match(l, parseAsk('فين إيصال المية بتاع شهر ٦/٢٠٢٦'));
      expect(r.length, 1);
      expect(r.first.date, '2026-06-14');
    });

    test('الشهر لوحده كافي ويرجّع كل إيصالاته', () {
      final r = _match(l, parseAsk('وريني إيصالات شهر يونيو 2026'));
      expect(r.length, 3); // مياه + كهربا + الأكل، ومن غير الإيصال بره
    });

    test('من غير إيصال مابيتعرضش', () {
      final r = _match(l, const AskQuery(bill: 'مياه'));
      expect(r.length, 2);
      expect(r.every((x) => (x.extra['img'] ?? '') != ''), isTrue);
    });

    test('المبلغ بيضيّق', () {
      final r = _match(l, parseAsk('فين فاتورة الكهربا ٣٢٠'));
      expect(r.length, 1);
      expect(r.first.date, '2026-06-20');
    });
  });
}
