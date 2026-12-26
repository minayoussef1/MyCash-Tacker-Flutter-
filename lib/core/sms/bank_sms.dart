import 'sms_extract.dart';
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
  /// (567) قايمة المرسلين بقت في `SmsSenders` في sms_extract — مكان واحد
  /// بيقرا منه التوجيه والتحليل، بدل قايمتين بيتفرّقوا مع الوقت.
  static bool isBank(String sender) => SmsSenders.isBank(sender);

  static String normalize(String raw) => SmsText.normalize(raw);

  static String trimTail(String s) => SmsText.trimTail(s);

  static String _stamp(DateTime d) =>
      '${d.year}-${d.month}-${d.day}_${d.hour}:${d.minute.toString().padLeft(2, '0')}';

  /// family: 'alexbank' | 'vfcash' بيفرض قوالب مصدر معيّن (192) من غير فحص المرسل،
  /// وبيستخدمه SmsRoute لما المصدر معروف من النص أو من اختيار المستخدم.
  ///
  /// (567) القوالب هنا بقت رقيقة: هي بس اللي تعرف صياغة كل بنك (إيه اللي بيقول
  /// النوع، وإزاي بيكتب اسم الطرف التاني). المبلغ والرصيد والمصاريف والتاريخ
  /// ورقم العملية كلهم من `sms_extract` — نفس القواعد للبنك المعروف وللمجهول.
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
    final s = SmsText.prepare(raw);
    if (s.length < 12) {
      fail?.call(SmsFail.short);
      return null;
    }
    final f = SmsFold.of(s);
    final vf = family != null
        ? family == 'vfcash'
        : (s.contains('فودافون كاش') || s.contains('محفظتك') || s.contains('تاريخ العملية'));
    return vf
        ? _vf(s, f, now, fail, arrivedAt)
        : _alex(s, f, now, fail, arrivedAt);
  }

  // ---------- ALEXBANK ----------
  static final RegExp _account = RegExp(r'من\s+حسابك\s+([0-9]{2,})');
  static final RegExp _terminal = RegExp(r'ماكينة\s+السحب\s+([A-Za-z0-9\-]{2,})');

  static BankSms? _alex(String s, String f, DateTime? now,
      [void Function(String code)? fail, DateTime? arrivedAt]) {
    // النوع من صياغة البنك نفسه — دي الحاجة الوحيدة اللي القالب بيعرفها أحسن
    // من المفكّك العام.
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

    final (bal, balSpan) = SmsBalance.find(f);
    final amount = SmsAmount.find(f, balSpan)?.amount;
    if (amount == null) {
      fail?.call(SmsFail.amount);
      return null;
    }

    // (559) وقت الوصول أولًا، وتاريخ النص بيتقرا بس لما مفيش وقت وصول.
    // (567) الترتيب لما التاريخ ملتبس (يوم وشهر الاتنين ≤١٢): السحب من الماكينة
    // يوم/شهر زي ما البنك بيكتبه، والتحويلات شهر/يوم — نفس قاعدة 559.
    final d = SmsWhen.find(f, arrivedAt, ambiguousDayFirst: kind == 'atm');
    if (d.bad) {
      // تاريخ في النص ومستحيل: النص مش موثوق فيه، والرسالة بتتحط في
      // «مقدرناش نقراها» بسبب «التاريخ غلط» بدل ما تتسجل من غير ما حد يعرف.
      fail?.call(SmsFail.date);
      return null;
    }
    final when = d.when;
    final known = d.known;

    final tx = SmsId.find(s, f) ?? '';
    final party = SmsParty.find(s, f, kind);
    final acct = _account.firstMatch(s)?.group(1);
    final term = kind == 'atm' ? _terminal.firstMatch(s)?.group(1) : null;

    return BankSms(
      id: tx.isNotEmpty
          ? tx
          : '${kind}_${_stamp(when)}_${amount.toStringAsFixed(2)}_${term ?? ''}',
      kind: kind,
      amount: amount,
      when: when,
      party: (party != null && party.isNotEmpty && party != 'حسابك') ? party : null,
      account: acct,
      terminal: term,
      // (567) الرصيد بقى بيتقرا من أي رسالة بقالب البنك، مش من رسائل الماكينة
      // بس — دلوقتي القالب بيلقط «الرصيد» بأي صياغة، والرصيد هو اللي بيتبني
      // عليه سؤال المطابقة.
      balance: bal,
      source: 'alexbank',
      whenKnown: known,
    );
  }

  // ---------- VF-Cash ----------
  static BankSms? _vf(String s, String f, DateTime? now,
      [void Function(String code)? fail, DateTime? arrivedAt]) {
    final refund = s.contains('استرداد') || s.contains('استرجاع');
    final out = s.contains('تم تحويل');
    final pay = s.contains('تم دفع');
    String kind;
    String? party;
    if (refund) {
      kind = 'refund';
      party = RegExp(r'من\s+([^\s]+)\s+رصيد').firstMatch(s)?.group(1);
    } else if (out) {
      kind = 'out';
    } else if (pay) {
      kind = 'out';
      party = RegExp(r'(?:جنيه|جنية|جم)\s*ل\s*([^\s.,:]+)').firstMatch(s)?.group(1);
    } else {
      fail?.call(SmsFail.direction);
      return null;
    }

    final (bal, balSpan) = SmsBalance.find(f);
    final amount = SmsAmount.find(f, balSpan)?.amount;
    if (amount == null) {
      fail?.call(SmsFail.amount);
      return null;
    }
    final fee = SmsFee.find(f);

    // «تاريخ العملية 13:30 28-11-26» و«تاريخ العملية 28-11-26 13:29» — الاتنين
    // بيمشوا على نفس المسار دلوقتي (يوم-شهر-سنة دايمًا في فودافون).
    final d = SmsWhen.find(f, arrivedAt);
    if (d.bad) {
      // (567) كان بيرجع null من غير سبب، فالرسالة كانت بتظهر «مش معروف ليه».
      fail?.call(SmsFail.date);
      return null;
    }
    final when = d.when;
    final known = d.known;

    final id = SmsId.find(s, f) ?? '';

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
