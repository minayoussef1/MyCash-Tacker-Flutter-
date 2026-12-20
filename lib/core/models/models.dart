enum Perf { low, mid, high }

Map<String, dynamic> restOf(Map<String, dynamic> j, Set<String> known) =>
    {for (final e in j.entries) if (!known.contains(e.key)) e.key: e.value};

num _num(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
String? _s(dynamic v) => v == null ? null : '$v';

/// (268) وسوم: من غير فراغات، من غير تكرار، وبحد أقصى 8.
List<String> _tags(dynamic v) {
  if (v is! List) return const [];
  final out = <String>[];
  for (final x in v) {
    final s = '$x'.trim();
    if (s.isEmpty || out.contains(s)) continue;
    out.add(s);
    if (out.length >= 8) break;
  }
  return out;
}

/// (268) الأجزاء: بنرمي أي جزء مبلغه صفر أو أقل.
List<TxPart> _parts(dynamic v) {
  if (v is! List) return const [];
  final out = <TxPart>[];
  for (final x in v) {
    if (x is! Map) continue;
    final p = TxPart.fromJson(Map<String, dynamic>.from(x));
    if (p.amt <= 0) continue;
    out.add(p);
  }
  return out;
}

/// (268) جزء من عملية مقسومة: بند ومبلغ. العملية الواحدة ممكن تتقسم على
/// بندين أو أكتر، والمجموع هو مبلغ العملية.
class TxPart {
  final String cat, note;
  final num amt;

  const TxPart({this.cat = '', required this.amt, this.note = ''});

  factory TxPart.fromJson(Map<String, dynamic> j) => TxPart(
        cat: '${j['cat'] ?? ''}',
        amt: _num(j['amt']),
        note: '${j['note'] ?? ''}',
      );

  Map<String, dynamic> toJson() => {
        if (cat.isNotEmpty) 'cat': cat,
        'amt': amt,
        if (note.isNotEmpty) 'note': note,
      };
}

/// معاملة. نفس شكل JSON بتاع نسخة HTML القديمة عشان نقدر نستورد النسخة الاحتياطية.
class Tx {
  final String id, type, cat, note, date;
  final num amt;
  final int t;
  final String? w, w2, ref, bill, goal;

  /// (271) عملة العملية وقت تسجيلها: فاضية = العملة الأساسية.
  final String cur;

  /// (271) قيمة العملية بالعملة الأساسية وقت التسجيل (المبلغ × سعر اليوم اللي
  /// اتسجلت فيه). null = العملية بالعملة الأساسية أصلًا أو مفيش سعر معروف.
  final num? amtBase;

  /// (271) المبلغ اللي بيتجمع في التقارير والأرصدة: القيمة الأساسية لو معروفة،
  /// وإلا المبلغ زي ما هو. عشان الإجماليات ما تجمعش دولار على جنيه بالغلط.
  num get base => amtBase ?? amt;

  /// (268) التاجر أو المحل. فاضي = مش محدد.
  final String payee;

  /// (268) وسوم حرة على العملية، من غير تكرار.
  final List<String> tags;

  /// (268) لو العملية مقسومة على أكتر من بند. فاضية = عملية عادية ببند واحد.
  final List<TxPart> parts;

  final Map<String, dynamic> extra;

  const Tx({
    required this.id,
    required this.type,
    this.cat = '',
    required this.amt,
    this.note = '',
    required this.date,
    this.t = 0,
    this.w,
    this.w2,
    this.ref,
    this.bill,
    this.goal,
    this.payee = '',
    this.tags = const [],
    this.parts = const [],
    this.cur = '',
    this.amtBase,
    this.extra = const {},
  });

  /// (268) البنود والمبالغ اللي العملية بتتحسب بيها في التقارير: الأجزاء لو
  /// موجودة، وإلا البند الواحد بالمبلغ كله.
  List<(String, num)> get splitCats => parts.isEmpty
      ? <(String, num)>[(cat, amt)]
      : [for (final x in parts) (x.cat, x.amt)];

  bool get isSplit => parts.length > 1;

  Tx copyWith({
    String? cat,
    num? amt,
    String? note,
    String? date,
    String? payee,
    List<String>? tags,
    List<TxPart>? parts,
  }) =>
      Tx(
        id: id,
        type: type,
        cat: cat ?? this.cat,
        amt: amt ?? this.amt,
        note: note ?? this.note,
        date: date ?? this.date,
        t: t,
        w: w,
        w2: w2,
        ref: ref,
        bill: bill,
        goal: goal,
        payee: payee ?? this.payee,
        tags: tags ?? this.tags,
        parts: parts ?? this.parts,
        // (271) لو المبلغ اتغير بإيده، القيمة الأساسية القديمة بقت غلط فبنشيلها
        cur: cur,
        amtBase: amt == null ? amtBase : null,
        extra: extra,
      );

  /// (283) نسخة بمحفظة تانية (أو من غير محفظة خالص): نقل عمليات محفظة
  /// بتتشال، والترحيل بيصلّح بيه المعرّفات القديمة.
  Tx withWallets(String? w, String? w2) => Tx(
        id: id,
        type: type,
        cat: cat,
        amt: amt,
        note: note,
        date: date,
        t: t,
        w: w,
        w2: w2,
        ref: ref,
        bill: bill,
        goal: goal,
        payee: payee,
        tags: tags,
        parts: parts,
        cur: cur,
        amtBase: amtBase,
        extra: extra,
      );

  static const _k = {
    'id', 'type', 'cat', 'amt', 'note', 'date', 't', 'w', 'w2', 'ref', 'bill',
    'goal', 'payee', 'tags', 'parts', 'cur', 'amtBase'
  };

  factory Tx.fromJson(Map<String, dynamic> j) => Tx(
        id: '${j['id']}',
        type: '${j['type'] ?? 'expense'}',
        cat: '${j['cat'] ?? ''}',
        amt: _num(j['amt']),
        note: '${j['note'] ?? ''}',
        date: '${j['date'] ?? ''}',
        t: _num(j['t']).toInt(),
        w: _s(j['w']),
        w2: _s(j['w2']),
        ref: _s(j['ref']),
        bill: _s(j['bill']),
        goal: _s(j['goal']),
        payee: '${j['payee'] ?? ''}'.trim(),
        tags: _tags(j['tags']),
        parts: _parts(j['parts']),
        cur: '${j['cur'] ?? ''}',
        amtBase: j['amtBase'] == null ? null : _num(j['amtBase']),
        extra: restOf(j, _k),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id,
        'type': type,
        'cat': cat,
        'amt': amt,
        'note': note,
        'date': date,
        't': t,
        if (w != null) 'w': w,
        if (w2 != null) 'w2': w2,
        if (ref != null) 'ref': ref,
        if (bill != null) 'bill': bill,
        if (goal != null) 'goal': goal,
        if (payee.isNotEmpty) 'payee': payee,
        if (tags.isNotEmpty) 'tags': tags,
        if (parts.isNotEmpty) 'parts': [for (final x in parts) x.toJson()],
        if (cur.isNotEmpty) 'cur': cur,
        if (amtBase != null) 'amtBase': amtBase,
      };
}

/// (505) نوعين بس بيتخزنوا «مستحق عليّا» موجب.
bool isOwedKind(String k) => k == 'loan' || k == 'liab';

class Wallet {
  final String id, name, ico;
  final num open;

  /// (271) عملة المحفظة. فاضية = العملة الأساسية اللي في الإعدادات (جنيه
  /// افتراضيًا)، فكل المحافظ القديمة بتفضل زي ما هي بالحرف.
  final String cur;
  final Map<String, dynamic> extra;

  const Wallet({
    required this.id,
    this.name = '',
    this.ico = '👛',
    this.open = 0,
    this.cur = '',
    this.extra = const {},
  });

  static const _k = {'id', 'name', 'ico', 'open', 'cur'};

  /// (505) القرض والالتزام بيتخزنوا رقم موجب «مستحق عليّا»: بيتخصموا من صافي
  /// الثروة، ومش بيتصرف منهم ولا بيتاخد منهم دخل. النوع بيتقرا من
  /// extra['kind'] — المحافظ القديمة مالهاش النوعين دول، فمفيش استنتاج.
  bool get isOwed => isOwedKind('${extra['kind'] ?? ''}');

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
        id: '${j['id']}',
        name: '${j['name'] ?? ''}',
        ico: '${j['ico'] ?? '👛'}',
        open: _num(j['open']),
        cur: '${j['cur'] ?? ''}',
        extra: restOf(j, _k),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id,
        'name': name,
        'ico': ico,
        'open': open,
        if (cur.isNotEmpty) 'cur': cur,
      };
}

class Settings {
  final String name, theme, lang, cur, accent;
  final int startDay;

  /// (286) أول يوم في الأسبوع: 1 = الاثنين … 7 = الأحد. الافتراضي السبت (6)
  /// في العربي زي تقويم آبل في مصر، والاثنين في الإنجليزي.
  final int weekStart;
  final num tithe;
  final Perf perf;
  final bool hide, done;
  final List<String>? accC;

  const Settings({
    this.name = '',
    this.theme = 'glass',
    this.lang = 'ar',
    this.cur = '',
    this.accent = 'blue',
    this.startDay = 1,
    this.weekStart = 6,
    this.tithe = 10,
    this.perf = Perf.high,
    this.hide = false,
    this.done = false,
    this.accC,
  });

  static const keys = {
    'name', 'theme', 'lang', 'cur', 'accent', 'startDay', 'weekStart', 'tithe',
    'perf', 'lite', 'hide', 'done', 'accC'
  };

  Settings copyWith({
    String? theme,
    String? lang,
    String? accent,
    Perf? perf,
    String? name,
    String? cur,
    int? startDay,
    int? weekStart,
    num? tithe,
    bool? hide,
    List<String>? accC,
  }) =>
      Settings(
        name: name ?? this.name,
        theme: theme ?? this.theme,
        lang: lang ?? this.lang,
        cur: cur ?? this.cur,
        accent: accent ?? this.accent,
        startDay: startDay ?? this.startDay,
        weekStart: weekStart ?? this.weekStart,
        tithe: tithe ?? this.tithe,
        perf: perf ?? this.perf,
        hide: hide ?? this.hide,
        done: done,
        accC: accC ?? this.accC,
      );

  factory Settings.fromJson(Map<String, dynamic> j) {
    final perf = Perf.values.firstWhere(
      (p) => p.name == j['perf'],
      orElse: () => j['lite'] == true ? Perf.low : Perf.high,
    );
    final c = j['accC'];
    // (286) اللغات الخمس التانية اتشالت من الاختيار: أي حد كان عليها بيرجع
    // إنجليزي بدل ما يقلب عربي فجأة.
    final rawLang = '${j['lang'] ?? 'ar'}';
    final lang = rawLang == 'ar' ? 'ar' : 'en';
    // (286) المفتاح الجديد: الملفات القديمة بتاخد افتراضي اللغة (السبت في
    // العربي زي ما كان، والاثنين في الإنجليزي).
    final ws = j['weekStart'] is num
        ? (j['weekStart'] as num).toInt().clamp(1, 7)
        : (lang == 'en' ? 1 : 6);
    return Settings(
      name: '${j['name'] ?? ''}',
      theme: '${j['theme'] ?? 'glass'}',
      lang: lang,
      cur: '${j['cur'] ?? ''}',
      accent: '${j['accent'] ?? 'blue'}',
      startDay: _num(j['startDay'] ?? 1).toInt(),
      weekStart: ws,
      tithe: _num(j['tithe'] ?? 10),
      perf: perf,
      hide: j['hide'] == true,
      done: j['done'] == true,
      accC: c is List && c.length == 2 ? [for (final x in c) '$x'] : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'theme': theme,
        'lang': lang,
        'cur': cur,
        'accent': accent,
        'startDay': startDay,
        'weekStart': weekStart,
        'tithe': tithe,
        'perf': perf.name,
        'lite': perf == Perf.low,
        'hide': hide,
        'done': done,
        if (accC != null) 'accC': accC,
      };
}

/// كل بيانات التطبيق. `rest` بيحفظ أي حاجة لسه ما اتعملتلهاش موديل
/// (ميزانيات، فواتير، أهداف...) عشان ما تضيعش.
class AppData {
  /// (268) رقم شكل الملف. 1 = قبل التاجر والوسوم والتقسيم، 2 = بعدهم،
  /// 3 = (283) المحافظ بقت مطابقة بالظبط: مفيش عملية بتتنسب لمحفظة مش بتاعتها،
  /// والعملية اللي محفظتها اتشالت بتتحفظ بمعرّف فاضي، وكمان مفتاح rest['cats']
  /// بيتزرع فاضي من دلوقتي عشان فئات المستخدم (19) ما تحتاجش ترحيل تاني.
  static const int schema = 3;

  final Settings settings;
  final List<Tx> tx;
  final List<Wallet> wallets;
  final Map<String, dynamic> rest;

  const AppData({
    required this.settings,
    required this.tx,
    required this.wallets,
    required this.rest,
  });

  factory AppData.empty() =>
      const AppData(settings: Settings(), tx: [], wallets: [], rest: {});

  AppData copyWith({
    Settings? settings,
    List<Tx>? tx,
    List<Wallet>? wallets,
    Map<String, dynamic>? rest,
  }) =>
      AppData(
        settings: settings ?? this.settings,
        tx: tx ?? this.tx,
        wallets: wallets ?? this.wallets,
        rest: rest ?? this.rest,
      );

  factory AppData.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(dynamic v, T Function(Map<String, dynamic>) f) => v is List
        ? [for (final m in v) if (m is Map) f(Map<String, dynamic>.from(m))]
        : <T>[];
    return AppData(
      settings: Settings.fromJson(j),
      tx: list(j['tx'], Tx.fromJson),
      wallets: list(j['wallets'], Wallet.fromJson),
      rest: restOf(j, {...Settings.keys, 'tx', 'wallets'}),
    ).upgraded();
  }

  /// (268) ترقية لمرة واحدة لكل الملفات القديمة والنسخ الاحتياطية: الملف
  /// القديم مالوش تاجر ولا وسوم ولا أجزاء، ودي بتتقري فاضية أصلًا فمفيش حاجة
  /// بتتمس. اللي بنعمله: نثبّت رقم النسخة، ونصلّح عملية مقسومة مجموعها مش
  /// مطابق لمبلغها (ممكن يحصل لو حد عدّل الملف بإيده).
  AppData upgraded() {
    final v = rest['schema'] is num ? (rest['schema'] as num).toInt() : 1;
    if (v >= schema) return this;
    final ids = {for (final w in wallets) w.id};
    // (283) العملية اللي محفظتها فاضية كانت بتتحسب على المحفظة الأولى قبل كده،
    // فبنتحولها لمعرّفها عشان رصيد حد ما ينطش بعد الترقية.
    final first = wallets.isEmpty ? null : wallets.first.id;
    final out = <Tx>[];
    for (var t in tx) {
      if (v < 2 && t.parts.length > 1) {
        final sum = t.parts.fold<num>(0, (a, x) => a + x.amt);
        if ((sum - t.amt).abs() > 0.009) t = t.copyWith(amt: sum);
      }
      if (v < 3) {
        String? fix(String? id) {
          if (id == null) return first;
          if (id.isEmpty) return '';
          return ids.contains(id) ? id : '';
        }

        final w = fix(t.w);
        final w2 = fix(t.w2);
        if (w != t.w || w2 != t.w2) t = t.withWallets(w, w2);
      }
      out.add(t);
    }
    final r = <String, dynamic>{...rest, 'schema': schema};
    // (19) البذرة: القايمة فاضية، والبحث بيرجع للفئات المدمجة لحد ما المستخدم
    // يضيف فئاته. كده إضافة الفئات بعدين مش محتاجة ترحيل تاني.
    if (r['cats'] is! List) r['cats'] = <dynamic>[];
    return AppData(settings: settings, tx: out, wallets: wallets, rest: r);
  }

  Map<String, dynamic> toJson() => {
        ...rest,
        ...settings.toJson(),
        'tx': [for (final t in tx) t.toJson()],
        'wallets': [for (final w in wallets) w.toJson()],
      };
}
