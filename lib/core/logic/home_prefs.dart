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
