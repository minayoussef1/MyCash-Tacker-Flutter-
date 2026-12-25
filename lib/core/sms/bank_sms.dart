import 'sms_fail.dart';

/// قراءة رسائل البنك والمحفظة على الجهاز نفسه.
///
/// مفيش أي شبكة هنا: الرسالة بتتفك محلياً وبيتخزن منها المبلغ والاتجاه
/// والتاريخ ورقم العملية وبس. نص الرسالة نفسه مش بيتحفظ ولا بيطلع من الجهاز.
class BankSms {
  /// رقم المعاملة زي ما البنك كتبه، أو مفتاح مركّب للرسائل اللي مفيهاش رقم.
  final String id;

  /// 'in' وارد · 'out' صادر · 'atm' سحب من ماكينة · 'refund' استرداد
  final String kind;
  final num amount;
  final DateTime when;

  /// (559) هل [when] وقت وصول حقيقي؟ البريدج بيبعت وقت وصول الرسالة في `ts`،
  /// والرسالة نفسها ممكن يكون فيها تاريخ غلط أو مش فيه تاريخ خالص. لو الاتنين
  /// مش موجودين، [when] بيبقى تخمين (وقت القراءة) وده بيعلّم false عشان
  /// الشيت يقول «الوقت مش معروف» بدل تاريخ شكله صح وهو غلط.
  final bool whenKnown;

  /// اسم الطرف التاني في التحويل الوارد أو الاسترداد.
  final String? party;

  /// أرقام الحساب في التحويل الصادر.
  final String? account;

  /// اسم/رقم الماكينة في رسالة السحب.
  final String? terminal;

  /// الرصيد اللي في الرسالة، لو موجود.
  final num? balance;

  /// مصاريف الخدمة لو الرسالة ذكرتها (فودافون كاش).
  final num? fee;

  /// مصدر الرسالة: 'alexbank' أو 'vfcash'.
  final String source;

  /// عملة المبلغ زي ما اتقرت من الرسالة (EGP، SAR...). null = عملة التطبيق.
  /// مفيش تحويل: لو مختلفة بنعرضها بس.
  final String? currency;

  /// true = اتقرت بالمفكّك العام (مش قالب معروف) ومحتاجة مراجعة.
  final bool guess;

  const BankSms({
    required this.id,
    required this.kind,
    required this.amount,
    required this.when,
    this.party,
    this.account,
    this.terminal,
    this.balance,
    this.fee,
    this.source = 'alexbank',
    this.currency,
    this.guess = false,
    this.whenKnown = true,
  });

  bool get isIn => kind == 'in' || kind == 'refund';

  /// إجمالي اللي بيتخصم أو بيتضاف: المبلغ + مصاريف الخدمة.
  num get total => amount + (fee ?? 0);

  /// نوع المعاملة اللي هتتسجل في التطبيق.
  String get txType => isIn ? 'income' : 'expense';

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'amt': amount,
        'ts': when.millisecondsSinceEpoch,
        if (!whenKnown) 'wk': false,
        'src': source,
        if (party != null && party!.isNotEmpty) 'party': party,
        if (account != null && account!.isNotEmpty) 'acct': account,
        if (terminal != null && terminal!.isNotEmpty) 'term': terminal,
        if (balance != null) 'bal': balance,
        if (fee != null) 'fee': fee,
        if (currency != null && currency!.isNotEmpty) 'cur': currency,
        if (guess) 'guess': true,
      };

  static BankSms? fromJson(Map<String, dynamic> j) {
    final id = '${j['id'] ?? ''}';
    if (id.isEmpty) return null;
    final raw = j['amt'];
    final amt = raw is num ? raw : (num.tryParse('$raw') ?? 0);
    final ts = j['ts'];
    final bal = j['bal'];
    final fee = j['fee'];
    return BankSms(
      id: id,
      kind: '${j['kind'] ?? 'out'}',
      amount: amt,
      when: DateTime.fromMillisecondsSinceEpoch(ts is num ? ts.toInt() : 0),
      // (559) الرسائل القديمة اتخزنت وفيها تاريخ (حتى لو غلط) — بنقراها
      // معروفة، والجديد بس هو اللي بيتعلّم.
      whenKnown: j['wk'] != false,
      party: j['party'] == null ? null : '${j['party']}',
      account: j['acct'] == null ? null : '${j['acct']}',
      terminal: j['term'] == null ? null : '${j['term']}',
      balance: bal is num ? bal : num.tryParse('$bal'),
      fee: fee is num ? fee : num.tryParse('$fee'),
      source: '${j['src'] ?? 'alexbank'}',
      currency: j['cur'] == null ? null : '${j['cur']}',
      guess: j['guess'] == true,
    );
  }
}

/// مفكّك رسائل البنك والمحفظة. الأنواع المعروفة لحد دلوقتي:
///
/// ALEXBANK
/// 1) تحويل وارد: «لقد استقبلت تحويل لحظي بمبلغ 1,500.00 جم من <اسم> يوم 11/27/26 في 17:12 رقم المعاملة 8f7007ac»
/// 2) تحويل صادر: «قمت بتحويل لحظي بمبلغ 200.00 جم من حسابك 2001 يوم 11/26/26 في 11:00 رقم المعاملة 246b7f6c»
/// 3) سحب من ماكينة: «تم خصم مبلغ EGP 505.00 من حسابك من ماكينة السحب HDB-ATM4 يوم 25/11/26 الساعة 17:38. الرصيد الحالي هو EGP 561.89»
///
/// VF-Cash
/// 4) استرداد: «تم استرجاع العملية رقم 026266718257 واسترداد مبلغ 30.34 جنيه من 7assal رصيد محفظتك الحالي: 99.97 تاريخ العملية 13:30 28-11-26»
/// 5) تحويل صادر: «تم تحويل 31 جنيه لرقم 01038713459 مصاريف الخدمة 1 جنيه رصيد حسابك في فودافون كاش الحالي 67.97. تاريخ العملية 13:35 28-11-26 : رقم العملية 026266890607»
///
/// أي رسالة تانية (OTP، إعلان، استعلام رصيد) بترجع null وبتتجاهل.
class BankSmsParser {
  /// المصدرين اللي بنقرا منهم بس.
  static const Set<String> senders = {
    'ALEXBANK', 'ALEX BANK', 'BANK OF ALEXANDRIA', 'VF-CASH', 'VFCASH',
  };

  static bool isBank(String sender) {
    final s = sender.toUpperCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return false;
    for (final k in senders) {
      if (s.contains(k)) return true;
    }
    return false;
  }

  static const List<String> _marks = [
    '\u200e', '\u200f', '\u061c', '\u202a', '\u202b', '\u202c',
    '\u202d', '\u202e', '\u2066', '\u2067', '\u2068', '\u2069',
  ];

  /// توحيد النص: شيل علامات الاتجاه، حوّل الأرقام العربية، وحّد المسافات.
  static String normalize(String raw) {
    var s = raw;
    for (final m in _marks) {
      s = s.replaceAll(m, '');
    }
    s = s.replaceAll('،', ',').replaceAll('٫', '.');
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      final i = ar.indexOf(ch);
      b.write(i >= 0 ? '$i' : ch);
    }
    return b
        .toString()
        .replaceAll('\n', ' ')
        .replaceAll('\r', ' ')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .trim();
  }

  /// إعلانات فودافون بتيجي ملزوقة في آخر الرسالة. بنقطعها قبل أي تفكيك
  /// عشان أرقام العروض ما تتقراش غلط.
  static const List<String> _tail = [
    'ادفع كل حاجة', 'حول فلوس', 'اعرف اكتر', 'العرض من تطبيق',
    'فرصك تكسب', 'http',
  ];

  static String trimTail(String s) {
    var cut = s.length;
    for (final k in _tail) {
      final i = s.indexOf(k);
      if (i >= 0 && i < cut) cut = i;
    }
    return s.substring(0, cut).trim();
  }

  static final RegExp _amount = RegExp(
      r'(?:بمبلغ|مبلغ)\s*(?:EGP|جم|ج\.م)?\s*([0-9][0-9,]*(?:\.[0-9]+)?)');
  static final RegExp _balAlex = RegExp(
      r'الرصيد(?:\s+الحالي)?\s+هو\s*(?:EGP|جم)?\s*([0-9][0-9,]*(?:\.[0-9]+)?)');
  static final RegExp _balVf = RegExp(
      r'رصيد\s*(?:محفظتك|حسابك)[^0-9]{0,40}?([0-9][0-9,]*(?:\.[0-9]+)?)');
  /// (559) «يوم 2026/12/25» أو «يوم 2026-12-25»: سنة أولًا.
  static final RegExp _whenIso = RegExp(
      r'يوم\s*([0-9]{4})[/-]([0-9]{1,2})[/-]([0-9]{1,2})(?:\s*(?:في|الساعة)\s*([0-9]{1,2}):([0-9]{2}))?');
  static final RegExp _when = RegExp(
      r'يوم\s*([0-9]{1,2})/([0-9]{1,2})/([0-9]{2,4})(?:\s*(?:في|الساعة)\s*([0-9]{1,2}):([0-9]{2}))?');
  static final RegExp _tx = RegExp(r'رقم المعاملة\s*([0-9A-Za-z]+)');
  static final RegExp _party = RegExp(r'جم\s+من\s+(.+?)\s+يوم\s');
  static final RegExp _account = RegExp(r'من\s+حسابك\s+([0-9]{2,})');
  static final RegExp _terminal = RegExp(r'ماكينة\s+السحب\s+([A-Za-z0-9\-]{2,})');

  static num? _numOf(String? s) {
    if (s == null) return null;
    final v = num.tryParse(s.replaceAll(',', ''));
    return (v == null || v <= 0) ? null : v;
  }

  static String _stamp(DateTime d) =>
      '${d.year}-${d.month}-${d.day}_${d.hour}:${d.minute.toString().padLeft(2, '0')}';

  /// family: 'alexbank' | 'vfcash' بيفرض قوالب مصدر معيّن (192) من غير فحص المرسل،
  /// وبيستخدمه SmsRoute لما المصدر معروف من النص أو من اختيار المستخدم.
  static BankSms? parse(String raw,
      {String? sender,
      DateTime? now,
      String? family,
      // (559) وقت وصول الرسالة من البريدج (`ts`). ده الحقيقة: الرسالة نفسها
      // ممكن تكتب تاريخ غلط، ووقت الوصول هو اللي المستخدم شايفه على تليفونه.
      DateTime? arrivedAt,
      // (558) سبب الفشل بيتبعت هنا بدل ما الشاشة تخمّنه.
      void Function(String code)? fail}) {
    if (family == null && sender != null && sender.isNotEmpty && !isBank(sender)) {
      fail?.call(SmsFail.unknown);
      return null;
    }
    final s = trimTail(normalize(raw));
    if (s.length < 12) {
      fail?.call(SmsFail.short);
      return null;
    }
    final vf = family != null
        ? family == 'vfcash'
        : (s.contains('فودافون كاش') || s.contains('محفظتك') || s.contains('تاريخ العملية'));
    return vf
        ? _vf(s, now, fail, arrivedAt)
        : _alex(s, now, fail, arrivedAt);
  }

  // ---------- ALEXBANK ----------
  static BankSms? _alex(String s, DateTime? now,
      [void Function(String code)? fail, DateTime? arrivedAt]) {
    String kind;
    if (s.contains('ماكينة السحب')) {
      kind = 'atm';
    } else if (s.contains('استقبلت')) {
      kind = 'in';
    } else if (s.contains('قمت بتحويل') || s.contains('تم تحويل') || s.contains('تم خصم')) {
      kind = 'out';
    } else {
      fail?.call(SmsFail.direction);
      return null;
    }

    final amount = _numOf(_amount.firstMatch(s)?.group(1));
    if (amount == null) {
      fail?.call(SmsFail.amount);
      return null;
    }

    // (559) وقت الوصول أولًا. تاريخ النص بيتقرا بس لما مفيش وقت وصول،
    // وبيرجّع whenKnown=false لو مفيش ولا واحد فيهم.
    var when = arrivedAt ?? now ?? DateTime.now();
    var known = arrivedAt != null;
    // (559) «يوم 2026/12/25»: صيغة سنة أولًا. من غير الفحص ده الـregex
    // بيدخل جوّه السنة ويقرا «26/12/25» → يوم ٢٦ شهر ١٢ سنة ٢٠٢٥ (غلط في
    // السنة واليوم مع بعض).
    final iso = arrivedAt == null ? _whenIso.firstMatch(s) : null;
    final wm = (arrivedAt == null && iso == null) ? _when.firstMatch(s) : null;
    if (iso != null) {
      final y = int.parse(iso.group(1)!);
      final mo = int.parse(iso.group(2)!);
      final dd = int.parse(iso.group(3)!);
      final hh = int.tryParse(iso.group(4) ?? '') ?? 0;
      final mm = int.tryParse(iso.group(5) ?? '') ?? 0;
      if (mo < 1 || mo > 12 || dd < 1 || dd > 31 || hh > 23 || mm > 59) {
        fail?.call(SmsFail.date);
        return null;
      }
      when = DateTime(y, mo, dd, hh, mm);
      known = true;
    }
    if (wm != null) {
      final a = int.parse(wm.group(1)!);
      final b = int.parse(wm.group(2)!);
      var y = int.parse(wm.group(3)!);
      if (y < 100) y += 2000;
      // رسائل السحب بتكتب يوم/شهر، والتحويلات شهر/يوم.
      // لو واحد من الرقمين أكبر من 12 يبقى الترتيب واضح، غير كده بنمشي على عرف النوع.
      final dmy = a > 12 ? true : (b > 12 ? false : kind == 'atm');
      final day = dmy ? a : b;
      final month = dmy ? b : a;
      final hh = int.tryParse(wm.group(4) ?? '') ?? 0;
      final mm = int.tryParse(wm.group(5) ?? '') ?? 0;
      if (month < 1 || month > 12 || day < 1 || day > 31 || hh > 23 || mm > 59) {
        fail?.call(SmsFail.date);
        return null;
      }
      when = DateTime(y, month, day, hh, mm);
      known = true;
    }

    final tx = _tx.firstMatch(s)?.group(1) ?? '';
    final party = _party.firstMatch(s)?.group(1)?.trim();
    final acct = _account.firstMatch(s)?.group(1);
    final term = kind == 'atm' ? _terminal.firstMatch(s)?.group(1) : null;
    final bal = kind == 'atm' ? _numOf(_balAlex.firstMatch(s)?.group(1)) : null;

    return BankSms(
      id: tx.isNotEmpty ? tx : '${kind}_${_stamp(when)}_${amount.toStringAsFixed(2)}_${term ?? ''}',
      kind: kind,
      amount: amount,
      when: when,
      party: (party != null && party.isNotEmpty && party != 'حسابك') ? party : null,
      account: acct,
      terminal: term,
      balance: bal,
      source: 'alexbank',
      whenKnown: known,
    );
  }

  // ---------- VF-Cash ----------
  static BankSms? _vf(String s, DateTime? now,
      [void Function(String code)? fail, DateTime? arrivedAt]) {
    final refund = s.contains('استرداد') || s.contains('استرجاع');
    final out = s.contains('تم تحويل');
    final pay = s.contains('تم دفع');
    String kind;
    num? amount;
    num? fee;
    String? party;
    if (refund) {
      kind = 'refund';
      amount = _numOf(
          RegExp(r'استرداد\s*مبلغ\s*([0-9][0-9,]*(?:\.[0-9]+)?)').firstMatch(s)?.group(1));
      party = RegExp(r'من\s+([^\s]+)\s+رصيد').firstMatch(s)?.group(1);
    } else if (out) {
      kind = 'out';
      amount = _numOf(
          RegExp(r'تم\s*تحويل\s*([0-9][0-9,]*(?:\.[0-9]+)?)').firstMatch(s)?.group(1));
      fee = _numOf(
          RegExp(r'مصاريف\s*الخدمة\s*([0-9][0-9,]*(?:\.[0-9]+)?)').firstMatch(s)?.group(1));
    } else if (pay) {
      // دفع لتاجر (192): «تم دفع مبلغ 30.34جنية ل7assal. رصيد محفظتك الحالي 69.63 ...»
      kind = 'out';
      amount = _numOf(
          RegExp(r'تم\s*دفع\s*(?:مبلغ)?\s*([0-9][0-9,]*(?:\.[0-9]+)?)').firstMatch(s)?.group(1));
      party = RegExp(r'(?:جنيه|جنية|جم)\s*ل\s*([^\s.,:]+)').firstMatch(s)?.group(1);
    } else {
      fail?.call(SmsFail.direction);
      return null;
    }
    if (amount == null) {
      fail?.call(SmsFail.amount);
      return null;
    }

    final bal = _numOf(_balVf.firstMatch(s)?.group(1));

    var when = arrivedAt ?? now ?? DateTime.now();
    var known = arrivedAt != null;
    int? hh, mm, d1, d2, y;
    // الترتيب الأول (الاسترداد والتحويل): «تاريخ العملية 13:30 28-11-26»
    // (559) تاريخ النص بيتقرا بس لو مفيش وقت وصول.
    final dt = arrivedAt != null
        ? null
        : RegExp(
                r'تاريخ\s*العملية\s*([0-9]{1,2}):([0-9]{2})\s*([0-9]{1,2})-([0-9]{1,2})-([0-9]{2,4})')
            .firstMatch(s);
    if (dt != null) {
      hh = int.parse(dt.group(1)!);
      mm = int.parse(dt.group(2)!);
      d1 = int.parse(dt.group(3)!);
      d2 = int.parse(dt.group(4)!);
      y = int.parse(dt.group(5)!);
    } else {
      // الترتيب التاني (الدفع لتاجر): «تاريخ العملية 28-11-26 13:29»
      final dt2 = arrivedAt != null
          ? null
          : RegExp(
                  r'تاريخ\s*العملية\s*([0-9]{1,2})-([0-9]{1,2})-([0-9]{2,4})\s*([0-9]{1,2}):([0-9]{2})')
              .firstMatch(s);
      if (dt2 != null) {
        d1 = int.parse(dt2.group(1)!);
        d2 = int.parse(dt2.group(2)!);
        y = int.parse(dt2.group(3)!);
        hh = int.parse(dt2.group(4)!);
        mm = int.parse(dt2.group(5)!);
      }
    }
    if (hh != null && mm != null && d1 != null && d2 != null && y != null) {
      var yy = y;
      if (yy < 100) yy += 2000;
      // فودافون بتكتب يوم-شهر-سنة.
      if (d1 < 1 || d1 > 31 || d2 < 1 || d2 > 12 || hh > 23 || mm > 59) return null;
      when = DateTime(yy, d2, d1, hh, mm);
      known = true;
    }

    final id = RegExp(r'(?:رقم\s*العملية|العملية\s*رقم)\s*:?\s*([0-9]{6,})')
            .firstMatch(s)
            ?.group(1) ??
        '';

    return BankSms(
      id: id.isNotEmpty ? id : 'vf_${_stamp(when)}_${amount.toStringAsFixed(2)}',
      kind: kind,
      amount: amount,
      when: when,
      party: party,
      balance: bal,
      fee: fee,
      source: 'vfcash',
      whenKnown: known,
    );
  }
}
