import '../models/models.dart';
import 'bank_sms.dart';
import 'bill_sms.dart';

/// عنصر في قائمة الانتظار: إما حركة بنك أو فاتورة مستحقة.
class SmsPending {
  /// 'tx' حركة · 'bill' فاتورة
  final String kind;
  final BankSms? tx;
  final BillSms? bill;

  const SmsPending.tx(BankSms this.tx)
      : kind = 'tx',
        bill = null;

  const SmsPending.bill(BillSms this.bill)
      : kind = 'bill',
        tx = null;

  String get id => kind == 'bill' ? bill!.id : tx!.id;

  /// مفتاح الفترة: للفاتورة بيفرّق بين شهر وشهر، وللحركة هو رقم العملية.
  String get pid => kind == 'bill'
      ? '${bill!.id}@${bill!.due.year}-${bill!.due.month}'
      : tx!.id;

  DateTime get when => kind == 'bill' ? bill!.due : tx!.when;

  Map<String, dynamic> toJson() => {
        'k': kind,
        'b': kind == 'bill' ? bill!.toJson() : tx!.toJson(),
      };

  static SmsPending? fromJson(Map<String, dynamic> j) {
    final k = '${j['k'] ?? 'tx'}';
    final raw = j['b'];
    if (raw is Map) {
      final m = Map<String, dynamic>.from(raw);
      if (k == 'bill') {
        final b = BillSms.fromJson(m);
        return b == null ? null : SmsPending.bill(b);
      }
      final t = BankSms.fromJson(m);
      return t == null ? null : SmsPending.tx(t);
    }
    // شكل قديم (قبل 112): الحركة كانت متخزنة على طول من غير غلاف.
    final t = BankSms.fromJson(j);
    return t == null ? null : SmsPending.tx(t);
  }
}

/// مصدر بيقرا منه: اسم المرسل + نوعه.
class SmsSource {
  final String name;
  final String type; // 'bank' | 'wallet' | 'bills'
  const SmsSource(this.name, this.type);

  Map<String, dynamic> toJson() => {'name': name, 'type': type};

  static SmsSource? fromJson(Map<String, dynamic> j) {
    final n = '${j['name'] ?? ''}'.trim();
    if (n.isEmpty) return null;
    final t = '${j['type'] ?? 'bank'}';
    return SmsSource(n, (t == 'bills' || t == 'wallet') ? t : 'bank');
  }
}

/// مخزن الرسائل المعلّقة والمصادر. بيتحفظ في rest بتاع AppData،
/// فبيطلع مع النسخة الاحتياطية المشفّرة زي أي بيانات تانية.
class SmsInbox {
  /// أقصى عدد مفاتيح بنفتكرها عشان الرسالة المتجاهلة أو المتسجلة ما ترجعش تاني.
  static const int maxSeen = 400;

  /// (526) المصادر اللي بيبدأ بيها التطبيق: البنوك والمحافظ المصرية.
  ///
  /// قاعدة الأمانة: الاسم هنا هو *الاسم المتوقع لاسم المرسل*، مش عبارة من
  /// نص الرسالة. الأسماء الطويلة بتتطابق بـ`contains` على اسم المرسل، فالأسماء
  /// القصيرة اللي ممكن تتطابق غلط (زي `FAB` جوه `FABRIC`) اتكتبت كاملة.
  /// اللي مش متأكد من شكل اسم مرسله اتكتب بالاسم الكامل، والمستخدم يقدر
  /// يزوّد أو يمسح من شاشة المصادر.
  static const List<SmsSource> defaults = [
    // بنوك
    SmsSource('ALEXBANK', 'bank'),
    SmsSource('NBE', 'bank'),
    SmsSource('BANQUE MISR', 'bank'),
    SmsSource('CIB', 'bank'),
    SmsSource('QNB', 'bank'),
    SmsSource('BANQUE DU CAIRE', 'bank'),
    SmsSource('HSBC', 'bank'),
    SmsSource('BARCLAYS', 'bank'),
    SmsSource('CREDIT AGRICOLE', 'bank'),
    SmsSource('AAIB', 'bank'),
    SmsSource('FAISAL', 'bank'),
    SmsSource('ARAB INVESTMENT BANK', 'bank'),
    SmsSource('EGBANK', 'bank'),
    SmsSource('ADIB', 'bank'),
    SmsSource('AL BARAKA', 'bank'),
    SmsSource('MASHREQ', 'bank'),
    SmsSource('EMIRATES NBD', 'bank'),
    SmsSource('SAIB', 'bank'),
    SmsSource('ATTIJARIWAFA', 'bank'),
    SmsSource('AL AHLI KUWAITI', 'bank'),
    SmsSource('FIRST ABU DHABI', 'bank'),
    SmsSource('AGRICULTURAL BANK', 'bank'),
    SmsSource('INDUSTRIAL DEVELOPMENT', 'bank'),
    SmsSource('SUEZ CANAL', 'bank'),
    SmsSource('HOUSING AND DEVELOPMENT', 'bank'),
    SmsSource('NBK', 'bank'),
    // محافظ
    SmsSource('VF-Cash', 'wallet'),
    SmsSource('Etisalat Cash', 'wallet'),
    SmsSource('Orange Cash', 'wallet'),
    SmsSource('WE Pay', 'wallet'),
    SmsSource('InstaPay', 'wallet'),
    SmsSource('Valu', 'wallet'),
    SmsSource('Fawry', 'wallet'),
    SmsSource('Meeza', 'wallet'),
    SmsSource('Aman', 'wallet'),
    SmsSource('Masary', 'wallet'),
    SmsSource('Telda', 'wallet'),
    SmsSource('Paymob', 'wallet'),
    // فواتير
    SmsSource('Orange DSL', 'bills'),
  ];

  static bool isOn(AppData d) => d.rest['smsOn'] == true;

  static List<SmsSource> sources(AppData d) {
    final v = d.rest['smsSenders'];
    if (v is! List) return defaults;
    final out = <SmsSource>[];
    for (final e in v) {
      if (e is Map) {
        final s = SmsSource.fromJson(Map<String, dynamic>.from(e));
        if (s != null) out.add(s);
      }
    }
    return out;
  }

  static String _norm(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  /// نوع المرسل لو المستخدم ضافه، وإلا null (يعني منقراهوش).
  static String? typeOf(AppData d, String sender) {
    final s = _norm(sender);
    if (s.isEmpty) return null;
    for (final src in sources(d)) {
      final n = _norm(src.name);
      if (n.isEmpty) continue;
      if (s == n || s.contains(n)) return src.type;
    }
    return null;
  }

  static List<SmsPending> pending(AppData d) {
    final v = d.rest['smsPending'];
    if (v is! List) return const [];
    final out = <SmsPending>[];
    for (final e in v) {
      if (e is Map) {
        final p = SmsPending.fromJson(Map<String, dynamic>.from(e));
        if (p != null) out.add(p);
      }
    }
    out.sort((a, b) => b.when.compareTo(a.when));
    return out;
  }

  static Set<String> seen(AppData d) {
    final v = d.rest['smsSeen'];
    if (v is! List) return <String>{};
    return {for (final e in v) '$e'};
  }

  /// المحفظة المربوطة برقم حساب، لو المستخدم ربطها قبل كده.
  static String? walletFor(AppData d, String? account) {
    if (account == null || account.isEmpty) return null;
    final m = d.rest['smsAcct'];
    if (m is! Map) return null;
    final v = m[account];
    if (v == null) return null;
    for (final w in d.wallets) {
      if (w.id == '$v') return w.id;
    }
    return null;
  }

  /// المحفظة المربوطة بمصدر معيّن (ALEXBANK / VF Cash) من شاشة "محافظ البنك".
  static String? walletForSource(AppData d, String source) {
    if (source.isEmpty) return null;
    final m = d.rest['walletSrc'];
    if (m is! Map) return null;
    for (final w in d.wallets) {
      if ('${m[w.id] ?? ''}' == source) return w.id;
    }
    return null;
  }

  static num? _n(dynamic v) => v is num ? v : num.tryParse('$v');

  /// المصدر اللي المحفظة بتتابع رصيدها منه.
  static String? sourceOf(AppData d, String walletId) {
    final m = d.rest['walletSrc'];
    if (m is! Map) return null;
    final v = m[walletId];
    return v == null ? null : '$v';
  }

  static Map<String, dynamic>? _sub(AppData d, String key, String walletId) {
    final m = d.rest[key];
    if (m is! Map) return null;
    final v = m[walletId];
    return v is Map ? Map<String, dynamic>.from(v) : null;
  }

  /// رصيد البنك المتوقع: آخر رصيد جه في رسالة، معدّل بكل حركة بنك مؤكدة بعده.
  static num? bankBalance(AppData d, String walletId) {
    final a = _sub(d, 'balAnchor', walletId);
    if (a == null) return null;
    final amt = _n(a['amt']);
    if (amt == null) return null;
    final ts = _n(a['ts'])?.toInt() ?? 0;
    var v = amt;
    for (final x in d.tx) {
      if (x.w != walletId) continue;
      if (!x.extra.containsKey('sms')) continue;
      if (x.t <= ts) continue;
      v += x.type == 'income' ? x.amt : -x.amt;
    }
    return v;
  }

  /// (561) سطر البنك تحت المحفظة: آخر رصيد بنك معروف، وفرقه عن رصيد
  /// المحفظة المحسوب. null = مفيش رسالة رصيد للمحفظة دي، فمفيش سطر خالص.
  ///
  /// الرصيد هنا هو رصيد الرسالة معدّل بالحركات البنكية المؤكدة بعدها
  /// ([bankBalance])، عشان الفرق ما يتغيّرش كل ما تتسجل حركة جديدة:
  /// الحركة بتزوّد الطرفين بنفس المقدار، فالفرق بيفضل هو نفسه.
  static ({num bank, num diff})? lineOf(AppData d, String walletId, num walletBal) {
    final b = bankBalance(d, walletId);
    if (b == null) return null;
    return (bank: b, diff: b - walletBal);
  }

  /// آخر فرق اتلقط بين رصيد الرسالة والرصيد المتوقع.
  static Map<String, dynamic>? noteOf(AppData d, String walletId) =>
      _sub(d, 'balNote', walletId);
}
