/// تخصيصات الرئيسية (بنفس مفاتيح النسخة القديمة: stk / heroPrefs).
class HomePrefs {
  final Map<String, dynamic> hid, sw, col, heroHide;
  final String heroCol;

  const HomePrefs(this.hid, this.sw, this.col, this.heroCol, this.heroHide);

  static Map<String, dynamic> _m(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  factory HomePrefs.from(Map<String, dynamic> rest) {
    final stk = _m(rest['stk']);
    final hero = _m(rest['heroPrefs']);
    return HomePrefs(_m(stk['hid']), _m(stk['sw']), _m(stk['col']),
        '${hero['col'] ?? ''}', _m(hero['hide']));
  }

  bool heroShows(String part) => heroHide[part] != true;
}

/// (246) ودجات الرئيسية الاختيارية: بانر رسائل البنك، سؤال اليوم، تنبيه الاشتراكات.
/// كلهم مقفولين افتراضيًا — الرئيسية تفضل زي الموك بالظبط لحد ما يفتحهم بنفسه.
class HomeWidgets {
  final bool sms, daily, subs;
  const HomeWidgets(this.sms, this.daily, this.subs);

  factory HomeWidgets.from(Map<String, dynamic> rest) {
    final v = rest['homeWidgets'];
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    return HomeWidgets(m['sms'] == true, m['daily'] == true, m['subs'] == true);
  }

  int get onCount => (sms ? 1 : 0) + (daily ? 1 : 0) + (subs ? 1 : 0);
}
