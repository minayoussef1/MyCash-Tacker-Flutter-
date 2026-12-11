/// (274) وعي الكلام: التطبيق بيسأل سؤال واحد بس لما الجملة تنقصها حاجة،
/// وبيتعلّم من اللي المستخدم بيعمله فعلًا (مش من فورم) عشان يسأل أقل.
///
/// كل حاجة بيانات: الكلمات في voice_lexicon.dart، والقواعد هنا، والعدّادات
/// في rest['voice'] (شوف VoicePatterns تحت).
library;

import '../models/models.dart';
import 'voice_lexicon.dart';
import 'voice_logic.dart';

/// سؤال واحد بس: خانة ناقصة، صيغة السؤال، وإجابات جاهزة يدوس عليها.
class VoiceAsk {
  final String slot;
  final String questionKey;
  final List<(String, String)> chips; // (id, label: مفتاح ترجمة أو اسم)

  const VoiceAsk(this.slot, this.questionKey, this.chips);
}

/// نتيجة الجولة: إما اتحلّت، أو محتاجة سؤال واحد.
class VoiceTurn {
  final VoiceAsk? ask;
  final VoiceResult? result;

  /// اللي اتعبّى من نمط متعلّم — بيتعرض في كارت المراجعة، مش بيتخبّى.
  final String? filledFrom;

  /// نسبة ثقة النمط اللي اتّبع (0 لو مفيش).
  final double strength;

  /// محفظة اتحددت من الإجابة أو من النمط المتعلّم.
  final String? wallet;

  const VoiceTurn(
      {this.ask, this.result, this.filledFrom, this.wallet, this.strength = 0});

  bool get needsAnswer => ask != null;
}

/// قرار من العدّادات: أقوى قيمة، نسبتها، وهل هي واضحة كفاية.
class Majority {
  final String? top;
  final int topCount;
  final int total;
  const Majority(this.top, this.topCount, this.total);

  double get ratio => total == 0 ? 0 : topCount / total;

  /// نمط قوي: 3 مرات على الأقل و70% من الحالات — يتعبّى لوحده.
  bool get strong => top != null && topCount >= 3 && ratio >= 0.7;

  /// نمط ضعيف: فيه قائد بس مش واضح — نسأل والقائد أول شريحة.
  bool get weak => top != null && topCount >= 2 && !strong;
}

/// الأنماط المتعلّمة: عدّادات في rest['voice']، بشكل نسخة 1.
///
/// الشكل:
/// {
///   "v": 1,
///   "tw": {"w2": 7, "w1": 2},                  // محفظة التحويل
///   "cw": {"w1": 12, "w3": 1},                 // محفظة الكاش/المصروف
///   "pc": {"كارفور": {"تسوق": 9, "أكل": 2}},    // التاجر -> البند
///   "pp": {"صاحبي": {"person": 3, "wallet": 1}},// فلوس لشخص ولا محفظة
///   "sold": {"income": 5, "expense": 1}        // «بعت» معناها إيه عنده
/// }
///
/// الحجم: كل خريطة محدودة بعدد مفاتيح صغير (شوف _cap) وبتتشذب بالأسوأ
/// (الأقل عدّاد) لما تتملى، فالملف بيفضل كام مية بايت مهما استخدم سنين.
class VoicePatterns {
  static const int version = 1;
  static const String key = 'voice';

  /// أقصى عدد مفاتيح في كل خريطة — ده اللي بيمنع تضخّم الملف.
  static const int maxWallets = 6;
  static const int maxPayees = 40;
  static const int maxPeople = 40;

  final Map<String, dynamic> raw;
  const VoicePatterns(this.raw);

  factory VoicePatterns.of(AppData d) {
    final v = d.rest[key];
    return VoicePatterns(v is Map ? Map<String, dynamic>.from(v) : const {});
  }

  Map<String, int> _counts(String k) {
    final v = raw[k];
    if (v is! Map) return const {};
    final out = <String, int>{};
    v.forEach((key, val) {
      final n = val is num ? val.toInt() : int.tryParse('$val');
      if (n != null && n > 0) out['$key'] = n;
    });
    return out;
  }

  Map<String, Map<String, int>> _nested(String k) {
    final v = raw[k];
    if (v is! Map) return const {};
    final out = <String, Map<String, int>>{};
    v.forEach((key, val) {
      if (val is! Map) return;
      final inner = <String, int>{};
      val.forEach((k2, v2) {
        final n = v2 is num ? v2.toInt() : int.tryParse('$v2');
        if (n != null && n > 0) inner['$k2'] = n;
      });
      if (inner.isNotEmpty) out['$key'] = inner;
    });
    return out;
  }

  /// محفظة التحويل.
  Majority get transferWallet => _majority(_counts('tw'));

  /// محفظة المصروف النقدي.
  Majority get cashWallet => _majority(_counts('cw'));

  /// البند الغالب لتاجر.
  Majority catFor(String payee) => _majority(_nested('pc')[payee] ?? const {});

  /// فلوس لشخص ولا تحويل محفظة.
  Majority phrasingFor(String person) =>
      _majority(_nested('pp')[person] ?? const {});

  /// «بعت» معناها إيه عنده.
  Majority get soldMeaning => _majority(_counts('sold'));

  static Majority _majority(Map<String, int> m) {
    if (m.isEmpty) return const Majority(null, 0, 0);
    var top = '';
    var best = 0, total = 0;
    m.forEach((k, v) {
      total += v;
      if (v > best) {
        best = v;
        top = k;
      }
    });
    return Majority(top, best, total);
  }

  /// ترتيب القيم من الأكتر للأقل (عشان الشرائح تيجي من تاريخه هو).
  List<String> ranked(String k) {
    final m = Map<String, int>.from(_counts(k));
    final keys = m.keys.toList()
      ..sort((a, b) => (m[b] ?? 0).compareTo(m[a] ?? 0));
    return keys;
  }

  List<String> rankedNested(String k, String inner) {
    final m = Map<String, int>.from(_nested(k)[inner] ?? const {});
    final keys = m.keys.toList()
      ..sort((a, b) => (m[b] ?? 0).compareTo(m[a] ?? 0));
    return keys;
  }

  /// وزن التصحيح: التصحيح الواحد بيساوي 3 مرات قبول صامت، عشان غلطة واحدة
  /// من المستخدم تغيّر اللي جاي على طول.
  static const int correctionWeight = 3;

  /// زوّد عدّاد وحافظ على الحد الأقصى (بنشذب الأقل عدّاد).
  VoicePatterns bump(String k, String id, {int w = 1}) {
    final m = Map<String, int>.from(_counts(k));
    m[id] = (m[id] ?? 0) + w;
    return _withCounts(k, m, k == 'tw' || k == 'cw' ? maxWallets : maxPeople);
  }

  /// تصحيح: القيمة القديمة بتتنسي نص عدّادها، والجديدة بتاخد وزن تصحيح.
  /// تصحيح واحد بيقلب الترشيح على طول، وتصحيحين بيخلّوه صامت.
  VoicePatterns correct(String k, String? oldId, String newId) {
    final m = Map<String, int>.from(_counts(k));
    if (oldId != null && oldId.isNotEmpty && oldId != newId) {
      final half = (m[oldId] ?? 0) ~/ 2;
      if (half <= 0) {
        m.remove(oldId);
      } else {
        m[oldId] = half;
      }
    }
    m[newId] = (m[newId] ?? 0) + correctionWeight;
    return _withCounts(k, m, k == 'tw' || k == 'cw' ? maxWallets : maxPeople);
  }

  /// تصحيح البند لتاجر: نفس فكرة correct بس على خريطة متداخلة.
  VoicePatterns correctCat(String payee, String? oldCat, String newCat) {
    final all = <String, Map<String, int>>{
      for (final e in _nested('pc').entries) e.key: Map<String, int>.from(e.value)
    };
    final m = all[payee] ?? <String, int>{};
    if (oldCat != null && oldCat.isNotEmpty && oldCat != newCat) {
      final half = (m[oldCat] ?? 0) ~/ 2;
      if (half <= 0) {
        m.remove(oldCat);
      } else {
        m[oldCat] = half;
      }
    }
    m[newCat] = (m[newCat] ?? 0) + correctionWeight;
    all[payee] = m;
    return _withNested('pc', all, maxPayees);
  }

  VoicePatterns bumpNested(String k, String outer, String inner, {int w = 1}) {
    final all = <String, Map<String, int>>{
      for (final e in _nested(k).entries) e.key: Map<String, int>.from(e.value)
    };
    final m = all[outer] ?? <String, int>{};
    m[inner] = (m[inner] ?? 0) + w;
    all[outer] = m;
    return _withNested(k, all, k == 'pc' ? maxPayees : maxPeople);
  }

  VoicePatterns _withCounts(String k, Map<String, int> m, int cap) {
    final out = Map<String, dynamic>.from(raw)..['v'] = version;
    out[k] = _cap(m, cap);
    return VoicePatterns(out);
  }

  VoicePatterns _withNested(String k, Map<String, Map<String, int>> m, int cap) {
    final out = Map<String, dynamic>.from(raw)..['v'] = version;
    final kept = <String, dynamic>{};
    for (final e in _capKeys(m, cap)) {
      kept[e] = _cap(m[e]!, 12);
    }
    out[k] = kept;
    return VoicePatterns(out);
  }

  static Map<String, int> _cap(Map<String, int> m, int cap) {
    if (m.length <= cap) return m;
    final keys = m.keys.toList()
      ..sort((a, b) => (m[b] ?? 0).compareTo(m[a] ?? 0));
    return {for (final k in keys.take(cap)) k: m[k]!};
  }

  static List<String> _capKeys(Map<String, Map<String, int>> m, int cap) {
    final keys = m.keys.toList()
      ..sort((a, b) {
        final sa = m[a]!.values.fold<int>(0, (x, y) => x + y);
        final sb = m[b]!.values.fold<int>(0, (x, y) => x + y);
        return sb.compareTo(sa);
      });
    return keys.take(cap).toList();
  }

  Map<String, dynamic> toMap() => raw;
}

// ------------------------------------------------------------------ الكلمات

final Set<String> _walletish = <String>{
  'انستاباي', 'انستا', 'instapay', 'فودافون', 'كاش', 'البنك', 'بنك', 'atm',
  'ماكينه', 'فيزا', 'محفظه', 'المحفظه', 'حساب', 'الحساب',
};

final Set<String> _thingWords = <String>{
  'الموبايل', 'موبايل', 'تليفون', 'العربيه', 'عربيه', 'اللابتوب', 'لابتوب',
  'الشاشه', 'حاجه', 'الحاجه', 'الجهاز', 'جهاز', 'الدهب', 'دهب', 'الاثاث',
};

final Set<String> _moneyWords = <String>{'فلوس', 'الفلوس', 'مبلغ', 'كاش'};

/// بنشيل السوابق اللي بتتلزق في الكلام: و، ب، ل، ال (للبنك -> بنك).
String _strip(String w) {
  var r = w;
  for (var i = 0; i < 2; i++) {
    if (r.length > 3 && r.startsWith('و')) r = r.substring(1);
    if (r.length > 3 && r.startsWith('ب')) r = r.substring(1);
    if (r.length > 3 && r.startsWith('ل')) r = r.substring(1);
    if (r.length > 3 && r.startsWith('ال')) r = r.substring(2);
  }
  return r;
}

bool _hit(List<String> t, Set<String> s) =>
    t.any((w) => s.contains(w) || s.contains(_strip(w)));

bool _hasWalletWord(List<String> t) => _hit(t, _walletish);

/// (274) المحفظة اللي اتسمّت بالاسم في الجملة («لفودافون كاش»).
String? _walletIn(List<String> t, List<Wallet> wallets) {
  for (final w in wallets) {
    final wn = vNorm(w.name).split(' ').where((e) => e.isNotEmpty).toList();
    if (wn.isNotEmpty && wn.every(t.contains)) return w.id;
  }
  return null;
}

/// (274) كلمات قرابة في الحقيقة جهات مش أشخاص: «حوّلت من البنك» مش فلوس
/// لواحد صاحبك، فمينفعش يتعاملوا كشخص في سؤال التحويل.
final Set<String> _orgish = <String>{
  'البنك', 'بنك', 'الشركه', 'المحل', 'الحساب', 'الماكينه',
};

bool _hasPerson(List<String> t) {
  if (_hit(t, kRelWords.difference(_orgish))) return true;
  for (var i = 0; i < t.length - 1; i++) {
    final w = t[i];
    if (w == 'ل' || (w.startsWith('ل') && w.length > 3)) {
      final nx = _strip(t[i + 1]);
      if (nx.length > 2 &&
          !_moneyWords.contains(nx) &&
          !_walletish.contains(nx)) {
        return true;
      }
    }
  }
  return false;
}

String? _ambiguousWord(List<String> t) {
  for (final w in t) {
    final s = _strip(w);
    if (s == 'تحويل' || s == 'حولت' || s == 'حول') return 'transfer';
    if (s == 'بعت' || s == 'بعتت') return 'sold';
  }
  return null;
}

/// بيعيد كتابة النتيجة بالنوع اللي الحوار حسمه، وبيخلي البند «الديون» لو
/// العملية مع شخص.
VoiceResult? _retype(VoiceResult? base, String type, {String? cat}) {
  if (base == null || base.items.isEmpty) return base;
  return VoiceResult(
    [
      for (final it in base.items)
        VoiceItem(type, cat ?? it.cat, it.amt, it.note,
            needsPerson: it.needsPerson, manual: it.manual)
    ],
    base.w,
    base.dOff,
  );
}

/// (274) بند التاجر المتعلّم: لو التحليل وقع على «أخرى» (أو مفيش بند) وفيه
/// نمط قوي للتاجر ده، بنعبّي البند منه — وبيتعرض في كارت المراجعة.
VoiceTurn _finish(VoiceResult? base, VoicePatterns pat) {
  if (base == null || base.items.isEmpty) return VoiceTurn(result: base);
  final it = base.items.first;
  if (it.type == 'expense' && it.note.isNotEmpty) {
    final m = pat.catFor(it.note);
    if (m.strong &&
        m.top != null &&
        m.top != it.cat &&
        (it.cat.isEmpty || it.cat == 'أخرى')) {
      return VoiceTurn(
          result: _retype(base, it.type, cat: m.top),
          filledFrom: 'pc',
          strength: m.ratio);
    }
  }
  return VoiceTurn(result: base);
}

/// الجولة: بتحل الجملة، أو بترجّع سؤال واحد.
VoiceTurn dialogue(String text, List<Wallet> wallets, String lang,
    VoicePatterns pat, {String? answerSlot, String? answerId}) {
  final norm = text
      .split(RegExp(r'\s+'))
      .map(vNorm)
      .where((e) => e.isNotEmpty)
      .toList();
  final base = parseVoice(text, wallets, lang);
  final hasAmount = base != null && base.items.isNotEmpty;
  final amb = _ambiguousWord(norm);

  // ---------- تحويل ----------
  if (amb == 'transfer') {
    final namedWallet = (base?.w != null) || _hasWalletWord(norm);
    final person = _hasPerson(norm);

    if (answerSlot == 'transfer_target' && answerId != null) {
      if (answerId == 'person') {
        return VoiceTurn(
            result: _retype(base, 'loan', cat: 'الديون'), wallet: null);
      }
      return VoiceTurn(result: _retype(base, 'transfer'), wallet: answerId);
    }
    if (namedWallet && !person) {
      return VoiceTurn(
          result: _retype(base, 'transfer'),
          wallet: base?.w ?? _walletIn(norm, wallets));
    }
    if (person && !namedWallet) {
      final m = pat.phrasingFor('person');
      if (m.strong) {
        return VoiceTurn(
            result: _retype(base, m.top == 'wallet' ? 'transfer' : 'loan',
                cat: m.top == 'wallet' ? null : 'الديون'),
            filledFrom: 'pp:person',
            strength: m.ratio);
      }
      if (!hasAmount) return VoiceTurn(result: base);
      return VoiceTurn(
          ask: VoiceAsk('transfer_target', 'voice_q_transfer_person', [
        if (m.weak && m.top == 'wallet') ('wallet', 'voice_chip_wallet'),
        if (m.weak && m.top == 'person') ('loan', 'voice_chip_loan'),
        ('loan', 'voice_chip_loan'),
        ('expense', 'voice_chip_expense'),
      ]));
    }
    final m = pat.transferWallet;
    if (m.strong && wallets.any((w) => w.id == m.top)) {
      return VoiceTurn(
          result: _retype(base, 'transfer'),
          wallet: m.top,
          filledFrom: 'tw',
          strength: m.ratio);
    }
    if (!hasAmount) return VoiceTurn(result: base);
    // الشرائح من تاريخه: المحفظة اللي بيحوّل منها الأول، وبعدين الباقي
    final ranked = pat.ranked('tw').where((id) => wallets.any((w) => w.id == id));
    final order = <Wallet>[
      for (final id in ranked) wallets.firstWhere((w) => w.id == id),
      ...wallets.where((w) => !ranked.contains(w.id)),
    ];
    return VoiceTurn(
        ask: VoiceAsk('transfer_target', 'voice_q_transfer_wallet', [
      for (final w in order.take(3)) (w.id, w.name),
      ('person', 'voice_chip_person'),
    ]));
  }

  // ---------- بعت ----------
  if (amb == 'sold') {
    if (answerSlot == 'sold_or_sent' && answerId != null) {
      final income = answerId == 'sold';
      return VoiceTurn(
          result: _retype(base, income ? 'income' : 'expense'));
    }
    final thing = _hit(norm, _thingWords);
    final money = _hit(norm, _moneyWords);
    final person = _hasPerson(norm);
    if (thing && !money) return VoiceTurn(result: _retype(base, 'income'));
    if (money && person) return VoiceTurn(result: _retype(base, 'expense'));
    final m = pat.soldMeaning;
    if (m.strong) {
      return VoiceTurn(
          result: _retype(base, m.top ?? 'income'),
          filledFrom: 'sold',
          strength: m.ratio);
    }
    if (!hasAmount) return VoiceTurn(result: base);
    final lead = m.top;
    return VoiceTurn(
        ask: VoiceAsk('sold_or_sent', 'voice_q_sold_or_sent', [
      if (m.weak && lead == 'income') ('sold', 'voice_chip_sold'),
      if (m.weak && lead == 'expense') ('sent', 'voice_chip_sent'),
      if (!(m.weak && lead == 'income')) ('sold', 'voice_chip_sold'),
      if (!(m.weak && lead == 'expense')) ('sent', 'voice_chip_sent'),
    ]));
  }

  return _finish(base, pat);
}

/// التعلّم وقت الحفظ: بيزوّد عدّاد واحد أو اتنين، وبيرجّع الخريطة الجديدة.
/// مفيش كتابة هنا — الشاشة هي اللي بتحفظ.
VoicePatterns learnCommit(
  VoicePatterns pat,
  VoiceResult res,
  String? wallet, {
  bool walletCorrected = false,
  bool catCorrected = false,
}) {
  var p = pat;
  final ww = walletCorrected ? VoicePatterns.correctionWeight : 1;
  final cw = catCorrected ? VoicePatterns.correctionWeight : 1;
  if (wallet != null && wallet.isNotEmpty) {
    final t = res.items.isEmpty ? '' : res.items.first.type;
    if (t == 'transfer') {
      p = p.bump('tw', wallet, w: ww);
    } else if (t == 'expense' || t == 'income') {
      p = p.bump('cw', wallet, w: ww);
    }
  }
  for (final it in res.items) {
    if (it.type == 'loan' || it.type == 'borrow' || it.type == 'repay') {
      if (it.note.isNotEmpty) {
        p = p.bumpNested('pp', 'person', 'person');
      }
    }
    if (it.cat.isNotEmpty && it.note.isNotEmpty && it.type == 'expense') {
      p = p.bumpNested('pc', it.note, it.cat, w: cw);
    }
  }
  return p;
}

/// تصحيح بالكلام: «لأ، من فودافون كاش» أو «لأ، تسوق».
/// بيرجع (slot, id) أو null لو مش تصحيح.
(String, String)? parseCorrection(String text, List<Wallet> wallets) {
  final t = text
      .replaceAll(RegExp('[،,.!?؟]'), ' ')
      .split(RegExp(r'\s+'))
      .map(vNorm)
      .where((e) => e.isNotEmpty)
      .toList();
  if (t.isEmpty) return null;
  const neg = {'لا', 'لأ', 'لاء', 'مش', 'غلط', 'لما', 'لاسيما'};
  final isNeg = t.any(neg.contains);
  if (!isNeg) return null;
  for (final w in wallets) {
    final wn = vNorm(w.name).split(' ').where((e) => e.isNotEmpty);
    if (wn.every(t.contains)) return ('tw', w.id);
  }
  for (final tok in t) {
    final c = catOfWord(tok) ?? catOfWord(_stripTok(tok));
    if (c != null) return ('pc', c);
  }
  return null;
}

String _stripTok(String w) {
  var r = w;
  for (var i = 0; i < 2; i++) {
    if (r.length > 3 && r.startsWith('و')) r = r.substring(1);
    if (r.length > 3 && r.startsWith('ب')) r = r.substring(1);
    if (r.length > 3 && r.startsWith('ل')) r = r.substring(1);
    if (r.length > 3 && r.startsWith('ال')) r = r.substring(2);
  }
  return r;
}
