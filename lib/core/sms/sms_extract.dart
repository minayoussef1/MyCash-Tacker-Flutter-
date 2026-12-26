/// (567) قلب استخراج الرسائل: نسخة واحدة من قواعد الأرقام والعملات والمبلغ
/// والرصيد والمصاريف والاتجاه والتاريخ وأسماء المرسلين.
///
/// قبل كده كان في قاعدتين: `BankSmsParser` في bank_sms.dart بقوالبه وأرقامه
/// وتواريخه العربية، و`GenericSmsParser` في sms_detect.dart بقارئ أرقام تاني
/// ومفردات عربي+إنجليزي. نفس الرسالة كانت بتتقرا بقواعدين مختلفتين حسب إذا كان
/// البنك معروف أو لأ — وده كان مصدر الأخطاء. الملف ده هو المكان الوحيد.
///
/// مفيش شبكة ومفيش حالة هنا: دوال خالصة على نص.
library;

/// توحيد الحروف المتشابهة والحروف الكبيرة. الطول ما بيتغيّرش (استبدال حرف
/// بحرف) فمواضع التطابق في النص الموحّد بتنطبق على النص الأصلي.
abstract final class SmsFold {
  static String of(String s) {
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
}

/// مصدر معروف بالاسم (192). الأسماء القوية بتحدد المصدر من النص أو من اسم المرسل،
/// والعبارات الأضعف بتزوّد النقاط بس.
class SmsKnown {
  final String key, name, type;
  final List<String> names;
  final List<String> phrases;
  const SmsKnown(this.key, this.name, this.type, this.names,
      [this.phrases = const []]);
}

/// قايمة المرسلين المعروفين — المصدر الوحيد. `SmsRoute.known` و
/// `SmsSenders.isBank` بيقروا منها الاتنين.
abstract final class SmsSenders {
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
    SmsKnown('attijari', 'Attijariwafa', 'bank',
        ['ATTIJARIWAFA', 'التجاري وفا'], []),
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

  static final RegExp _latinOnly = RegExp(r'^[A-Z0-9 &\-]+$');

  /// اسم قصير لاتيني (NBE، CIB، HSBC) بيتطابق ككلمة كاملة بس — عشان «NBE»
  /// ما تتطابقش جوّه اسم تاني.
  static bool _hit(String folded, String alias) {
    final a = SmsFold.of(alias);
    if (a.isEmpty) return false;
    if (_latinOnly.hasMatch(a) && a.length <= 4) {
      return RegExp('(?<![A-Z0-9])${RegExp.escape(a)}(?![A-Z0-9])')
          .hasMatch(folded);
    }
    return folded.contains(a);
  }

  /// المرسل ده بنك/محفظة معروفة؟ (كانت قايمة ٥ أسماء في bank_sms، ودلوقتي
  /// بتقرا من نفس القايمة اللي التوجيه بيقرا منها — قايمتين لنفس المعنى
  /// كانوا بيتفرّقوا مع الوقت).
  static bool isBank(String sender) {
    final s = SmsFold.of(sender).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return false;
    for (final k in known) {
      for (final n in k.names) {
        if (_hit(s, n)) return true;
      }
    }
    return false;
  }
}

/// توحيد النص: شيل علامات الاتجاه، حوّل الأرقام العربية، وحّد المسافات،
/// واقطع إعلانات فودافون الملزوقة في الآخر.
abstract final class SmsText {
  static const List<String> marks = [
    '\u200e', '\u200f', '\u061c', '\u202a', '\u202b', '\u202c',
    '\u202d', '\u202e', '\u2066', '\u2067', '\u2068', '\u2069',
  ];

  /// إعلانات بتيجي ملزوقة في آخر الرسالة. بنقطعها قبل أي تفكيك عشان أرقام
  /// العروض ما تتقراش غلط.
  static const List<String> tail = [
    'ادفع كل حاجة', 'حول فلوس', 'اعرف اكتر', 'العرض من تطبيق',
    'فرصك تكسب', 'http',
  ];

  static String normalize(String raw) {
    var s = raw;
    for (final m in marks) {
      s = s.replaceAll(m, '');
    }
    // (567) الفواصل العربية: ، (U+060C) فاصلة آلاف، ٫ (U+066B) عشري،
    // و٬ (U+066C) فاصل آلاف — التالت كان بيعدّي فبيخلّي «١٬٢٠٠٫٥٠» رقم مش
    // مفهوم (نص فيه حرف عربي في نص الرقم).
    s = s.replaceAll('،', ',').replaceAll('٫', '.').replaceAll('٬', ',');
    const ar = '٠١٢٣٤٥٦٧٨٩';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    final b = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      var i = ar.indexOf(ch);
      if (i < 0) i = fa.indexOf(ch);
      b.write(i >= 0 ? '$i' : ch);
    }
    return b
        .toString()
        .replaceAll('\n', ' ')
        .replaceAll('\r', ' ')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .trim();
  }

  static String trimTail(String s) {
    var cut = s.length;
    for (final k in tail) {
      final i = s.indexOf(k);
      if (i >= 0 && i < cut) cut = i;
    }
    return s.substring(0, cut).trim();
  }

  /// اللي كل المستخرجات بتشتغل عليه: توحيد + قطع الإعلانات.
  static String prepare(String raw) => trimTail(normalize(raw));
}

/// قارئ رقم واحد لكل التطبيق.
abstract final class SmsNum {
  /// "1,500.00" · "1.500,00" · "30,5" · "12.500": آخر فاصل هو العشري لو
  /// الاتنين موجودين، وفاصلة واحدة وبعدها ٣ أرقام = آلاف، ونقطة واحدة = عشري.
  static num? parse(String? raw) {
    if (raw == null) return null;
    // بنقبل الرقم خام (أرقام عربية/فارسية وفواصل عربية) أو بعد التوحيد.
    var s = SmsText.normalize(raw);
    final c = s.lastIndexOf(',');
    final d = s.lastIndexOf('.');
    if (c >= 0 && d >= 0) {
      final dec = c > d ? ',' : '.';
      final th = dec == ',' ? '.' : ',';
      s = s.replaceAll(th, '').replaceAll(dec, '.');
    } else if (c >= 0) {
      final parts = s.split(',');
      s = (parts.length == 2 && parts[1].length != 3)
          ? '${parts[0]}.${parts[1]}'
          : parts.join();
    } else if (d >= 0) {
      final parts = s.split('.');
      if (parts.length > 2) s = parts.join();
    }
    final v = num.tryParse(s);
    return (v == null || v <= 0) ? null : v;
  }
}

/// العملات: الرمز زي ما هو، والكود اللي بيتخزن في الحركة.
abstract final class SmsCur {
  static const List<(String, String?)> tokens = [
    ('EGP', 'EGP'), ('L.E', 'EGP'), ('LE', 'EGP'), ('جنيه مصري', 'EGP'),
    ('جنيها', null), ('جنيه', null), ('ج.م', 'EGP'), ('جم', 'EGP'),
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

  static final Map<String, String?> map = {
    for (final e in tokens) SmsFold.of(e.$1): e.$2,
  };

  static final String src = _build();

  static String _build() {
    final toks = [for (final e in tokens) SmsFold.of(e.$1)]
      ..sort((a, b) => b.length.compareTo(a.length));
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

  /// رمز العملة → الكود، أو الكلمة نفسها لو مش بتحدد عملة بعينها (ريال، جنيه).
  static String? of(String? token) => token == null ? null : (map[token] ?? token);
}

/// نطاق نص (لموضع الرصيد جوه الرسالة).
class SmsSpan {
  final int start, end;
  const SmsSpan(this.start, this.end);
  bool has(int i) => i >= start && i < end;
}

/// مبلغ + العملة اللي جنبه.
class SmsMoney {
  final num amount;
  final String? cur;
  const SmsMoney(this.amount, this.cur);
}

abstract final class SmsPatterns {
  static const String numSrc = r'([0-9]+(?:[.,][0-9]+)*)';

  static final RegExp amtKw = RegExp(
      r'(?:بمبلغ|مبلغ|قيمه|وقدره|AMOUNT|AMT|VALUE)\s*:?\s*(' +
          SmsCur.src +
          r')?\s*' +
          numSrc);
  static final RegExp amtAfter = RegExp(numSrc + r'\s*(' + SmsCur.src + r')');
  static final RegExp amtBefore = RegExp(r'(' + SmsCur.src + r')\s*' + numSrc);
  static final RegExp bal = RegExp(
      r'(?:الرصيد|رصيد|AVAILABLE BALANCE|AVAIL\.? BAL(?:ANCE)?|BALANCE|BAL)[^0-9]{0,40}?' +
          numSrc);
  static final RegExp fee = RegExp(
      r'(?:مصاريف الخدمه|مصاريف|رسوم|عموله|FEES?|CHARGES?|COMMISSION)[^0-9]{0,20}?' +
          numSrc);
  static final RegExp id = RegExp(
      r'(?:رقم\s*(?:العمليه|المعامله|المرجع|المرجعي|الايصال)|العمليه\s*رقم|المعامله\s*رقم|REF(?:ERENCE)?(?:\s*(?:NO|NUMBER|ID|#))?|TXN(?:\s*ID)?|TRANSACTION\s*(?:ID|NO|NUMBER)|AUTH(?:\s*CODE)?)\s*[:#]?\s*([0-9A-Z]{6,})');
}

abstract final class SmsOtp {
  static const List<String> words = [
    'OTP', 'رمز التحقق', 'كود التحقق', 'VERIFICATION CODE', 'ONE TIME',
    'ONE-TIME', 'PASSCODE', 'كلمه السر', 'كلمه المرور', 'DO NOT SHARE',
  ];

  static bool of(String folded) => words.any(folded.contains);
}

abstract final class SmsDirection {
  static const List<String> inWords = [
    'استقبلت', 'استلمت', 'تم استلام', 'تم استقبال', 'استلام', 'ايداع', 'اضافه',
    'وارد', 'وارده', 'راتب', 'CREDITED', 'CREDIT', 'RECEIVED',
    'DEPOSITED', 'DEPOSIT', 'INCOMING', 'SALARY',
  ];
  static const List<String> outWords = [
    'تم دفع', 'دفع', 'قمت بتحويل', 'تم تحويل', 'تحويل صادر', 'تم سحب', 'سحب',
    'تم خصم', 'خصم مبلغ', 'شراء', 'سداد', 'مدين', 'صادر', 'ارسلت', 'تم ارسال',
    'DEBITED', 'DEBIT', 'PURCHASED', 'PURCHASE', 'PAID', 'PAYMENT',
    'WITHDRAWN', 'WITHDRAWAL', 'SPENT', 'SENT', 'TRANSFERRED', 'TRANSFER TO',
    'OUTGOING', 'POS', 'CASH WITHDRAWAL',
  ];
  static const List<String> refundWords = [
    'استرداد', 'استرجاع', 'مرتجع', 'ارجاع', 'REFUND', 'REVERSAL', 'REVERSED',
  ];

  static final RegExp _cr = RegExp(r'(?<![A-Z])CR(?![A-Z])');
  static final RegExp _dr = RegExp(r'(?<![A-Z])DR(?![A-Z])');

  /// أول موضع لكلمة من القايمة في النص الموحّد، أو -1.
  static int first(String f, List<String> words) {
    var best = -1;
    for (final w in words) {
      final i = f.indexOf(w);
      if (i >= 0 && (best < 0 || i < best)) best = i;
    }
    return best;
  }

  /// الاتجاه: الاسترداد أولًا، وبعده السحب من ماكينة، وبعده أول كلمة اتجاه
  /// بتظهر في النص — مش أي كلمة في أي مكان، عشان «تحويل وارد» ما يتقريش صادر
  /// لأن فيه «تحويل».
  static String? find(String f, {String? hint}) {
    if (hint != null && hint.isNotEmpty) return hint;
    final scan = f
        .replaceAll('CREDIT CARD', '')
        .replaceAll('DEBIT CARD', '')
        .replaceAll('بطاقه ائتمان', '')
        .replaceAll(RegExp(r'خصم\s*[0-9.,]+\s*%'), '');
    if (refundWords.any(scan.contains)) return 'refund';
    if ((scan.contains('ATM') || scan.contains('ماكينه')) &&
        (scan.contains('سحب') || scan.contains('WITHDRAW'))) {
      return 'atm';
    }
    var i = first(scan, inWords);
    var o = first(scan, outWords);
    // DR و CR اختصارات شائعة، وبتتطابق ككلمة لوحدها بس — «ADDRESS» فيها DR
    // و«MICRO» فيها CR، ومش عايزين نقراهم اتجاه حركة.
    final crM = _cr.firstMatch(scan);
    final drM = _dr.firstMatch(scan);
    if (crM != null && (i < 0 || crM.start < i)) i = crM.start;
    if (drM != null && (o < 0 || drM.start < o)) o = drM.start;
    if (i >= 0 && (o < 0 || i < o)) return 'in';
    if (o >= 0) return 'out';
    return null;
  }
}

/// نتيجة قراءة التاريخ: الوقت، وهل هو معروف فعلًا، وهل النص فيه تاريخ مستحيل.
class SmsDate {
  final DateTime when;
  final bool known;

  /// فيه تاريخ في النص لكن أرقامه مستحيلة (32/13/26). القاعدة (567): النص مش
  /// موثوق فيه، ووقت الوصول هو الحقيقة، والرسالة بتظهر في «مقدرناش نقراها»
  /// بسبب «التاريخ غلط» بدل ما تتسجل من غير ما حد يعرف.
  final bool bad;
  const SmsDate(this.when, {required this.known, this.bad = false});
}

abstract final class SmsWhen {
  static const List<String> enMonths = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT',
    'NOV', 'DEC',
  ];
  static const List<String> arMonths = [
    'يناير', 'فبراير', 'مارس', 'ابريل', 'مايو', 'يونيو', 'يوليو', 'اغسطس',
    'سبتمبر', 'اكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  /// وقت وصول الرسالة هو الحقيقة الأولى (قاعدة 559). تاريخ النص بيتقرا بس لو
  /// مفيش وقت وصول.
  /// [ambiguousDayFirst]: لما اليوم والشهر الاتنين ≤١٢ (05/06/26) مين فيهم اليوم.
  /// الافتراضي يوم-شهر (زي ما كل البنوك المصرية بتكتب)، وقوالب البنوك بتحددها.
  static SmsDate find(String f, DateTime? arrivedAt,
      {bool ambiguousDayFirst = true}) {
    if (arrivedAt != null) {
      return SmsDate(arrivedAt, known: true);
    }
    final now = DateTime.now();
    var hh = 0, mm = 0;
    final tm = RegExp(r'(?<![0-9])([0-9]{1,2}):([0-9]{2})(?::[0-9]{2})?\s*(AM|PM|ص|م)?')
        .firstMatch(f);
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

    int? yy, mo, dd;
    final iso = RegExp(r'(?<![0-9])([0-9]{4})[-/.]([0-9]{1,2})[-/.]([0-9]{1,2})(?![0-9])')
        .firstMatch(f);
    final dmy = RegExp(r'(?<![0-9])([0-9]{1,2})[-/.]([0-9]{1,2})[-/.]([0-9]{2,4})(?![0-9])')
        .firstMatch(f);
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
      // لو رقم واحد أكبر من ١٢ الترتيب واضح، وغير كده يوم ثم شهر.
      if (a > 12) {
        dd = a;
        mo = b;
      } else if (b > 12) {
        mo = a;
        dd = b;
      } else if (ambiguousDayFirst) {
        dd = a;
        mo = b;
      } else {
        dd = b;
        mo = a;
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final names = '${enMonths[i]}[A-Z]*|${SmsFold.of(arMonths[i])}';
        final m = RegExp('(?<![0-9])([0-9]{1,2})\\s*(?:$names)\\.?\\s*,?\\s*([0-9]{2,4})?')
            .firstMatch(f);
        if (m != null) {
          dd = int.parse(m.group(1)!);
          mo = i + 1;
          var y = int.tryParse(m.group(2) ?? '') ?? now.year;
          if (y < 100) y += 2000;
          yy = y;
          break;
        }
      }
    }
    if (yy == null || mo == null || dd == null) {
      return SmsDate(now, known: false);
    }
    final ok = mo >= 1 && mo <= 12 && dd >= 1 && dd <= 31 && hh <= 23 && mm <= 59;
    if (!ok) {
      // تاريخ موجود ومستحيل: بنرجّعه مع الوقت الحقيقي (الوصول أو دلوقتي)
      // وبعلامة bad، واللي بيقرر مصيره هو المستدعي.
      return SmsDate(arrivedAt ?? now, known: false, bad: true);
    }
    return SmsDate(DateTime(yy, mo, dd, hh, mm), known: true);
  }
}

abstract final class SmsBalance {
  /// الرصيد ونطاقه في النص (عشان المبلغ ما يتقراش من جوّه الرصيد).
  static (num?, SmsSpan?) find(String f) {
    final m = SmsPatterns.bal.firstMatch(f);
    if (m == null) return (null, null);
    return (SmsNum.parse(m.group(1)), SmsSpan(m.start, m.end));
  }
}

abstract final class SmsAmount {
  /// المبلغ + العملة. بيدوّر بترتيب: كلمة مبلغ ← رقم بعده عملة ← عملة بعدها
  /// رقم. وبيتجاهل أي تطابق جوّه نطاق الرصيد.
  static SmsMoney? find(String f, SmsSpan? balSpan) {
    bool inBal(int i) => balSpan != null && balSpan.has(i);
    for (final m in SmsPatterns.amtKw.allMatches(f)) {
      if (inBal(m.start)) continue;
      final v = SmsNum.parse(m.group(2));
      if (v == null) continue;
      var cur = m.group(1);
      if (cur == null) {
        final after = RegExp('^\\s*(${SmsCur.src})').firstMatch(f.substring(m.end));
        cur = after?.group(1);
      }
      return SmsMoney(v, cur);
    }
    for (final m in SmsPatterns.amtAfter.allMatches(f)) {
      if (inBal(m.start)) continue;
      final v = SmsNum.parse(m.group(1));
      if (v != null) return SmsMoney(v, m.group(2));
    }
    for (final m in SmsPatterns.amtBefore.allMatches(f)) {
      if (inBal(m.start)) continue;
      final v = SmsNum.parse(m.group(2));
      if (v != null) return SmsMoney(v, m.group(1));
    }
    return null;
  }
}

abstract final class SmsFee {
  static num? find(String f) => SmsNum.parse(SmsPatterns.fee.firstMatch(f)?.group(1));
}

abstract final class SmsId {
  /// رقم العملية من النص الأصلي [s] (بنستخدم مواضع التطابق في [f]).
  static String? find(String s, String f) {
    final m = SmsPatterns.id.firstMatch(f);
    if (m == null) return null;
    return s.substring(m.end - m.group(1)!.length, m.end);
  }
}

abstract final class SmsParty {
  static const List<String> stop = [
    'ON', 'IN', 'AT', 'USING', 'WITH', 'REF', 'BAL', 'AVAILABLE', 'BALANCE',
    'DATE', 'VIA', 'يوم', 'بتاريخ', 'رصيد', 'الرصيد', 'رقم', 'في', 'علي', 'على',
    'بمبلغ', 'عبر', 'بواسطه',
  ];

  static final RegExp outTrig = RegExp(
      r'(?<![A-Z])(?:TO|AT|MERCHANT)(?![A-Z])|(?<![\u0621-\u064A])(?:الي|الى|لدى|عند)(?![\u0621-\u064A])');
  static final RegExp inTrig = RegExp(
      r'(?<![A-Z])FROM(?![A-Z])|(?<![\u0621-\u064A])(?:من|بواسطه)(?![\u0621-\u064A])');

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
      if (stop.contains(SmsFold.of(w)) || RegExp(r'^[0-9]').hasMatch(w)) break;
      out.add(w);
      if (end || out.length >= 4) break;
    }
    return out.isEmpty ? null : out.join(' ');
  }

  static String? find(String s, String f, String kind) {
    if (kind == 'in' || kind == 'refund') return _after(s, f, inTrig);
    final p = _after(s, f, outTrig);
    if (p != null) return p;
    // «ل7assal» ملزوقة: حرف ل وبعده حرف لاتيني أو رقم
    final lm = RegExp(r'(?<![^\s])ل([A-Z0-9][^\s.,;:]*)').firstMatch(f);
    if (lm == null) return null;
    return s.substring(lm.end - lm.group(1)!.length, lm.end);
  }
}
