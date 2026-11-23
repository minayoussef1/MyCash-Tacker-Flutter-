import '../models/models.dart';
import 'entry_logic.dart';

/// محلل الكلام العربي (مصري) للإدخال الصوتي: أرقام بالحروف، تواريخ، محافظ، أكتر من عملية في جملة.
class VoiceItem {
  final String type, cat, note;
  final num amt;
  final bool needsPerson, manual;
  const VoiceItem(this.type, this.cat, this.amt, this.note,
      {this.needsPerson = false, this.manual = false});

  VoiceItem copyWith({String? type, String? cat, bool? manual}) => VoiceItem(
        type ?? this.type,
        cat ?? this.cat,
        amt,
        note,
        needsPerson: needsPerson,
        manual: manual ?? this.manual,
      );
}

class VoiceResult {
  final List<VoiceItem> items;
  final String? w;
  final int dOff;
  const VoiceResult(this.items, this.w, this.dOff);
}

String vNorm(String s) {
  var r = s.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
  r = r.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ى', 'ي').replaceAll('ة', 'ه');
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in r.split('')) {
    final i = ar.indexOf(ch);
    b.write(i >= 0 ? '$i' : (ch == '٫' ? '.' : ch));
  }
  return b.toString().toLowerCase();
}

const _units = <String, int>{
  'واحد': 1, 'واحده': 1, 'اتنين': 2, 'اثنين': 2, 'تنين': 2, 'تلاته': 3, 'ثلاثه': 3,
  'تلات': 3, 'ثلاث': 3, 'اربعه': 4, 'اربع': 4, 'خمسه': 5, 'خمس': 5, 'سته': 6, 'ست': 6,
  'سبعه': 7, 'سبع': 7, 'تمانيه': 8, 'ثمانيه': 8, 'تماني': 8, 'ثماني': 8, 'تسعه': 9,
  'تسع': 9, 'عشره': 10, 'عشر': 10, 'حداشر': 11, 'احداشر': 11, 'اتناشر': 12, 'اطناشر': 12,
  'تلتاشر': 13, 'تلاتاشر': 13, 'اربعتاشر': 14, 'خمستاشر': 15, 'ستاشر': 16, 'سبعتاشر': 17,
  'تمنتاشر': 18, 'تسعتاشر': 19,
};
const _tens = <String, int>{
  'عشرين': 20, 'ثلاثين': 30, 'تلاتين': 30, 'اربعين': 40, 'خمسين': 50, 'ستين': 60,
  'سبعين': 70, 'تمانين': 80, 'ثمانين': 80, 'تسعين': 90,
};
const _hund = <String, int>{
  'ميه': 100, 'مايه': 100, 'مئه': 100, 'ميت': 100, 'ميتين': 200, 'مئتين': 200,
  'ميتان': 200, 'تلتميه': 300, 'تلاتميه': 300, 'ثلاثميه': 300, 'تلتمايه': 300,
  'ربعميه': 400, 'اربعميه': 400, 'خمسميه': 500, 'خمسمايه': 500, 'ستميه': 600,
  'سبعميه': 700, 'تمنميه': 800, 'ثمانميه': 800, 'تسعميه': 900,
};
const _thou = {'الف', 'تلاف', 'الاف'};
const _curr = {
  'جنيه', 'جنيها', 'جنيهات', 'جنية', 'ج', 'جم', 'دولار', 'ريال', 'درهم', 'يورو', 'ليره',
};
const _qty = {
  'كيلو', 'علبه', 'حبه', 'حبات', 'قطعه', 'قطع', 'كوب', 'كوباية', 'كوبايه', 'لتر', 'زجاجه',
  'باكو', 'كرتونه', 'رغيف', 'ارغفه', 'ساندوتش', 'سندوتش', 'وجبه', 'طبق', 'كيس',
};
const _stop = {
  'على', 'علي', 'في', 'ب', 'من', 'ل', 'عن', 'مع', 'بتاع', 'بتاعه', 'عند', 'الى', 'الي',
  'ده', 'دي', 'دا', 'كده', 'بس', 'يعني', 'تقريبا', 'حوالي', 'النهارده', 'انهارده',
  'النهاردة', 'امبارح', 'البارح', 'امس', 'اول', 'ال', 'هو', 'هي', 'و', 'لي', 'ليا', 'لى',
  'عليا', 'ع', 'فيه', 'كان', 'كانت', 'اللي', 'انا', 'عايز', 'عاوز', 'عايزه', 'عاوزه',
  'سجل', 'سجلي', 'ضيف', 'حط', 'حطلي', 'اضافه', 'تسجيل', 'مبلغ', 'فلوس', 'ثمن', 'سعر',
  'كمان', 'وبعدين', 'بعدين', 'وكمان', 'وبعد', 'تاني',
};
const _connectors = {'وكمان', 'كمان', 'وبعدين', 'بعدين'};

class _Num {
  final double v;
  final String k;
  final bool conn, price;
  const _Num(this.v, this.k, this.conn, this.price);
}

final _digits = RegExp(r'^\d+(\.\d+)?$');

_Num? _direct(String x, bool conn, bool price) {
  if (_digits.hasMatch(x)) return _Num(double.parse(x), 'd', conn, price);
  final u = _units[x];
  if (u != null) return _Num(u.toDouble(), 'u', conn, price);
  final t = _tens[x];
  if (t != null) return _Num(t.toDouble(), 't', conn, price);
  final h = _hund[x];
  if (h != null) return _Num(h.toDouble(), 'h', conn, price);
  if (_thou.contains(x)) return _Num(1000, 'k', conn, price);
  if (x == 'الفين') return _Num(2000, 'k2', conn, price);
  if (x == 'مليون') return _Num(1000000, 'm', conn, price);
  return null;
}

_Num? _numTok(String t) {
  var r = _direct(t, false, false);
  if (r != null) return r;
  if (t.length > 1 && t[0] == 'و') {
    r = _direct(t.substring(1), true, false);
    if (r != null) return r;
  }
  if (t.length > 1 && t[0] == 'ب') {
    r = _direct(t.substring(1), false, true);
    if (r != null) return r;
  }
  if (t.length > 2 && t.startsWith('وب')) {
    r = _direct(t.substring(2), true, true);
    if (r != null) return r;
  }
  return null;
}

class _G {
  final int s, e;
  final double val;
  final bool price;
  const _G(this.s, this.e, this.val, this.price);
}

List<_G> _groups(List<String> t) {
  final out = <_G>[];
  var i = 0;
  while (i < t.length) {
    final a = _numTok(t[i]);
    if (a == null) {
      i++;
      continue;
    }
    var total = 0.0, cur = 0.0, e = i;
    final price = a.price;
    void apply(_Num n) {
      switch (n.k) {
        case 'd':
        case 'u':
        case 't':
          cur += n.v;
        case 'h':
          if (n.v == 100 && cur >= 3 && cur <= 9) {
            cur = cur * 100;
          } else {
            cur += n.v;
          }
        case 'k':
          total += (cur > 0 ? cur : 1) * 1000;
          cur = 0;
        case 'k2':
          total += 2000;
        case 'm':
          total += (cur > 0 ? cur : 1) * 1000000;
          cur = 0;
      }
    }

    apply(a);
    var j = i + 1;
    while (j < t.length) {
      final n = _numTok(t[j]);
      if (n == null && t[j] == 'و' && j + 1 < t.length && _numTok(t[j + 1]) != null) {
        j++;
        continue;
      }
      if (n == null) break;
      if (n.price) break;
      apply(n);
      e = j;
      j++;
    }
    out.add(_G(i, e, total + cur, price));
    i = e + 1;
  }
  return out;
}

final _expV = RegExp(r'(^| )(صرفت|دفعت|اشتريت|جبت|شريت|سددت|اتصرف|دفع|صرف)( |$)');
final _incV = RegExp(r'(^| )(قبضت|استلمت|كسبت|جالي|جاني|جتلي|دخلي|دخل|ربحت|ايراد|اتحاسبت|قبض)( |$)');
final _sal = RegExp(r'(^| )(مرتب|راتب|ماهيه|المرتب|الراتب)( |$)');
final _loanV = RegExp(r'^(سلفت|سلفتله|سلفتها|سلفتهم|اقرضت|اقرضته|دينت|سلفني)$');
final _borV = RegExp(r'^(استلفت|استلفتها|اتسلفت|اقترضت|استدنت)$');

final List<(String, String, RegExp)> _cats = [
  ('expense', 'أكل', RegExp(r'اكل|غدا|غداء|غدوه|عشا|عشاء|فطار|فطور|قهوه|شاي|عصير|مطعم|بيتزا|سندوتش|ساندوتش|كشري|فول|طعميه|بقاله|خضار|فاكهه|لحمه|فراخ|دجاج|وجبه|برجر|food|lunch|dinner|breakfast|coffee')),
  ('expense', 'مواصلات', RegExp(r'مواصلات|تاكسي|اوبر|كريم|بنزين|بنزينه|مترو|ميكروباص|اتوبيس|توكتوك|موقف|تذكره|سواق|taxi|uber|fuel|gas|bus|metro')),
  ('expense', 'فواتير', RegExp(r'فاتوره|فواتير|كهربا|كهرباء|مياه|غاز|نت|انترنت|ايجار|تليفون|رصيد|شحن|اشتراك|bill|electric|internet|rent|phone')),
  ('expense', 'تسوق', RegExp(r'تسوق|هدوم|لبس|ملابس|جزمه|حذاء|سوبر|ماركت|شراء|shopping|clothes|market')),
  ('expense', 'صحة', RegExp(r'دواء|دوا|دكتور|صيدليه|كشف|تحاليل|علاج|مستشفي|health|doctor|pharmacy|medicine')),
  ('expense', 'ترفيه', RegExp(r'سينما|خروجه|لعبه|العاب|نتفلكس|ترفيه|رحله|كافيه|cinema|movie|game|netflix')),
  ('expense', 'تعليم', RegExp(r'كورس|كتاب|مدرسه|جامعه|دروس|تعليم|course|book|school|class')),
  ('income', 'مرتب', RegExp(r'مرتب|راتب|ماهيه|salary')),
  ('income', 'شغل إضافي', RegExp(r'اضافي|فريلانس|شغل|مشروع|عموله|freelance')),
  ('income', 'هدية', RegExp(r'هديه|عيديه|مكافاه|هدايا|gift')),
];

bool _isConnWord(String t) =>
    _numTok(t) == null && t.length > 2 && t[0] == 'و';

/// بيحلل جملة منطوقة. lang = 'ar' أو 'en'.
/// كلمات الوصف اللي ينفع تتعلّمها (3 حروف فأكتر ومش كلمات ربط)
List<String> learnableWords(String note) => [
      for (final w in note.split(RegExp(r'\s+')))
        if (vNorm(w).length >= 3 && !_stop.contains(vNorm(w))) vNorm(w)
    ];

VoiceResult? parseVoice(String raw, List<Wallet> wallets, String lang,
    {Map<String, dynamic>? learned, Map<String, dynamic>? learnedW}) {
  if (lang == 'en') return _parseEn(raw);
  final orig = raw
      .replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}')
      .replaceAll(RegExp('[،,؟?!]'), ' ')
      .replaceAll(RegExp(r'\.(?!\d)'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();
  if (orig.isEmpty) return null;
  final t = [for (final o in orig) vNorm(o)];
  final jn = ' ${t.join(' ')} ';
  var dOff = 0;
  final dUsed = <String>{};
  if (RegExp(r' اول (امبارح|امس) ').hasMatch(jn)) {
    dOff = -2;
    dUsed.addAll(['اول', 'امبارح', 'امس']);
  } else if (RegExp(r' (امبارح|البارح|امس) ').hasMatch(jn)) {
    dOff = -1;
    dUsed.addAll(['امبارح', 'البارح', 'امس']);
  }
  // المحفظة: أطول اسم متطابق
  String? wid;
  var bestN = 0;
  var bestWn = <String>[];
  for (final w in wallets) {
    final wn = vNorm(w.name).split(' ').where((e) => e.isNotEmpty).toList();
    if (wn.length > bestN && wn.every(t.contains)) {
      bestN = wn.length;
      wid = w.id;
      bestWn = wn;
    }
  }
  // محفظة اتعلّمتها من كلمة قبل كده
  if (wid == null && learnedW != null) {
    for (final w in t) {
      final id = learnedW[w];
      if (id is String && wallets.any((x) => x.id == id)) {
        wid = id;
        break;
      }
    }
  }
  final wUsed = bestWn.toSet();

  var gs = _groups(t).where((g) => g.val > 0).toList();
  gs = [for (final g in gs) if (!(g.e + 1 < t.length && _qty.contains(t[g.e + 1]))) g];
  // كمية قبل سعر: "3 تفاحات بخمسين" => نشيل الـ3
  final kept = <_G>[];
  for (var k = 0; k < gs.length; k++) {
    final g = gs[k];
    final nx = k + 1 < gs.length ? gs[k + 1] : null;
    if (nx == null || g.price || !nx.price) {
      kept.add(g);
      continue;
    }
    var hasConn = false;
    for (var i = g.e + 1; i < nx.s; i++) {
      if (_isConnWord(t[i]) || _connectors.contains(t[i])) hasConn = true;
    }
    if (hasConn) kept.add(g);
  }
  gs = kept;
  if (gs.isEmpty) return VoiceResult(const [], wid, dOff);

  final bounds = <int>[0];
  for (var k = 1; k < gs.length; k++) {
    final from = gs[k - 1].e + 1, to = gs[k].s;
    var c = -1;
    for (var i = from; i <= to; i++) {
      final tk = t[i];
      final nt = _numTok(tk);
      if (i == to && nt != null && nt.conn) {
        c = i;
        break;
      }
      if (_isConnWord(tk) || _connectors.contains(tk)) {
        c = i;
        break;
      }
    }
    if (c < 0) c = to > from ? from : to;
    bounds.add(c);
  }
  bounds.add(t.length);

  final items = <VoiceItem>[];
  for (var k = 0; k < gs.length; k++) {
    final idx = [for (var i = bounds[k]; i < bounds[k + 1]; i++) i];
    final it = _classify(t, orig, idx, gs[k], wUsed, dUsed, k > 0, learned);
    if (it != null) items.add(it);
  }
  return VoiceResult(items, wid, dOff);
}

VoiceItem? _classify(List<String> t, List<String> orig, List<int> idx, _G g,
    Set<String> wUsed, Set<String> dUsed, bool later, Map<String, dynamic>? learned) {
  final seg = [for (final i in idx) t[i]];
  final text = ' ${seg.join(' ')} ';
  var kind = 'expense';
  if (seg.any((w) => _loanV.hasMatch(w) || (w.startsWith('سلفت') && !w.startsWith('استلفت')))) {
    kind = 'loan';
  } else if (seg.any(_borV.hasMatch)) {
    kind = 'borrow';
  } else if (_incV.hasMatch(text) || (_sal.hasMatch(text) && !_expV.hasMatch(text))) {
    kind = 'income';
  }
  final numIdx = {for (var i = g.s; i <= g.e; i++) i};
  final plain = <int>[];
  for (final i in idx) {
    final w = t[i];
    if (numIdx.contains(i) || _curr.contains(w) || dUsed.contains(w) || wUsed.contains(w)) continue;
    final sp = ' $w ';
    if (_stop.contains(w) || _expV.hasMatch(sp) || _incV.hasMatch(sp)) continue;
    if (_loanV.hasMatch(w) || _borV.hasMatch(w) || w.startsWith('سلفت') || w.startsWith('استلفت') || w.startsWith('اقترضت')) continue;
    plain.add(i);
  }
  final noteTk = [for (final i in plain) orig[i]];
  if (later && noteTk.isNotEmpty) {
    final f = vNorm(noteTk[0]);
    if (f.length > 3 && f[0] == 'و' && _numTok(f) == null) noteTk[0] = noteTk[0].substring(1);
  }
  final amt = (g.val * 100).round() / 100;
  if (kind == 'loan' || kind == 'borrow') {
    final p = [
      for (final w in noteTk)
        (vNorm(w).length > 3 && vNorm(w)[0] == 'ل') ? w.substring(1) : w
    ];
    final person = p.take(2).join(' ').trim();
    return VoiceItem(kind, 'الديون', amt, person, needsPerson: person.isEmpty);
  }
  final seg0 = seg.join(' ');
  String? cat;
  for (final c in _cats) {
    if (c.$1 != kind) continue;
    if (c.$3.hasMatch(seg0)) {
      cat = c.$2;
      break;
    }
  }
  final noteText = noteTk.join(' ').trim();
  // كلمة اتعلّمتها قبل كده بتغلب على التخمين
  if (learned != null) {
    for (final w in learnableWords(noteText)) {
      final l = learned[w];
      if (l is Map && l['cat'] is String) {
        cat = l['cat'] as String;
        if (l['type'] is String) kind = l['type'] as String;
        break;
      }
    }
  }
  return VoiceItem(kind, cat ?? 'أخرى', amt, noteText);
}

/// إنجليزي مبسّط: بنقسم على "and" ونستخدم محلل التسجيل السريع
VoiceResult? _parseEn(String raw) {
  final parts = raw.split(RegExp(r'\s+and\s+|,'));
  final items = <VoiceItem>[];
  var dOff = 0;
  if (RegExp(r'day before yesterday', caseSensitive: false).hasMatch(raw)) {
    dOff = -2;
  } else if (RegExp(r'yesterday', caseSensitive: false).hasMatch(raw)) {
    dOff = -1;
  }
  for (final p in parts) {
    final q = qkParse(p);
    if (q != null) items.add(VoiceItem(q.type, q.cat, q.amt, q.note));
  }
  if (raw.trim().isEmpty) return null;
  return VoiceResult(items, null, dOff);
}
