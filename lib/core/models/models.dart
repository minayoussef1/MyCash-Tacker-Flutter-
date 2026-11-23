enum Perf { low, mid, high }

Map<String, dynamic> restOf(Map<String, dynamic> j, Set<String> known) =>
    {for (final e in j.entries) if (!known.contains(e.key)) e.key: e.value};

num _num(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
String? _s(dynamic v) => v == null ? null : '$v';

/// معاملة. نفس شكل JSON بتاع نسخة HTML القديمة عشان نقدر نستورد النسخة الاحتياطية.
class Tx {
  final String id, type, cat, note, date;
  final num amt;
  final int t;
  final String? w, w2, ref, bill, goal;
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
    this.extra = const {},
  });

  static const _k = {
    'id', 'type', 'cat', 'amt', 'note', 'date', 't', 'w', 'w2', 'ref', 'bill', 'goal'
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
      };
}

class Wallet {
  final String id, name, ico;
  final num open;
  final Map<String, dynamic> extra;

  const Wallet({
    required this.id,
    this.name = '',
    this.ico = '👛',
    this.open = 0,
    this.extra = const {},
  });

  static const _k = {'id', 'name', 'ico', 'open'};

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
        id: '${j['id']}',
        name: '${j['name'] ?? ''}',
        ico: '${j['ico'] ?? '👛'}',
        open: _num(j['open']),
        extra: restOf(j, _k),
      );

  Map<String, dynamic> toJson() =>
      {...extra, 'id': id, 'name': name, 'ico': ico, 'open': open};
}

class Settings {
  final String name, theme, lang, cur, accent;
  final int startDay;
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
    this.tithe = 10,
    this.perf = Perf.high,
    this.hide = false,
    this.done = false,
    this.accC,
  });

  static const keys = {
    'name', 'theme', 'lang', 'cur', 'accent', 'startDay', 'tithe',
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
    return Settings(
      name: '${j['name'] ?? ''}',
      theme: '${j['theme'] ?? 'glass'}',
      lang: j['lang'] == 'en' ? 'en' : 'ar',
      cur: '${j['cur'] ?? ''}',
      accent: '${j['accent'] ?? 'blue'}',
      startDay: _num(j['startDay'] ?? 1).toInt(),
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
    );
  }

  Map<String, dynamic> toJson() => {
        ...rest,
        ...settings.toJson(),
        'tx': [for (final t in tx) t.toJson()],
        'wallets': [for (final w in wallets) w.toJson()],
      };
}
