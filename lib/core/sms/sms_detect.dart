import '../data/accounts_data.dart';
import '../models/models.dart';
import 'bank_sms.dart';
import 'sms_fail.dart';
import 'bill_sms.dart';
import 'sms_inbox.dart';

/// مصدر معروف بالاسم (192). الأسماء القوية بتحدد المصدر من النص أو من اسم المرسل،
/// والعبارات الأضعف بتزوّد النقاط بس.
class SmsKnown {
  final String key, name, type;
  final List<String> names;
  final List<String> phrases;
  const SmsKnown(this.key, this.name, this.type, this.names, [this.phrases = const []]);
}

/// نتيجة قراءة رسالة. ok لو طلعت حركة أو فاتورة.
/// why: '' تمام · 'amount' مفيش مبلغ · 'direction' المبلغ لقيناه والاتجاه لأ ·
/// 'notmoney' مش حركة فلوس (كود تحقق مثلاً).
class SmsParsed {
  final BankSms? tx;
  final BillSms? bill;
  final String key;
  final String? type;
  final String why;
  const SmsParsed({this.tx, this.bill, this.key = '', this.type, this.why = ''});
  bool get ok => tx != null || bill != null;
}

/// كشف المصدر من النص وتوجيه الرسالة (192). القوالب المصرية المعروفة هي
/// المسار عالي الثقة، وأي حاجة تانية بتعدّي على المفكّك العام.
class SmsRoute {
  static const List<SmsKnown> known = [
    SmsKnown('alexbank', 'ALEXBANK', 'bank',
        ['ALEXBANK', 'ALEX BANK', 'BANK OF ALEXANDRIA', 'بنك الاسكندريه', 'البنك الاسكندريه'],
        ['لقد استقبلت تحويل لحظي', 'ماكينه السحب']),
    SmsKnown('vfcash', 'VF Cash', 'wallet',
        ['VF-CASH', 'VFCASH', 'VF CASH', 'VODAFONE CASH', 'فودافون كاش', 'محفظتك'],
        ['تاريخ العمليه']),
    SmsKnown('etisalat', 'Etisalat Cash', 'wallet',
        ['اتصالات كاش', 'ETISALAT CASH', 'ETISALATCASH', 'E& CASH', 'EAND CASH', 'اي اند كاش'],
        ['محفظه اتصالات']),
    SmsKnown('nbe', 'NBE', 'bank',
        ['البنك الاهلي', 'NATIONAL BANK OF EGYPT', 'NBE'], ['الاهلي المصري']),
    SmsKnown('banquemisr', 'Banque Misr', 'bank',
        ['بنك مصر', 'BANQUE MISR', 'BANQUEMISR'], []),
    SmsKnown('cib', 'CIB', 'bank', ['البنك التجاري الدولي', 'CIB'], []),
    SmsKnown('qnb', 'QNB', 'bank', ['QNB', 'بنك قطر الوطني'], []),
    SmsKnown('instapay', 'InstaPay', 'wallet', ['INSTAPAY', 'انستا باي', 'انستاباي'], []),
    SmsKnown('orange', 'Orange DSL', 'bills', ['ORANGE DSL', 'ORANGE', 'اورنج'], []),
    // (526) بقية البنوك والمحافظ المصرية: أسماء بس، من غير أي عبارات من نص
    // الرسالة. العبارات اللي مش متأكد من صياغتها مبتتكتبش — الرسالة بتعدّي
    // على المفكّك العام، والمصدر بيتعرف من اسم المرسل.
    SmsKnown('banqueducaire', 'Banque du Caire', 'bank',
        ['BANQUE DU CAIRE', 'بنك القاهرة'], []),
    SmsKnown('hsbc', 'HSBC', 'bank', ['HSBC'], []),
    SmsKnown('barclays', 'Barclays', 'bank', ['BARCLAYS', 'باركليز'], []),
    SmsKnown('creditag', 'Credit Agricole', 'bank',
        ['CREDIT AGRICOLE', 'كريدي اجريكول'], []),
    SmsKnown('aaib', 'AAIB', 'bank',
        ['AAIB', 'ARAB AFRICAN', 'البنك العربي الافريقي'], []),
    SmsKnown('faisal', 'Faisal Bank', 'bank', ['FAISAL', 'بنك فيصل'], []),
    SmsKnown('aib', 'Arab Investment Bank', 'bank',
        ['ARAB INVESTMENT BANK', 'بنك الاستثمار العربي'], []),
    SmsKnown('egbank', 'EGBANK', 'bank', ['EGBANK'], []),
    SmsKnown('adib', 'ADIB', 'bank',
        ['ADIB', 'ابو ظبي الاسلامي', 'ابوظبي الاسلامي'], []),
    SmsKnown('albaraka', 'Al Baraka', 'bank', ['AL BARAKA', 'البركة'], []),
    SmsKnown('mashreq', 'Mashreq', 'bank', ['MASHREQ', 'المشرق'], []),
    SmsKnown('enbd', 'Emirates NBD', 'bank',
        ['EMIRATES NBD', 'الامارات NBD'], []),
    SmsKnown('saib', 'SAIB', 'bank', ['SAIB'], []),
    SmsKnown('attijari', 'Attijariwafa', 'bank', ['ATTIJARIWAFA', 'التجاري وفا'], []),
    SmsKnown('abk', 'Al Ahli Kuwaiti', 'bank',
        ['AL AHLI KUWAITI', 'الاهلي الكويتي'], []),
    SmsKnown('fab', 'First Abu Dhabi', 'bank',
        ['FIRST ABU DHABI', 'ابو ظبي الاول'], []),
    SmsKnown('abe', 'Agricultural Bank', 'bank',
        ['AGRICULTURAL BANK', 'البنك الزراعي'], []),
    SmsKnown('idb', 'Industrial Development', 'bank',
        ['INDUSTRIAL DEVELOPMENT', 'التنمية الصناعية'], []),
    SmsKnown('scb', 'Suez Canal Bank', 'bank', ['SUEZ CANAL', 'قناة السويس'], []),
    SmsKnown('hdb', 'Housing & Development', 'bank',
        ['HOUSING AND DEVELOPMENT', 'التعمير والاسكان'], []),
    SmsKnown('etisalatcash', 'Etisalat Cash', 'wallet',
        ['ETISALAT CASH', 'اتصالات كاش'], []),
    SmsKnown('orangecash', 'Orange Cash', 'wallet',
        ['ORANGE CASH', 'اورنج كاش'], []),
    SmsKnown('wepay', 'WE Pay', 'wallet', ['WE PAY', 'WE-PAY'], []),
    SmsKnown('valu', 'Valu', 'wallet', ['VALU', 'فاليو'], []),
    SmsKnown('fawry', 'Fawry', 'wallet', ['FAWRY', 'فوري'], []),
    SmsKnown('meeza', 'Meeza', 'wallet', ['MEEZA', 'ميزة'], []),
    SmsKnown('aman', 'Aman', 'wallet', ['AMAN', 'امان'], []),
    SmsKnown('masary', 'Masary', 'wallet', ['MASARY', 'ميسري'], []),
    SmsKnown('telda', 'Telda', 'wallet', ['TELDA', 'تيلدا'], []),
    SmsKnown('paymob', 'Paymob', 'wallet', ['PAYMOB', 'باي موب'], []),
  ];

  /// توحيد الحروف المتشابهة والحروف الكبيرة عشان المقارنة تبقى بسيطة. طول النص
  /// ما بيتغيرش (استبدال حرف بحرف) فمواضع التطابق بتنطبق على النص الأصلي.
  static String fold(String s) {
    final b = StringBuffer();
    for (final r in s.toUpperCase().runes) {
      final c = String.fromCharCode(r);
      if (c == 'أ' || c == 'إ' || c == 'آ' || c == 'ٱ') {
        b.write('ا');
      } else if (c == 'ة') {
        b.write('ه');
      } else if (c == 'ى') {
        b.write('ي');
      } else {
        b.write(c);
      }
    }
    return b.toString();
  }

  static final RegExp _latinOnly = RegExp(r'^[A-Z0-9 &\-]+$');

  /// الاسم الإنجليزي القصير بيتطابق ككلمة كاملة بس (NBE مثلاً)، والباقي contains.
  static int _hits(String f, String name) {
    final n = fold(name);
    if (n.isEmpty) return 0;
    if (_latinOnly.hasMatch(n) && n.length <= 4) {
      return RegExp('(?<![A-Z0-9])${RegExp.escape(n)}(?![A-Z0-9])').allMatches(f).isEmpty ? 0 : 1;
    }
    return f.contains(n) ? 1 : 0;
  }

  /// مفتاح المصدر من اسمه: معروف (alexbank) أو شكل مبسّط من الاسم.
  static String keyFor(String name) {
    final f = fold(name);
    for (final k in known) {
      for (final n in k.names) {
        if (_hits(f, n) > 0) return k.key;
      }
    }
    final slug = f.replaceAll(RegExp(r'[^A-Z0-9\u0600-\u06FF]+'), '');
    return slug.isEmpty ? 'other' : slug.toLowerCase();
  }

  static SmsKnown? _knownByKey(String key) {
    for (final k in known) {
      if (k.key == key) return k;
    }
    return null;
  }

  /// أنسب مصدر للنص: المصادر المضافة للمستخدم + المعروفة. بيرجع null لو مفيش
  /// دليل كفاية (3 نقاط على الأقل) أو لو اتنين متساويين.
  static ({String key, String name, String type})? detect(String text, List<SmsSource> user) {
    final f = fold(text);
    final score = <String, int>{};
    final meta = <String, ({String name, String type})>{};
    for (final k in known) {
      var s = 0;
      for (final n in k.names) {
        s += _hits(f, n) * 3;
      }
      for (final p in k.phrases) {
        s += _hits(f, p);
      }
      if (s > 0) {
        score[k.key] = (score[k.key] ?? 0) + s;
        meta[k.key] = (name: k.name, type: k.type);
      }
    }
    for (final u in user) {
      final h = _hits(f, u.name);
      if (h == 0) continue;
      final key = keyFor(u.name);
      score[key] = (score[key] ?? 0) + 3;
      meta[key] = (name: u.name, type: u.type);
    }
    String? best;
    var top = 0;
    var tie = false;
    for (final e in score.entries) {
      if (e.value > top) {
        top = e.value;
        best = e.key;
        tie = false;
      } else if (e.value == top) {
        tie = true;
      }
    }
    if (best == null || top < 3 || tie) return null;
    final m = meta[best]!;
    return (key: best, name: m.name, type: m.type);
  }

  /// اختيارات المصدر في شيت السؤال: مصادر المستخدم أولاً، وبعدها المعروفة
  /// اللي مش مضافة (من غير تكرار).
  static List<SmsSource> choices(AppData d) {
    final out = <SmsSource>[];
    final seen = <String>{};
    for (final s in SmsInbox.sources(d)) {
      if (seen.add(keyFor(s.name))) out.add(s);
    }
    for (final k in known) {
      if (seen.add(k.key)) out.add(SmsSource(k.name, k.type));
    }
    return out;
  }

  /// العملة اللي في الرسالة هي عملة التطبيق ولا لأ؟ null أو فاضية = نفس العملة.
  static bool sameCur(String? c, String appCur) {
    if (c == null || c.isEmpty) return true;
    CurInfo? app;
    for (final i in kCurrencies) {
      if (i.sym == appCur || i.code == appCur) app = i;
    }
    if (app == null) return c.toUpperCase() == appCur.toUpperCase();
    if (c.toUpperCase() == app.code) return true;
    return app.nameAr.contains(c);
  }

  static String? _family(String key) =>
      (key == 'alexbank' || key == 'vfcash') ? key : null;

  /// قراءة نص (لصق): المسار عالي الثقة (قوالب) الأول، وبعده المفكّك العام.
  /// forceKey/forceType: مصدر اختاره المستخدم. forceDir: 'in' أو 'out' لو اختاره.
  static SmsParsed parseText(String raw, AppData d,
      {String? forceKey,
      String? forceType,
      String? forceDir,
      bool strict = false,
      DateTime? now}) {
    final text = BankSmsParser.trimTail(BankSmsParser.normalize(raw));
    String? key = forceKey;
    String? type = forceType;
    if (key == null) {
      final g = detect(text, SmsInbox.sources(d));
      if (g != null) {
        key = g.key;
        type = g.type;
      }
    }
    if (type == null && key != null) type = _knownByKey(key)?.type;

    if (type == null || type == 'bills') {
      final b = BillSmsParser.parse(raw, now: now);
      if (b != null) return SmsParsed(bill: b, key: 'orange', type: 'bills');
      if (type == 'bills') return SmsParsed(key: key ?? '', type: type, why: 'amount');
    }

    BankSms? tx;
    if (key == null) {
      tx = BankSmsParser.parse(raw, now: now);
    } else {
      final fam = _family(key);
      if (fam != null) tx = BankSmsParser.parse(raw, now: now, family: fam);
    }
    if (tx != null) return SmsParsed(tx: tx, key: tx.source, type: type);

    return GenericSmsParser.parse(text, key ?? 'other', type, now: now, dir: forceDir, strict: strict);
  }

  /// القراءة التلقائية: الرسالة جاية من مرسل معلن (نوعه بنك أو محفظة).
  /// القالب الأول، وبعده المفكّك العام بشرط صارم (اتجاه + مرجع أو رصيد أو تاريخ)
  /// عشان إعلانات المرسل ما تتحولش حركات. بيرجع null لو مش حركة.
  static BankSms? parseAuto(String body, String? sender, AppData d,
          {DateTime? now}) =>
      parseAutoParsed(body, sender, d, now: now).tx;

  /// (558) نفس القراءة التلقائية، بس بترجّع سبب الفشل كمان عشان قايمة
  /// «رسائل مقدرناش نقراها» تقول السبب الحقيقي بدل كلمة مطاطة.
  static SmsParsed parseAutoParsed(String body, String? sender, AppData d,
      {DateTime? now, DateTime? arrivedAt}) {
    if (sender == null || sender.isEmpty) {
      final t = BankSmsParser.parse(body, now: now, arrivedAt: arrivedAt);
      return SmsParsed(
          tx: t, key: t?.source ?? '', why: t == null ? SmsFail.amount : '');
    }
    SmsSource? src;
    final sf = fold(sender);
    for (final s in SmsInbox.sources(d)) {
      final n = fold(s.name).trim();
      if (n.isNotEmpty && (sf == n || sf.contains(n))) {
        src = s;
        break;
      }
    }
    if (src == null) {
      return const SmsParsed(why: SmsFail.unknown);
    }
    final key = keyFor(src.name);
    final fam = _family(key);
    String? famWhy;
    if (fam != null) {
      final t = BankSmsParser.parse(body,
          now: now,
          family: fam,
          arrivedAt: arrivedAt,
          fail: (r) => famWhy ??= r);
      if (t != null) return SmsParsed(tx: t, key: t.source, type: src.type);
    }
    final text = BankSmsParser.trimTail(BankSmsParser.normalize(body));
    // (559) المفكّك العام بياخد وقت الوصول كـ«الآن»: لو الرسالة مفيهاش تاريخ
    // بيستخدمه، ولو فيها تاريخ من غير سنة بيكمّل بسنة الوصول.
    final g = GenericSmsParser.parse(text, key, src.type,
        now: arrivedAt ?? now, strict: true);
    if (g.ok) return g;
    // سبب قالب البنك أدق من سبب المفكّك العام لما الاتنين فشلوا.
    return SmsParsed(
        key: key,
        type: src.type,
        why: famWhy ?? (g.why.isEmpty ? SmsFail.unknown : g.why));
  }
}

/// مفكّك عام لحركات الفلوس (192): مش مربوط ببلد ولا بنك. بيفهم الحركة من
/// طبيعتها: كلمات الاتجاه (عربي وإنجليزي)، أسماء العملات ورموزها لدول عربية،
/// أرقام شرقية وغربية، فاصلة أو نقطة عشرية، وأكتر من شكل تاريخ. أي نتيجة منه
/// guess=true (محتاجة مراجعة) ومش بتتسجل إلا بعد تأكيد المستخدم.
class GenericSmsParser {
  // (النص بعد التوحيد، كود العملة أو null لو الكلمة مش بتحدد عملة بعينها).
  static const List<(String, String?)> _curTokens = [
    ('EGP', 'EGP'), ('L.E', 'EGP'), ('LE', 'EGP'), ('جنيه مصري', 'EGP'), ('جنيها', null),
    ('جنيه', null), ('ج.م', 'EGP'), ('جم', 'EGP'),
    ('SAR', 'SAR'), ('SR', 'SAR'), ('ر.س', 'SAR'), ('ريال سعودي', 'SAR'),
    ('ريال', null), ('RIYAL', null), ('RIAL', null),
    ('AED', 'AED'), ('DHS', 'AED'), ('د.إ', 'AED'), ('د.ا', 'AED'), ('درهم', null),
    ('KWD', 'KWD'), ('KD', 'KWD'), ('د.ك', 'KWD'),
    ('QAR', 'QAR'), ('QR', 'QAR'), ('ر.ق', 'QAR'),
    ('BHD', 'BHD'), ('BD', 'BHD'), ('د.ب', 'BHD'),
    ('OMR', 'OMR'), ('RO', 'OMR'), ('ر.ع', 'OMR'),
    ('JOD', 'JOD'), ('JD', 'JOD'), ('د.ا', 'JOD'), ('DINAR', null), ('دينار', null),
    ('IQD', 'IQD'), ('د.ع', 'IQD'), ('LBP', 'LBP'), ('ل.ل', 'LBP'), ('ليره', null),
    ('MAD', 'MAD'), ('TND', 'TND'), ('DZD', 'DZD'), ('LYD', 'LYD'), ('SDG', 'SDG'),
    ('YER', 'YER'), ('SYP', 'SYP'),
    ('USD', 'USD'), (r'$', 'USD'), ('دولار', 'USD'),
    ('EUR', 'EUR'), ('€', 'EUR'), ('يورو', 'EUR'),
    ('GBP', 'GBP'), ('£', 'GBP'),
  ];

  static final Map<String, String?> _curMap = {
    for (final e in _curTokens) SmsRoute.fold(e.$1): e.$2,
  };

  static final String _curSrc = _buildCur();

  static String _buildCur() {
    final toks = [for (final e in _curTokens) SmsRoute.fold(e.$1)]..sort((a, b) => b.length.compareTo(a.length));
    final parts = <String>[];
    for (final t in toks) {
      final esc = RegExp.escape(t);
      if (RegExp(r'^[A-Z.]+$').hasMatch(t)) {
        parts.add('(?<![A-Z])$esc(?![A-Z])');
      } else if (RegExp(r'[\u0621-\u064A]').hasMatch(t)) {
        parts.add('(?<![\u0621-\u064A])$esc(?![\u0621-\u064A])');
      } else {
        parts.add(esc);
      }
    }
    return '(?:${parts.join('|')})';
  }

  static const String _numSrc = r'([0-9]+(?:[.,][0-9]+)*)';

  /// (526) الرسالة شكلها فلوس؟ مبلغ + عملة، من غير أي افتراض عن مصدرها.
  /// بتتستخدم للمرسل اللي مش معلن: بنسأل المستخدم يضيفه بدل ما نتجاهله.
  static bool looksLikeMoney(String raw) {
    final f = SmsRoute.fold(raw);
    final s = f.length == raw.length ? raw : f;
    return RegExp(_numSrc + r'\s*' + _curSrc).hasMatch(s) ||
        RegExp(_curSrc + r'\s*' + _numSrc).hasMatch(s);
  }

  static final RegExp _amtKw = RegExp(
      r'(?:بمبلغ|مبلغ|قيمه|وقدره|AMOUNT|AMT|VALUE)\s*:?\s*(' + _curSrc + r')?\s*' + _numSrc);
  static final RegExp _amtAfter = RegExp(_numSrc + r'\s*(' + _curSrc + r')');
  static final RegExp _amtBefore = RegExp(r'(' + _curSrc + r')\s*' + _numSrc);
  static final RegExp _bal = RegExp(
      r'(?:الرصيد|رصيد|AVAILABLE BALANCE|AVAIL\.? BAL(?:ANCE)?|BALANCE|BAL)[^0-9]{0,40}?' + _numSrc);
  static final RegExp _fee = RegExp(
      r'(?:مصاريف الخدمه|رسوم|FEES?|CHARGES?)[^0-9]{0,20}?' + _numSrc);
  static final RegExp _id = RegExp(
      r'(?:رقم\s*(?:العمليه|المعامله|المرجع|المرجعي|الايصال)|العمليه\s*رقم|المعامله\s*رقم|REF(?:ERENCE)?(?:\s*(?:NO|NUMBER|ID|#))?|TXN(?:\s*ID)?|TRANSACTION\s*(?:ID|NO|NUMBER)|AUTH(?:\s*CODE)?)\s*[:#]?\s*([0-9A-Z]{6,})');

  static const List<String> _in = [
    'استقبلت', 'استلمت', 'تم استلام', 'تم استقبال', 'استلام', 'ايداع', 'اضافه', 'وارد',
    'وارده', 'راتب', 'CREDITED', 'CREDIT', 'RECEIVED', 'DEPOSITED', 'DEPOSIT', 'INCOMING',
    'SALARY',
  ];
  static const List<String> _out = [
    'تم دفع', 'دفع', 'قمت بتحويل', 'تم تحويل', 'تحويل صادر', 'تم سحب', 'سحب', 'تم خصم',
    'خصم مبلغ', 'شراء', 'سداد', 'مدين', 'صادر', 'ارسلت', 'تم ارسال', 'DEBITED', 'DEBIT',
    'PURCHASED', 'PURCHASE', 'PAID', 'PAYMENT', 'WITHDRAWN', 'WITHDRAWAL', 'SPENT', 'SENT',
    'TRANSFERRED', 'TRANSFER TO',
  ];
  static const List<String> _refund = [
    'استرداد', 'استرجاع', 'مرتجع', 'ارجاع', 'REFUND', 'REVERSAL', 'REVERSED',
  ];
  static const List<String> _otp = [
    'OTP', 'رمز التحقق', 'كود التحقق', 'VERIFICATION CODE', 'ONE TIME', 'ONE-TIME',
    'PASSCODE', 'كلمه السر', 'كلمه المرور',
  ];

  static const List<String> _stop = [
    'ON', 'IN', 'AT', 'USING', 'WITH', 'REF', 'BAL', 'AVAILABLE', 'BALANCE', 'DATE', 'VIA',
    'يوم', 'بتاريخ', 'رصيد', 'الرصيد', 'رقم', 'في', 'علي', 'على', 'بمبلغ', 'عبر', 'بواسطه',
  ];

  static final RegExp _outTrig = RegExp(
      r'(?<![A-Z])(?:TO|AT|MERCHANT)(?![A-Z])|(?<![\u0621-\u064A])(?:الي|الى|لدى|عند)(?![\u0621-\u064A])');
  static final RegExp _inTrig = RegExp(
      r'(?<![A-Z])FROM(?![A-Z])|(?<![\u0621-\u064A])(?:من|بواسطه)(?![\u0621-\u064A])');

  static const List<String> _en = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];
  static const List<String> _ar = [
    'يناير', 'فبراير', 'مارس', 'ابريل', 'مايو', 'يونيو', 'يوليو', 'اغسطس', 'سبتمبر',
    'اكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  /// "1,500.00" "1.500,00" "30,5" "12.500": آخر فاصل هو العشري لو الاتنين موجودين،
  /// وفاصلة واحدة وبعدها 3 أرقام = آلاف، ونقطة واحدة = عشري.
  static num? _num(String? raw) {
    if (raw == null) return null;
    var s = raw;
    final c = s.lastIndexOf(',');
    final d = s.lastIndexOf('.');
    if (c >= 0 && d >= 0) {
      final dec = c > d ? ',' : '.';
      final th = dec == ',' ? '.' : ',';
      s = s.replaceAll(th, '').replaceAll(dec, '.');
    } else if (c >= 0) {
      final parts = s.split(',');
      s = (parts.length == 2 && parts[1].length != 3) ? '${parts[0]}.${parts[1]}' : parts.join();
    } else if (d >= 0) {
      final parts = s.split('.');
      if (parts.length > 2) s = parts.join();
    }
    final v = num.tryParse(s);
    return (v == null || v <= 0) ? null : v;
  }

  static int _first(String f, List<String> words) {
    var best = -1;
    for (final w in words) {
      var from = 0;
      while (true) {
        final i = f.indexOf(w, from);
        if (i < 0) break;
        if (best < 0 || i < best) best = i;
        break;
      }
    }
    return best;
  }

  static String? _after(String s, String f, RegExp trig) {
    final m = trig.firstMatch(f);
    if (m == null) return null;
    final toks = s.substring(m.end).trim().split(' ');
    final out = <String>[];
    for (final raw in toks) {
      if (raw.isEmpty) continue;
      final end = RegExp(r'[.,;:]$').hasMatch(raw);
      final w = raw.replaceAll(RegExp(r'[.,;:]+$'), '');
      if (w.isEmpty) break;
      if (_stop.contains(SmsRoute.fold(w)) || RegExp(r'^[0-9]').hasMatch(w)) break;
      out.add(w);
      if (end || out.length >= 4) break;
    }
    return out.isEmpty ? null : out.join(' ');
  }

  static SmsParsed parse(String text, String key, String? type,
      {DateTime? now, String? dir, bool strict = false}) {
    final s0 = text;
    var f = SmsRoute.fold(s0);
    final s = f.length == s0.length ? s0 : f;
    if (f.length != s.length) f = SmsRoute.fold(s);
    SmsParsed fail(String why) => SmsParsed(key: key, type: type, why: why);

    // مش حركة فلوس: كود تحقق بدون مبلغ بعملة
    final isOtp = _otp.any(f.contains);

    // الرصيد الأول عشان ما نقراش رقمه كمبلغ
    final bm = _bal.firstMatch(f);
    final balSpan = bm == null ? null : (bm.start, bm.end);
    bool inBal(int i) => balSpan != null && i >= balSpan.$1 && i < balSpan.$2;
    final balance = _num(bm?.group(1));

    num? amount;
    String? cur;
    for (final m in _amtKw.allMatches(f)) {
      if (inBal(m.start)) continue;
      amount = _num(m.group(2));
      if (amount != null) {
        cur = m.group(1);
        if (cur == null) {
          final after = RegExp('^\\s*($_curSrc)').firstMatch(f.substring(m.end));
          cur = after?.group(1);
        }
        break;
      }
    }
    if (amount == null) {
      for (final m in _amtAfter.allMatches(f)) {
        if (inBal(m.start)) continue;
        amount = _num(m.group(1));
        if (amount != null) {
          cur = m.group(2);
          break;
        }
      }
    }
    if (amount == null) {
      for (final m in _amtBefore.allMatches(f)) {
        if (inBal(m.start)) continue;
        amount = _num(m.group(2));
        if (amount != null) {
          cur = m.group(1);
          break;
        }
      }
    }
    if (amount == null) return fail(isOtp ? 'notmoney' : 'amount');

    // العملة: كود معروف، أو الكلمة نفسها لو مش بتحدد عملة (ريال، دينار، جنيه).
    String? curOut;
    if (cur != null) {
      curOut = _curMap[cur] ?? cur;
    }

    // الاتجاه: الاسترداد أولاً، وبعدها السحب من ماكينة، وبعدها أول كلمة بتظهر.
    var scan = f
        .replaceAll('CREDIT CARD', '')
        .replaceAll('DEBIT CARD', '')
        .replaceAll('بطاقه ائتمان', '')
        .replaceAll(RegExp(r'خصم\s*[0-9.,]+\s*%'), '');
    String? kind = dir;
    if (kind == null) {
      if (_refund.any(scan.contains)) {
        kind = 'refund';
      } else if ((scan.contains('ATM') || scan.contains('ماكينه')) &&
          (scan.contains('سحب') || scan.contains('WITHDRAW'))) {
        kind = 'atm';
      } else {
        final i = _first(scan, _in);
        final o = _first(scan, _out);
        if (i >= 0 && (o < 0 || i < o)) {
          kind = 'in';
        } else if (o >= 0) {
          kind = 'out';
        }
      }
    }

    final idM = _id.firstMatch(f);
    final id = idM == null ? null : s.substring(idM.end - idM.group(1)!.length, idM.end);

    // التاريخ والوقت
    var when = now ?? DateTime.now();
    var foundDate = false;
    int? yy, mo, dd;
    final iso = RegExp(r'(?<![0-9])([0-9]{4})[-/.]([0-9]{1,2})[-/.]([0-9]{1,2})(?![0-9])').firstMatch(f);
    final dmy = RegExp(r'(?<![0-9])([0-9]{1,2})[-/.]([0-9]{1,2})[-/.]([0-9]{2,4})(?![0-9])').firstMatch(f);
    if (iso != null) {
      yy = int.parse(iso.group(1)!);
      mo = int.parse(iso.group(2)!);
      dd = int.parse(iso.group(3)!);
    } else if (dmy != null) {
      final a = int.parse(dmy.group(1)!);
      final b = int.parse(dmy.group(2)!);
      var y = int.parse(dmy.group(3)!);
      if (y < 100) y += 2000;
      yy = y;
      // لو رقم واحد أكبر من 12 الترتيب واضح، وغير كده يوم ثم شهر.
      if (a > 12) {
        dd = a;
        mo = b;
      } else if (b > 12) {
        mo = a;
        dd = b;
      } else {
        dd = a;
        mo = b;
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final names = '${_en[i]}[A-Z]*|${SmsRoute.fold(_ar[i])}';
        final m = RegExp('(?<![0-9])([0-9]{1,2})\\s*(?:$names)\\.?\\s*,?\\s*([0-9]{2,4})?').firstMatch(f);
        if (m != null) {
          dd = int.parse(m.group(1)!);
          mo = i + 1;
          var y = int.tryParse(m.group(2) ?? '') ?? when.year;
          if (y < 100) y += 2000;
          yy = y;
          break;
        }
      }
    }
    var hh = 0, mm = 0;
    final tm = RegExp(r'(?<![0-9])([0-9]{1,2}):([0-9]{2})(?::[0-9]{2})?\s*(AM|PM|ص|م)?').firstMatch(f);
    if (tm != null) {
      hh = int.parse(tm.group(1)!);
      mm = int.parse(tm.group(2)!);
      final ap = tm.group(3);
      if (ap == 'PM' || ap == 'م') {
        if (hh < 12) hh += 12;
      } else if ((ap == 'AM' || ap == 'ص') && hh == 12) {
        hh = 0;
      }
    }
    if (yy != null && mo != null && dd != null && mo >= 1 && mo <= 12 && dd >= 1 && dd <= 31 && hh <= 23 && mm <= 59) {
      when = DateTime(yy, mo, dd, hh, mm);
      foundDate = true;
    }

    // لا اتجاه: لسه مش عارفين هل دي حركة. مرجع أو رصيد بيأكد إنها حركة، لكن الاتجاه
    // لازم يتسأل عنه (إلا في الوضع الصارم: بنتجاهلها).
    if (kind == null) return fail(isOtp ? 'notmoney' : 'direction');
    if (strict && id == null && balance == null && !foundDate) return fail('notmoney');
    if (isOtp && id == null && balance == null) return fail('notmoney');

    // الطرف التاني
    String? party;
    if (kind == 'in' || kind == 'refund') {
      party = _after(s, f, _inTrig);
    } else {
      party = _after(s, f, _outTrig);
      if (party == null) {
        // «ل7assal» ملزوقة: حرف ل وبعده حرف لاتيني أو رقم
        final lm = RegExp(r'(?<![^\s])ل([A-Z0-9][^\s.,;:]*)').firstMatch(f);
        if (lm != null) party = s.substring(lm.end - lm.group(1)!.length, lm.end);
      }
    }
    final feeV = _num(_fee.firstMatch(f)?.group(1));

    String stamp = '${when.year}-${when.month}-${when.day}_${when.hour}:${when.minute.toString().padLeft(2, '0')}';
    return SmsParsed(
      key: key,
      type: type,
      tx: BankSms(
        id: id ?? 'g_${key}_${stamp}_${amount.toStringAsFixed(2)}',
        kind: kind,
        amount: amount,
        when: when,
        party: party,
        balance: balance,
        fee: feeV,
        source: key,
        currency: curOut,
        guess: true,
      ),
    );
  }
}
