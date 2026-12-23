import '../models/models.dart';
import 'entry_logic.dart';
import 'voice_lexicon.dart';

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

/// (355) رد المستخدم على سؤال «تحب تحفظ دي؟» — آه، لا، أو حاجة تانية.
enum VoiceAnswer { yes, no, none }

/// الكلمات بعد التطبيع اللي بيعمله [vNorm] (من غير تشكيل، الألف والهمزة
/// واحدة، الياء موحّدة، التاء المربوطة هاء).
const Set<String> kVoiceYes = <String>{
  'اه', 'ايوه', 'تمام', 'ماشي', 'اكيد', 'yes', 'ok', 'yeah',
  // (531) فرنساوي: إقرار وإغلاق
  'oui', 'ouais', 'valide', 'enregistre', 'cest bon',
};
const Set<String> kVoiceNo = <String>{
  'لا', 'خلاص', 'لغي', 'الغي', 'اقفل', 'قفل', 'no', 'cancel',
  // (531) فرنساوي: إلغاء وإغلاق
  'non', 'annule', 'annuler', 'laisse', 'laisse tomber', 'stop',
};

/// جملة من كلمة أو اتنين بس، عشان «لا قهوة ٢٥» تفضل عملية مش رد.
VoiceAnswer voiceAnswer(String txt) {
  final s = vNorm(txt).trim();
  if (s.isEmpty) return VoiceAnswer.none;
  final w = s.split(RegExp(r'\s+'));
  if (w.length > 2) return VoiceAnswer.none;
  if (w.any(kVoiceYes.contains)) return VoiceAnswer.yes;
  if (w.any(kVoiceNo.contains)) return VoiceAnswer.no;
  return VoiceAnswer.none;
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

/// (273) الكلمات اللي بتتشال من النص: كل قاموس الوقت + العملات + كلمات
/// العلاقة اللي مش أسماء.
final Set<String> _stopAll = <String>{
  ..._stop,
  ...kDayWords.keys,
  ...kTimeOfDayWords,
  ...kCurrencyWords,
};

/// (273) كلمات العلاقة: اللي في المحلل + اللي في القاموس.
final Set<String> _relAll = <String>{..._kRelWords, ...kRelWords};

/// (273) العملات: اللي في المحلل + اللي في القاموس.
final Set<String> _currAll = <String>{..._curr, ...kCurrencyWords};

/// (273) الكميات: اللي في المحلل + اللي في القاموس.
final Set<String> _qtyAll = <String>{..._qty, ...kQtyWords};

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
  // (273) كسور: نص / ربع / تلت — بتتجمع على الوحدة اللي قبلها
  final f = kFractions[x];
  if (f != null) return _Num(f.toDouble(), 'f', conn, price);
  return null;
}

_Num? _numTok(String t) {
  var r = _direct(t, false, false);
  if (r != null) return r;
  // (273) «الميتين» و«الالف» بيقولوها كده كتير
  if (t.length > 3 && t.startsWith('ال')) {
    r = _direct(t.substring(2), false, false);
    if (r != null) return r;
  }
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

/// (444) «واحد/واحدة» قبل رقم حقيقي في نفس المقطع مش مبلغ:
/// «سلفت واحد صاحبي 1000 جنيه» مبلغها 1000 مش 1. بيرجع ماسك بنفس الطول:
/// true = الكلمة تفضل، false = تتشال.
List<bool> _demoteWahid(List<String> t) {
  final keep = List<bool>.filled(t.length, true);
  for (var i = 0; i < t.length; i++) {
    final w = t[i];
    if (w != 'واحد' && w != 'واحده') continue;
    for (var j = i + 1; j < t.length; j++) {
      if (_isConnWord(t[j]) || _connectors.contains(t[j])) break;
      final n = _numTok(t[j]);
      if (n == null) continue;
      // «واحد وعشرين» عدد مركّب، مش شخص.
      if (n.conn) break;
      if (n.v >= 2) {
        keep[i] = false;
        break;
      }
    }
  }
  return keep;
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
    // (273) آخر وحدة اتطبقت، عشان «ميتين ونص» = 250 و«الف ونص» = 1500
    var mag = 1.0;
    void apply(_Num n) {
      switch (n.k) {
        case 'f':
          cur += n.v * mag;
        case 'd':
        case 'u':
          mag = 1;
          cur += n.v;
        case 't':
          mag = 10;
          cur += n.v;
        case 'h':
          if (n.v == 100 && cur >= 3 && cur <= 9) {
            cur = cur * 100;
          } else {
            cur += n.v;
          }
          mag = 100;
        case 'k':
          total += (cur > 0 ? cur : 1) * 1000;
          cur = 0;
          mag = 1000;
        case 'k2':
          total += 2000;
          mag = 1000;
        case 'm':
          total += (cur > 0 ? cur : 1) * 1000000;
          cur = 0;
          mag = 1000000;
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
final _loanV = RegExp(
    r'^(سلفت|سلفتله|سلفتها|سلفتهم|اقرضت|اقرضته|دينت|سلفني|سلمت|سلمته|سلمتها)$');
final _borV = RegExp(r'^(استلفت|استلفتها|اتسلفت|اقترضت|استدنت)$');

/// (266) «وسلفت» في نص الجملة: الواو بتلزق في الفعل، فكانت السلفة التانية
/// بتتحوّل مصروف. بنشيل الواو قبل ما نشوف الفعل.
String _bareW(String w) {
  final v = vNorm(w);
  return (v.length > 3 && v[0] == 'و') ? w.substring(1) : w;
}

/// (454) السلفة كاسم مش فعل: «مسلفة عماد ٥٠٠» كانت بتتقرا مصروف في أخرى
/// لأن الفعل «سلفت» مش موجود، والكلمة «مسلفه» اسم.
const Set<String> _loanNouns = <String>{'مسلفه', 'مسلف', 'سلفه', 'سلف'};

bool _isLoanW(String w) {
  final n = vNorm(_bareW(w));
  return _loanV.hasMatch(n) ||
      _loanNouns.contains(n) ||
      (n.startsWith('سلفت') && !n.startsWith('استلفت'));
}

bool _isBorrowW(String w) => _borV.hasMatch(vNorm(_bareW(w)));

/// (267) «أخدت من أخويا سامي ١٠ جنيه» = استلفت منه. لازم «من» في الجملة،
/// عشان «أخدت تاكسي بـ٥٠» تفضل مصروف عادي.
const Set<String> _kTook = <String>{'اخدت', 'خدت', 'اخد', 'خد', 'واخد'};

bool _isTookFrom(List<String> seg) {
  final took = seg.any((w) => _kTook.contains(vNorm(_bareW(w))));
  final from = seg.any((w) => vNorm(w) == 'من');
  return took && from;
}

/// (266) كلمات القرابة: لو جت قبل الاسم بنشيلها («صاحبي ماجد» → «ماجد»).
const Set<String> _kRelWords = <String>{
  'صاحبي', 'صحبي', 'صاحبه', 'صاحبتي', 'صاحبنا', 'صاحب', 'اصحابي', 'صاحبتنا',
  'اخويا', 'اخوي', 'اخي', 'اخو', 'اخته', 'اختي', 'اخواتي',
  'صديقي', 'صديقتي', 'صديقنا', 'صديق',
  'جاري', 'جارنا', 'جارتي', 'جار',
  'ابن', 'بنت', 'ابني', 'بنتي', 'ولدي', 'ولد',
  'عمي', 'عمتي', 'خالي', 'خالتي', 'عم', 'خال', 'عمه', 'خاله',
  'ابويا', 'ابوي', 'ابي', 'امي', 'امنا', 'ماما', 'بابا', 'والدي', 'والدتي',
  'مراتي', 'جوزي', 'زوجتي', 'زوجي', 'حبيبي', 'حبيبتي',
};

/// (266) الاسم بيقف عند حرف جر أو كلمة وقت: «ماجد في القهوة» → «ماجد».
const Set<String> _kNameStop = <String>{
  'في', 'فى', 'من', 'علي', 'على', 'عند', 'لحد', 'الي', 'الى', 'مع',
  'عشان', 'علشان', 'بسبب', 'قدام', 'جنب', 'وسط', 'تحت', 'فوق', 'امام',
  'ورا', 'جوه', 'بره', 'النهارده', 'انهارده', 'امبارح', 'اول', 'بعد',
  'قبل', 'الساعه', 'دلوقتي', 'الصبح', 'بليل', 'الليل',
};

/// (266) مدن شائعة: لو جت بعد الاسم بنقطعه («ماجد اسكندرية» → «ماجد»).
/// (444) «اسمه عماد»: الكلمة اللي بتعرّف الاسم بتتخطى، والاسم اللي بعدها.
const Set<String> _kNameLead = <String>{
  'اسمه', 'اسمها', 'اسمو', 'اسمي', 'اسميه', 'اسمهم',
};

const Set<String> _kCities = <String>{
  'القاهره', 'اسكندريه', 'الجيزه', 'المنصوره', 'طنطا', 'اسوان', 'الاقصر',
  'بورسعيد', 'السويس', 'الاسماعيليه', 'دمياط', 'الفيوم', 'سوهاج', 'قنا',
  'شبرا', 'المعادي', 'المهندسين', 'الزمالك', 'الدقي', 'حلوان', 'الهرم',
  'مدينه', 'مصر',
};

/// (454) اسم الشخص في السلفة أو الدين — من اللي **بعد الفعل** بس.
///
/// القاعدة اللي اتكسرت قبل كده: الدالة كانت بتاخد كل الكلام الفاضي في
/// الجملة، فجملة فيها «اهو دوست على المايك... سلفت عمر صاحبي» كانت بتطلّع
/// «اهو دوست» اسم. دلوقتي اللي بيتنادى عليها هو التوكنز اللي بعد الفعل،
/// وكلمات القرابة بتقفل الاسم («عمر صاحبي» → «عمر»)، ولو مفيش اسم بعد
/// الفعل بترجع فاضية — سؤال في المسودة أحسن من اسم مخترع.
String _personOf(List<String> tk) {
  final w = <String>[
    for (final x in tk)
      (vNorm(x).length > 3 && vNorm(x)[0] == 'ل') ? x.substring(1) : x
  ];
  var i = 0;
  while (i < w.length &&
      (_relAll.contains(vNorm(w[i])) || _kNameStop.contains(vNorm(w[i])))) {
    i++;
  }
  final out = <String>[];
  for (final x in w.sublist(i)) {
    final n = vNorm(x);
    if (_kNameLead.contains(n)) continue;
    if (_numTok(x) != null || _currAll.contains(n)) continue;
    // (454) قرابة بعد الاسم = نهاية الاسم: «عمر صاحبي» → «عمر».
    if (_relAll.contains(n)) break;
    if (_kNameStop.contains(n) || _kCities.contains(n)) break;
    if (out.isNotEmpty && n.length > 3 && n.startsWith('ال')) break;
    out.add(x);
    if (out.length == 2) break;
  }
  return out.join(' ').trim();
}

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
        if (vNorm(w).length >= 3 && !_stopAll.contains(vNorm(w))) vNorm(w)
    ];

// ===================== (531) الفرنساوي =====================
// قاموس الكلام الفرنساوي ورا المحلل: أرقام (بما فيها السبعين والتمانين
// والتسعين الفرنساوية)، نوايا، فئات، أشخاص، وكلمات الإغلاق.
// الفئات بترجع لمفاتيح الفئات المخزّنة في التطبيق، فالتصنيف يفضل نفس البيانات.

const _frNum = <String, int>{
  'zero': 0, 'un': 1, 'une': 1, 'deux': 2, 'trois': 3, 'quatre': 4,
  'cinq': 5, 'six': 6, 'sept': 7, 'huit': 8, 'neuf': 9, 'dix': 10,
  'onze': 11, 'douze': 12, 'treize': 13, 'quatorze': 14, 'quinze': 15,
  'seize': 16, 'dixsept': 17, 'dixhuit': 18, 'dixneuf': 19, 'vingt': 20,
  'trente': 30, 'quarante': 40, 'cinquante': 50, 'soixante': 60,
  'cent': 100, 'mille': 1000, 'million': 1000000,
};

const _frCats = <(String, String, String)>[
  ('expense', 'أكل', r'dejeuner|diner|repas|resto|restaurant|cafe|epicerie|courses|nourriture|snack|manger|pain'),
  ('expense', 'مواصلات', r'taxi|uber|careem|bus|metro|train|essence|carburant|transport|parking|peage|voiture'),
  ('expense', 'فواتير', r'facture|electricite|eau|internet|telephone|mobile|loyer|abonnement|gaz'),
  ('expense', 'تسوق', r'achat|vetements|chemise|chaussures|amazon|magasin|boutique'),
  ('expense', 'صحة', r'sante|medecin|pharmacie|medicament|hopital|dentiste|clinique'),
  ('expense', 'ترفيه', r'cinema|film|jeu|netflix|concert|sortie|billet|spectacle'),
  ('expense', 'تعليم', r'cours|livre|ecole|classe|universite|lecon'),
  ('income', 'مرتب', r'salaire|paie|fiche de paie'),
  ('income', 'شغل إضافي', r'freelance|prime|bonus|projet|client|heures sup'),
  ('income', 'هدية', r'cadeau|pourboire|don'),
];

const _frStop = <String>{
  'le', 'la', 'les', 'un', 'une', 'des', 'du', 'de', 'a', 'au', 'aux',
  'et', 'puis', 'aussi', 'pour', 'sur', 'dans', 'avec', 'chez', 'mon', 'ma',
  'mes', 'jai', 'ai', 'il', 'elle', 'on', 'cest', 'ce', 'cette', 'ca',
  'aujourdhui', 'hier', 'avant', 'svp', 'stp', 'ajoute', 'ajouter',
  'note', 'noter', 'enregistre', 'depense', 'depenser', 'paye', 'payer',
  'achete', 'acheter', 'recu', 'gagne', 'revenu', 'euro', 'euros', 'livre',
  'livres', 'environ', 'dollar', 'dollars', 'egp', 'usd', 'cent', 'mille',
  'million',
};

String _frNorm(String s) {
  var x = s.toLowerCase();
  x = x.replaceAll(RegExp('[’\x27]'), ' ');
  x = x.replaceAll(RegExp(r'[?!.,;:]'), ' ');
  x = x.replaceAll('œ', 'oe').replaceAll('æ', 'ae');
  x = x.replaceAll(RegExp('[àâä]'), 'a');
  x = x.replaceAll(RegExp('[éèêë]'), 'e');
  x = x.replaceAll(RegExp('[îï]'), 'i');
  x = x.replaceAll(RegExp('[ôö]'), 'o');
  x = x.replaceAll(RegExp('[ùûü]'), 'u');
  x = x.replaceAll('ç', 'c');
  x = x.replaceAll(RegExp(r'\s+'), ' ').trim();
  return x;
}

/// المبلغ بالحروف الفرنساوية: quatre-vingt-dix = 90، soixante-et-onze = 71،
/// quatre-vingt-un = 81، cent/mille/million بتضرب وتجمع.
num _frAmount(String c) {
  final m = RegExp(r'\d+(?:\.\d+)?').firstMatch(c);
  if (m != null) return num.tryParse(m.group(0)!) ?? 0;
  final words = c
      .replaceAll('-', ' ')
      .replaceAll(RegExp(r'\bet\b'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  num total = 0;
  num cur = 0;
  var hit = false;
  for (var i = 0; i < words.length; i++) {
    final w = words[i];
    final next = i + 1 < words.length ? words[i + 1] : '';
    if (w == 'quatre' && (next == 'vingt' || next == 'vingts')) {
      cur += 80;
      hit = true;
      i++;
      if (i + 1 < words.length) {
        final extra = _frNum[words[i + 1]];
        if (extra != null && extra < 20) {
          cur += extra;
          i++;
        }
      }
      continue;
    }
    final n = _frNum[w];
    if (n != null) {
      if (n == 100) {
        cur = (cur == 0 ? 1 : cur) * 100;
      } else if (n == 1000) {
        total += (cur == 0 ? 1 : cur) * 1000;
        cur = 0;
      } else if (n == 1000000) {
        total += (cur == 0 ? 1 : cur) * 1000000;
        cur = 0;
      } else {
        cur += n;
      }
      hit = true;
    } else if (hit) {
      break;
    }
  }
  return hit ? total + cur : 0;
}

String _frIntent(String c) {
  if (RegExp(r'\b(emprunt|emprunte|emprunter)\b').hasMatch(c)) return 'borrow';
  if (RegExp(r'\b(prete|preter|avance)\b').hasMatch(c)) return 'loan';
  if (RegExp(r'(ma rendu|m a rendu)').hasMatch(c)) return 'repay';
  if (RegExp(r'\b(rembourse|rendu)\b').hasMatch(c)) return 'payback';
  if (RegExp(r'\b(salaire|paie|recu|gagne|revenu)\b').hasMatch(c)) {
    return 'income';
  }
  return 'expense';
}

String _frPerson(String c, String kind) {
  final stop = <String>{..._frStop, ..._frNum.keys};
  RegExpMatch? r;
  if (kind == 'loan') {
    r = RegExp(r'\b(?:a|pour)\s+([a-z]+)').firstMatch(c);
  } else if (kind == 'borrow') {
    r = RegExp(r'\b(?:de|chez)\s+([a-z]+)').firstMatch(c);
  } else if (kind == 'repay') {
    r = RegExp(r'\b([a-z]+)\s+m a rendu').firstMatch(c);
  } else if (kind == 'payback') {
    r = RegExp(r'\b(?:rembourse|rendu)\s+(?:a\s+)?([a-z]+)').firstMatch(c);
  }
  var m = r?.group(1);
  if (m != null && stop.contains(m)) {
    final alt = RegExp(r'\b(?:a|de|pour|chez)\s+([a-z]+)')
        .allMatches(c)
        .map((x) => x.group(1) ?? '')
        .where((x) => x.isNotEmpty && !stop.contains(x));
    m = alt.isEmpty ? null : alt.first;
  }
  if (m == null || m.isEmpty) return '';
  return m[0].toUpperCase() + m.substring(1);
}

/// فرنساوي: نفس منطق الإنجليزي — مبلغ، نية، فئة، شخص، محفظة، وامبارح.
VoiceResult? _parseFr(String raw, List<Wallet> wallets) {
  final low = _frNorm(raw);
  if (low.isEmpty) return null;

  var dOff = 0;
  if (low.contains('avant hier')) {
    dOff = -2;
  } else if (RegExp(r'\bhier\b').hasMatch(low)) {
    dOff = -1;
  }

  String? wid;
  var wl = 0;
  for (final w in wallets) {
    final n = _frNorm(w.name);
    if (n.isEmpty) continue;
    if (n.length > wl && low.contains(n)) {
      wid = w.id;
      wl = n.length;
    }
  }
  var wname = '';
  if (wid != null) {
    for (final w in wallets) {
      if (w.id == wid) wname = _frNorm(w.name);
    }
  }

  // «vingt et un» / «soixante et onze»: الـet جوه الرقم مش فاصل بين عمليتين.
  final joined = low.replaceAllMapped(
      RegExp(r'\b(vingt|trente|quarante|cinquante|soixante) et (un|onze)\b'),
      (m) => '${m[1]} ${m[2]}');
  final parts = joined
      .split(RegExp(r'\b(?:et puis|et|puis|aussi|plus)\b|[,;]'))
      .map((x) => x.trim())
      .where((x) => x.isNotEmpty);

  final items = <VoiceItem>[];
  for (final c in parts) {
    final amt = _frAmount(c);
    if (amt <= 0) continue;
    final a = (amt * 100).round() / 100;
    final kind = _frIntent(c);

    if (kind == 'loan' ||
        kind == 'borrow' ||
        kind == 'repay' ||
        kind == 'payback') {
      final person = _frPerson(c, kind);
      items.add(VoiceItem(kind, '', a, person, needsPerson: person.isEmpty));
      continue;
    }

    final type = kind == 'income' ? 'income' : 'expense';
    var cat = 'أخرى';
    for (final r in _frCats) {
      if (r.$1 != type) continue;
      if (RegExp(r.$3).hasMatch(c)) {
        cat = r.$2;
        break;
      }
    }

    var note = c;
    if (wname.isNotEmpty) note = note.replaceAll(wname, ' ');
    final numWords = _frNum.keys.join('|');
    note = note
        .replaceAll(RegExp(r'\d+(?:\.\d+)?'), ' ')
        .replaceAll(RegExp('\\b(?:$numWords|et)\\b'), ' ')
        .replaceAll(
            RegExp(
                r'\b(?:depense|depenser|paye|payer|achete|acheter|pour|a|au|aux|le|la|les|un|une|des|du|de|mon|ma|mes|jai|ai|svp|stp|ajoute|note|enregistre|aujourdhui|hier|euro|euros|environ|chez|sur|dans|avec)\b'),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (note.isEmpty) note = cat;
    items.add(VoiceItem(type, cat, a, note));
  }

  if (items.isEmpty) {
    final q = qkParse(raw);
    if (q != null) items.add(VoiceItem(q.type, q.cat, q.amt, q.note));
  }
  if (items.isEmpty) return null;
  return VoiceResult(items, wid, dOff);
}



// ===== (531az) الإسباني: نفس بنية الفرنساوي بالحرف — أرقام، أفعال، فئات،
// كلمات إغلاق، أسماء أشخاص، وأمس/أول أمس.

const _esNum = <String, int>{
  'cero': 0, 'un': 1, 'uno': 1, 'una': 1, 'dos': 2, 'tres': 3, 'cuatro': 4,
  'cinco': 5, 'seis': 6, 'siete': 7, 'ocho': 8, 'nueve': 9, 'diez': 10,
  'once': 11, 'doce': 12, 'trece': 13, 'catorce': 14, 'quince': 15,
  'dieciseis': 16, 'diecisiete': 17, 'dieciocho': 18, 'diecinueve': 19,
  'veinte': 20, 'veintiuno': 21, 'veintidos': 22, 'veintitres': 23,
  'veinticuatro': 24, 'veinticinco': 25, 'veintiseis': 26, 'veintisiete': 27,
  'veintiocho': 28, 'veintinueve': 29, 'treinta': 30, 'cuarenta': 40,
  'cincuenta': 50, 'sesenta': 60, 'setenta': 70, 'ochenta': 80,
  'noventa': 90, 'cien': 100, 'ciento': 100, 'doscientos': 200,
  'trescientos': 300, 'cuatrocientos': 400, 'quinientos': 500,
  'seiscientos': 600, 'setecientos': 700, 'ochocientos': 800,
  'novecientos': 900, 'mil': 1000, 'millon': 1000000,
};

const _esCats = <(String, String, String)>[
  ('expense', 'أكل', r'comida|comi|almuerzo|cena|desayuno|restaurante|resto|cafe|cafeteria|supermercado|mercado|pan|pizza|snack|fruta'),
  ('expense', 'مواصلات', r'taxi|uber|careem|bus|metro|tren|gasolina|combustible|transporte|parking|aparcamiento|peaje|coche|autobus'),
  ('expense', 'فواتير', r'factura|luz|agua|internet|telefono|movil|alquiler|suscripcion|gas'),
  ('expense', 'تسوق', r'compra|ropa|camisa|zapatos|amazon|tienda|zapatillas'),
  ('expense', 'صحة', r'salud|medico|farmacia|medicina|hospital|dentista|clinica'),
  ('expense', 'ترفيه', r'cine|pelicula|juego|netflix|concierto|salida|entrada|espectaculo'),
  ('expense', 'تعليم', r'curso|libro|escuela|clase|universidad|leccion'),
  ('income', 'مرتب', r'sueldo|salario|nomina|paga'),
  ('income', 'شغل إضافي', r'freelance|prima|bono|proyecto|cliente|extra'),
  ('income', 'هدية', r'regalo|propina|donacion'),
];

const _esStop = <String>{
  'el', 'la', 'los', 'las', 'un', 'una', 'unos', 'unas', 'de', 'del', 'al',
  'a', 'en', 'con', 'para', 'por', 'mi', 'mis', 'y', 'e', 'o', 'que', 'hoy',
  'ayer', 'anteayer', 'gaste', 'gasto', 'pague', 'pagar', 'compre', 'comprar',
  'ingrese', 'gane', 'cobre', 'apunta', 'anota', 'registra', 'euro', 'euros',
  'dolar', 'dolares', 'libra', 'egp', 'usd', 'aproximadamente', 'sobre',
  'me', 'le', 'les', 'lo', 'se', 'fue', 'era', 'pesos',
};

String _esNorm(String s) {
  var x = s.toLowerCase();
  x = x.replaceAll(RegExp('[¿?¡!.,;:]'), ' ');
  x = x.replaceAll(RegExp('[áàä]'), 'a');
  x = x.replaceAll(RegExp('[éèë]'), 'e');
  x = x.replaceAll(RegExp('[íìï]'), 'i');
  x = x.replaceAll(RegExp('[óòö]'), 'o');
  x = x.replaceAll(RegExp('[úùü]'), 'u');
  x = x.replaceAll('ñ', 'n');
  x = x.replaceAll(RegExp(r'\s+'), ' ').trim();
  return x;
}

num _esAmount(String c) {
  final m = RegExp(r'\d+(?:\.\d+)?').firstMatch(c);
  if (m != null) return num.tryParse(m.group(0)!) ?? 0;
  final words = c
      .replaceAll('-', ' ')
      .replaceAll(RegExp(r'\by\b'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  num total = 0;
  num cur = 0;
  var hit = false;
  for (var i = 0; i < words.length; i++) {
    final n = _esNum[words[i]];
    if (n != null) {
      if (n == 100) {
        cur = (cur == 0 ? 1 : cur) * 100;
      } else if (n == 1000) {
        total += (cur == 0 ? 1 : cur) * 1000;
        cur = 0;
      } else if (n == 1000000) {
        total += (cur == 0 ? 1 : cur) * 1000000;
        cur = 0;
      } else {
        cur += n;
      }
      hit = true;
    } else if (hit) {
      break;
    }
  }
  return hit ? total + cur : 0;
}

String _esIntent(String c) {
  if (RegExp(r'\b(me presto|me prestaron|pedi prestado|tome prestado|debo)\b')
      .hasMatch(c)) {
    return 'borrow';
  }
  if (RegExp(r'\b(preste|prestar|le preste)\b').hasMatch(c)) return 'loan';
  if (RegExp(r'\b(me devolvio|me devolvieron|me pago|me pagaron)\b')
      .hasMatch(c)) {
    return 'repay';
  }
  if (RegExp(r'\b(devolvi|pague la deuda|salde)\b').hasMatch(c)) {
    return 'payback';
  }
  if (RegExp(r'\b(sueldo|salario|nomina|cobre|gane|ingreso|ingrese)\b')
      .hasMatch(c)) {
    return 'income';
  }
  return 'expense';
}

String _esPerson(String c, String kind) {
  final stop = <String>{..._esStop, ..._esNum.keys};
  RegExpMatch? r;
  if (kind == 'loan') {
    r = RegExp(r'\b(?:a|para)\s+([a-z]+)').firstMatch(c);
  } else if (kind == 'borrow') {
    r = RegExp(r'\b(?:me presto|me prestaron|de)\s+([a-z]+)').firstMatch(c);
  } else if (kind == 'repay') {
    r = RegExp(r'\b(?:me devolvio|me devolvieron|me pago|me pagaron)\s+([a-z]+)')
            .firstMatch(c) ??
        RegExp(r'\b([a-z]+)\s+me\s+(?:devolvio|pago)').firstMatch(c);
  } else if (kind == 'payback') {
    r = RegExp(r'\b(?:devolvi|pague)\s+(?:a\s+)?([a-z]+)').firstMatch(c);
  }
  var m = r?.group(1);
  if (m != null && stop.contains(m)) {
    final alt = RegExp(r'\b(?:a|de|para)\s+([a-z]+)')
        .allMatches(c)
        .map((x) => x.group(1) ?? '')
        .where((x) => x.isNotEmpty && !stop.contains(x));
    m = alt.isEmpty ? null : alt.first;
  }
  if (m == null || m.isEmpty) return '';
  return m[0].toUpperCase() + m.substring(1);
}

VoiceResult? _parseEs(String raw, List<Wallet> wallets) {
  final low = _esNorm(raw);
  if (low.isEmpty) return null;

  var dOff = 0;
  if (low.contains('anteayer') || low.contains('antes de ayer')) {
    dOff = -2;
  } else if (RegExp(r'\bayer\b').hasMatch(low)) {
    dOff = -1;
  }

  String? wid;
  var wl = 0;
  for (final w in wallets) {
    final n = _esNorm(w.name);
    if (n.isEmpty) continue;
    if (n.length > wl && low.contains(n)) {
      wid = w.id;
      wl = n.length;
    }
  }
  var wname = '';
  if (wid != null) {
    for (final w in wallets) {
      if (w.id == wid) wname = _esNorm(w.name);
    }
  }

  // «treinta y cinco» / «ciento veinte»: الـy جوه الرقم مش فاصل بين عمليتين.
  final joined = low.replaceAllMapped(
      RegExp(r'\b(treinta|cuarenta|cincuenta|sesenta|setenta|ochenta|noventa) y (un|uno|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve)\b'),
      (m) => '${m[1]} ${m[2]}');
  final parts = joined
      .split(RegExp(r'\b(?:y|e|tambien|luego|mas)\b|[,;]'))
      .map((x) => x.trim())
      .where((x) => x.isNotEmpty);

  final items = <VoiceItem>[];
  for (final c in parts) {
    final amt = _esAmount(c);
    if (amt <= 0) continue;
    final a = (amt * 100).round() / 100;
    final kind = _esIntent(c);

    if (kind == 'loan' ||
        kind == 'borrow' ||
        kind == 'repay' ||
        kind == 'payback') {
      final person = _esPerson(c, kind);
      items.add(VoiceItem(kind, '', a, person, needsPerson: person.isEmpty));
      continue;
    }

    final type = kind == 'income' ? 'income' : 'expense';
    var cat = 'أخرى';
    for (final r in _esCats) {
      if (r.$1 != type) continue;
      if (RegExp(r.$3).hasMatch(c)) {
        cat = r.$2;
        break;
      }
    }

    var note = c;
    if (wname.isNotEmpty) note = note.replaceAll(wname, ' ');
    final numWords = _esNum.keys.join('|');
    note = note
        .replaceAll(RegExp(r'\d+(?:\.\d+)?'), ' ')
        .replaceAll(RegExp('\\b(?:$numWords)\\b'), ' ')
        .replaceAll(
            RegExp(
                r'\b(?:gaste|gasto|pague|pagar|compre|comprar|ingrese|gane|cobre|apunta|anota|registra|para|por|con|en|el|la|los|las|un|una|unos|unas|de|del|al|a|mi|mis|y|e|o|que|hoy|ayer|anteayer|euro|euros|dolar|dolares|aproximadamente|sobre|en)\b'),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (note.isEmpty) note = cat;
    items.add(VoiceItem(type, cat, a, note));
  }

  if (items.isEmpty) {
    final q = qkParse(raw);
    if (q != null) items.add(VoiceItem(q.type, q.cat, q.amt, q.note));
  }
  if (items.isEmpty) return null;
  return VoiceResult(items, wid, dOff);
}

VoiceResult? parseVoice(String raw, List<Wallet> wallets, String lang,
    {Map<String, dynamic>? learned, Map<String, dynamic>? learnedW}) {
  if (lang == 'en') return _parseEn(raw, wallets);
  if (lang == 'fr') return _parseFr(raw, wallets);
  if (lang == 'es') return _parseEs(raw, wallets);
  final orig = raw
      .replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}')
      .replaceAll(RegExp('[،,؟?!]'), ' ')
      .replaceAll(RegExp(r'\.(?!\d)'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();
  if (orig.isEmpty) return null;
  final t0 = [for (final o in orig) vNorm(o)];
  // (444) الماسك بيتشال من t و orig مع بعض، عشان الفهرس يفضل واحد
  // في الاتنين: _classify بيقرا الكلمة الأصلية بفهرس من t.
  final keep = _demoteWahid(t0);
  final t = [for (var i = 0; i < t0.length; i++) if (keep[i]) t0[i]];
  final org = [for (var i = 0; i < orig.length; i++) if (keep[i]) orig[i]];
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
  gs = [for (final g in gs) if (!(g.e + 1 < t.length && _qtyAll.contains(t[g.e + 1]))) g];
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
    final it = _classify(t, org, idx, gs[k], wUsed, dUsed, k > 0, learned);
    if (it != null) items.add(it);
  }
  return VoiceResult(items, wid, dOff);
}

VoiceItem? _classify(List<String> t, List<String> orig, List<int> idx, _G g,
    Set<String> wUsed, Set<String> dUsed, bool later, Map<String, dynamic>? learned) {
  final seg = [for (final i in idx) t[i]];
  final text = ' ${seg.join(' ')} ';
  var kind = 'expense';
  // (273) القاموس الأول: أقوى دليل هو الفعل اللي قاله
  String? lx;
  for (final w in seg) {
    final k = intentOfWord(w);
    if (k == null) continue;
    if (k == 'loan' || k == 'borrow' || k == 'transfer' || k == 'repay') {
      lx = k;
      break;
    }
    lx ??= k;
  }
  if (seg.any(_isLoanW)) {
    kind = 'loan';
  } else if (seg.any(_isBorrowW) || _isTookFrom(seg)) {
    kind = 'borrow';
  } else if (_incV.hasMatch(text) || (_sal.hasMatch(text) && !_expV.hasMatch(text))) {
    kind = 'income';
  } else if (lx != null && lx != 'expense') {
    kind = lx;
  }
  final numIdx = {for (var i = g.s; i <= g.e; i++) i};
  final plain = <int>[];
  for (final i in idx) {
    final w = t[i];
    if (numIdx.contains(i) || _currAll.contains(w) || dUsed.contains(w) || wUsed.contains(w)) continue;
    final sp = ' $w ';
    if (_stopAll.contains(w) || _expV.hasMatch(sp) || _incV.hasMatch(sp)) continue;
    // (449) فعل في آخر الجملة بادئ بـ«و» («واشتريت») كان بيدخل في الملاحظة.
    final bsp = ' ${_bareW(w)} ';
    if (_expV.hasMatch(bsp) || _incV.hasMatch(bsp)) continue;
    if (_isLoanW(w) || _isBorrowW(w) || _kTook.contains(vNorm(_bareW(w)))) continue;
    plain.add(i);
  }
  final noteTk = [for (final i in plain) orig[i]];
  if (later && noteTk.isNotEmpty) {
    final f = vNorm(noteTk[0]);
    if (f.length > 3 && f[0] == 'و' && _numTok(f) == null) noteTk[0] = noteTk[0].substring(1);
  }
  final amt = (g.val * 100).round() / 100;
  if (kind == 'loan' || kind == 'borrow') {
    // (454) الشخص بيتقرا من اللي بعد الفعل، مش من أول الجملة: الكلام اللي
    // قبل «سلفت» سياق، ومش اسم.
    var vAt = -1;
    for (var j = 0; j < seg.length; j++) {
      final isV = kind == 'loan' ? _isLoanW(seg[j]) : _isBorrowW(seg[j]);
      if (isV) {
        vAt = j;
        break;
      }
    }
    final plainAfter = <String>[
      for (var j = 0; j < idx.length; j++)
        if (plain.contains(idx[j]) &&
            (vAt < 0 || j > vAt) &&
            (vAt >= 0 || !numIdx.contains(idx[j])))
          orig[idx[j]]
    ];
    final person = _personOf(plainAfter);
    return VoiceItem(kind, 'الديون', amt, person, needsPerson: person.isEmpty);
  }
  final seg0 = seg.join(' ');
  String? cat;
  // (273) البند من القاموس (كلمة = بند) قبل تخمين الـ regex
  for (final w in seg) {
    final k = catOfWord(w);
    if (k != null) {
      cat = k;
      break;
    }
  }
  for (final c in _cats) {
    if (cat != null) break;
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

// ---------- إنجليزي ----------

/// أرقام بالحروف: twenty five = 25، one hundred = 100
const _enNum = <String, int>{
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7,
  'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11, 'twelve': 12, 'thirteen': 13,
  'fourteen': 14, 'fifteen': 15, 'sixteen': 16, 'seventeen': 17, 'eighteen': 18,
  'nineteen': 19, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
  'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
};

/// نفس بنود العربي بالظبط (الأسماء المخزّنة عربي، والترجمة بتحصل وقت العرض)
const _enCats = <(String, String, String)>[
  ('expense', 'أكل', r'food|lunch|dinner|breakfast|coffee|tea|restaurant|cafe|grocery|groceries|meal|snack|eat'),
  ('expense', 'مواصلات', r'taxi|uber|careem|bus|metro|train|fuel|petrol|gas|transport|ride|parking'),
  ('expense', 'فواتير', r'bill|electric|electricity|water|internet|phone|mobile|rent|invoice|subscription'),
  ('expense', 'تسوق', r'shop|shopping|clothes|shirt|shoes|amazon|store|bought|buy'),
  ('expense', 'صحة', r'health|doctor|pharmacy|medicine|hospital|dentist|clinic'),
  ('expense', 'ترفيه', r'cinema|movie|game|netflix|concert|fun|ticket'),
  ('expense', 'تعليم', r'course|book|school|class|university|lesson'),
  ('income', 'مرتب', r'salary|paycheck|wage|payroll'),
  ('income', 'شغل إضافي', r'freelance|bonus|project|client|overtime|commission'),
  ('income', 'هدية', r'gift|present|eidiya'),
];

const _enStop = <String>{
  'me', 'to', 'from', 'my', 'the', 'a', 'an', 'back', 'and', 'then', 'also', 'plus',
  'for', 'on', 'at', 'of', 'in', 'with', 'i', 'im', 'was', 'it', 'that', 'this',
  'please', 'add', 'log', 'record', 'spent', 'spend', 'paid', 'pay', 'bought', 'buy',
  'received', 'got', 'earned', 'income', 'expense', 'today', 'yesterday', 'dollar',
  'dollars', 'pound', 'pounds', 'egp', 'usd', 'hundred', 'thousand', 'million',
  'some', 'about', 'around',
};

num _enAmount(String c) {
  final m = RegExp(r'\d+(?:\.\d+)?').firstMatch(c);
  if (m != null) return num.tryParse(m.group(0)!) ?? 0;
  num total = 0;
  num cur = 0;
  var hit = false;
  for (final w in c.split(RegExp(r'[\s\-]+'))) {
    final n = _enNum[w];
    if (n != null) {
      cur += n;
      hit = true;
    } else if (w == 'hundred') {
      cur = (cur == 0 ? 1 : cur) * 100;
      hit = true;
    } else if (w == 'thousand') {
      total += (cur == 0 ? 1 : cur) * 1000;
      cur = 0;
      hit = true;
    } else if (w == 'million') {
      total += (cur == 0 ? 1 : cur) * 1000000;
      cur = 0;
      hit = true;
    } else if (hit && w != 'and') {
      break;
    }
  }
  return hit ? total + cur : 0;
}

String _enIntent(String c) {
  if (RegExp(r'\bborrowed\b').hasMatch(c)) return 'borrow';
  if (RegExp(r'\b(lent|loaned)\b').hasMatch(c)) return 'loan';
  if (RegExp(r'paid me back|repaid me|gave me back').hasMatch(c)) return 'repay';
  if (RegExp(r'paid back|repaid|returned').hasMatch(c)) return 'payback';
  if (RegExp(r'\b(received|got paid|earned|income|salary|deposited|paycheck)\b').hasMatch(c)) {
    return 'income';
  }
  return 'expense';
}

String _enPerson(String c, String kind) {
  final stop = <String>{..._enStop, ..._enNum.keys};
  RegExpMatch? r;
  if (kind == 'loan') {
    r = RegExp(r'\bto\s+([a-z]+)').firstMatch(c) ??
        RegExp(r'\b(?:lent|loaned)\s+([a-z]+)').firstMatch(c);
  } else if (kind == 'borrow') {
    r = RegExp(r'\bfrom\s+([a-z]+)').firstMatch(c);
  } else if (kind == 'repay') {
    r = RegExp(r'\b([a-z]+)\s+(?:paid me back|repaid me|gave me back)').firstMatch(c);
  } else if (kind == 'payback') {
    r = RegExp(r'\b(?:paid back|repaid|returned)\s+(?:to\s+)?([a-z]+)').firstMatch(c);
  }
  var m = r?.group(1);
  if (m != null && stop.contains(m)) {
    final alt = RegExp(r'\b(?:to|from)\s+([a-z]+)')
        .allMatches(c)
        .map((x) => x.group(1) ?? '')
        .where((x) => x.isNotEmpty && !stop.contains(x));
    m = alt.isEmpty ? null : alt.first;
  }
  if (m == null || m.isEmpty) return '';
  return m[0].toUpperCase() + m.substring(1);
}

/// إنجليزي: مبلغ بالحروف أو أرقام، نية (صرف/دخل/سلفة/سداد)، شخص للسلف،
/// محفظة بالاسم، وامبارح، وأكتر من عملية في نفس الجملة.
VoiceResult? _parseEn(String raw, List<Wallet> wallets) {
  var low = raw
      .toLowerCase()
      .replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}');
  low = low.replaceAll(RegExp(r'[?!]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (low.isEmpty) return null;

  var dOff = 0;
  if (low.contains('day before yesterday')) {
    dOff = -2;
  } else if (RegExp(r'\byesterday\b').hasMatch(low)) {
    dOff = -1;
  }

  // المحفظة: أطول اسم متطابق
  String? wid;
  var wl = 0;
  for (final w in wallets) {
    final n = w.name.toLowerCase().trim();
    if (n.isEmpty) continue;
    if (n.length > wl && low.contains(n)) {
      wid = w.id;
      wl = n.length;
    }
  }
  var wname = '';
  if (wid != null) {
    for (final w in wallets) {
      if (w.id == wid) wname = w.name.toLowerCase().trim();
    }
  }

  final parts = low
      .split(RegExp(r'\b(?:and then|and|then|also|plus)\b|[,;]|\.(?!\d)'))
      .map((x) => x.trim())
      .where((x) => x.isNotEmpty);

  final items = <VoiceItem>[];
  for (final c in parts) {
    final amt = _enAmount(c);
    if (amt <= 0) continue;
    final a = (amt * 100).round() / 100;
    final kind = _enIntent(c);

    if (kind == 'loan' || kind == 'borrow' || kind == 'repay' || kind == 'payback') {
      final person = _enPerson(c, kind);
      items.add(VoiceItem(kind, '', a, person, needsPerson: person.isEmpty));
      continue;
    }

    final type = kind == 'income' ? 'income' : 'expense';
    var cat = 'أخرى';
    for (final r in _enCats) {
      if (r.$1 != type) continue;
      if (RegExp(r.$3).hasMatch(c)) {
        cat = r.$2;
        break;
      }
    }

    var note = c;
    if (wname.isNotEmpty) note = note.replaceAll(wname, ' ');
    final numWords = _enNum.keys.join('|');
    note = note
        .replaceAll(RegExp(r'\d+(?:\.\d+)?'), ' ')
        .replaceAll(RegExp('\\b(?:$numWords|hundred|thousand|million|and)\\b'), ' ')
        .replaceAll(
            RegExp(
                r'\b(?:spent|spend|paid|pay|bought|buy|on|for|at|the|a|an|i|my|please|add|log|record|expense|income|received|got|earned|today|yesterday|dollars?|pounds?|egp|usd|some|about|around)\b'),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (note.isEmpty) note = cat;
    items.add(VoiceItem(type, cat, a, note));
  }

  if (items.isEmpty) {
    final q = qkParse(raw);
    if (q != null) items.add(VoiceItem(q.type, q.cat, q.amt, q.note));
  }
  if (items.isEmpty) return null;
  return VoiceResult(items, wid, dOff);
}
