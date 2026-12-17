/// (289) نتيجة محسوبة بتتحفظ لحد ما المفتاح يتغيّر.
///
/// المفتاح هنا هوية قائمة الحركات (مش محتواها) + الفلتر: `AppNotifier._set`
/// بيعمل قائمة `tx` جديدة مع كل كتابة، فالهوية نفسها مفتاح صالح للبطلان.
/// لو حد عدّل القائمة في مكانها يوم من الأيام، الكاش ده هيفضل قديم — عشان
/// كده أي تعديل لازم يعدّي من `_set`.
library;

/// (402) كل الكاشات اللي في الشجرة. السحب-لتحت بيمسحها كلها، فاللي معتمد على
/// «النهارده» (تاريخ، ميزانية اليوم، المسافة للشهر) يتعاد حسابه من الحالة.
final List<Memo<dynamic>> _allMemos = <Memo<dynamic>>[];

/// (402) عدد السحبات: بيتحط في مفتاح أي كاش مش مسجّل، فالسحب يبطّله.
int refreshSeq = 0;

void clearAllMemo() {
  refreshSeq++;
  for (final m in _allMemos) {
    m.clear();
  }
}

class Memo<T> {
  Object? _k;
  T? _v;

  Memo() {
    _allMemos.add(this);
  }

  void clear() {
    _k = null;
    _v = null;
  }

  T of(Object key, T Function() make) {
    if (_v != null && _k == key) return _v as T;
    final v = make();
    _k = key;
    _v = v;
    return v;
  }
}
