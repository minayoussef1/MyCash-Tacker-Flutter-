import '../data/accounts_data.dart';
import '../models/models.dart';
import 'bank_sms.dart';
import 'sms_extract.dart';
import 'sms_fail.dart';
import 'bill_sms.dart';
import 'sms_inbox.dart';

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
  static const List<SmsKnown> known = SmsSenders.known;

  /// توحيد الحروف المتشابهة والحروف الكبيرة عشان المقارنة تبقى بسيطة. طول النص
  /// ما بيتغيرش (استبدال حرف بحرف) فمواضع التطابق بتنطبق على النص الأصلي.
  static String fold(String s) => SmsFold.of(s);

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
  /// (526) الرسالة شكلها فلوس؟ مبلغ + عملة، من غير أي افتراض عن مصدرها.
  /// بتتستخدم للمرسل اللي مش معلن: بنسأل المستخدم يضيفه بدل ما نتجاهله.
  static bool looksLikeMoney(String raw) {
    final f = SmsFold.of(raw);
    final s = f.length == raw.length ? raw : f;
    return RegExp(SmsPatterns.numSrc + r'\s*' + SmsCur.src).hasMatch(s) ||
        RegExp(SmsCur.src + r'\s*' + SmsPatterns.numSrc).hasMatch(s);
  }

  /// (567) المفكّك العام: ترتيب نداءات على `sms_extract` بس — مفيش قاعدة
  /// استخراج واحدة هنا. كان فيه ٣٠٠ سطر regex بتعمل نفس الشغل بقواعد تانية.
  ///
  /// [strict] هو وضع القراءة التلقائية: بيطلب دليل إن الرسالة حركة (مرجع أو
  /// رصيد أو تاريخ) عشان إعلانات المرسل ما تتحولش حركات، وبيوقّف الرسالة لو
  /// فيها تاريخ مستحيل بدل ما يعدّيها.
  static SmsParsed parse(String text, String key, String? type,
      {DateTime? now, String? dir, bool strict = false}) {
    final s0 = text;
    var f = SmsRoute.fold(s0);
    final s = f.length == s0.length ? s0 : f;
    if (f.length != s.length) f = SmsRoute.fold(s);
    SmsParsed fail(String why) => SmsParsed(key: key, type: type, why: why);

    final isOtp = SmsOtp.of(f);

    // الرصيد الأول عشان ما نقراش رقمه كمبلغ.
    final (balance, balSpan) = SmsBalance.find(f);
    final money = SmsAmount.find(f, balSpan);
    if (money == null) {
      return fail(isOtp ? SmsFail.notMoney : SmsFail.amount);
    }
    final amount = money.amount;
    final curOut = SmsCur.of(money.cur);

    final kind = SmsDirection.find(f, hint: dir);
    final id = SmsId.find(s, f);
    final d = SmsWhen.find(f, now);
    if (kind == null) {
      return fail(isOtp ? SmsFail.notMoney : SmsFail.direction);
    }
    if (d.bad && strict) {
      // (567) تاريخ في النص ومستحيل: مش بنسجّلها من غير ما حد يعرف.
      return fail(SmsFail.date);
    }
    final when = d.when;
    // وقت الوصول (now من المسار التلقائي) هو الحقيقة، زي 559.
    final known = now != null ? true : d.known;
    if (strict && id == null && balance == null && !known) {
      return fail(SmsFail.notMoney);
    }
    if (isOtp && id == null && balance == null) return fail(SmsFail.notMoney);

    final party = SmsParty.find(s, f, kind);
    final fee = SmsFee.find(f);
    final stamp =
        '${when.year}-${when.month}-${when.day}_${when.hour}:${when.minute.toString().padLeft(2, '0')}';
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
        fee: fee,
        source: key,
        currency: curOut,
        guess: true,
        whenKnown: known,
      ),
    );
  }
}
