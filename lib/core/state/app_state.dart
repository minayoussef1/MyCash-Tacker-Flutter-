import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logic/plan_logic.dart';
import '../models/models.dart';
import '../util/format.dart';
import '../storage/store.dart';

final appProvider = StateNotifierProvider<AppNotifier, AppData>(
  (ref) => AppNotifier(AppData.empty()),
);

class AppNotifier extends StateNotifier<AppData> {
  AppNotifier(super.state);

  void _set(AppData d) {
    state = d;
    Store.saveSoon(d);
  }

  void setTheme(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(theme: v)));
  void setPerf(Perf v) =>
      _set(state.copyWith(settings: state.settings.copyWith(perf: v)));
  void setLang(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(lang: v)));
  void setAccent(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(accent: v)));

  void setHide(bool v) =>
      _set(state.copyWith(settings: state.settings.copyWith(hide: v)));
  void setName(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(name: v)));
  void setCur(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(cur: v)));
  void setStartDay(int v) => _set(state.copyWith(
      settings: state.settings.copyWith(startDay: v.clamp(1, 28).toInt())));
  void setTithe(num v) => _set(state.copyWith(
      settings: state.settings.copyWith(tithe: v.clamp(0, 100))));

  void setRest(String k, dynamic v) =>
      _set(state.copyWith(rest: {...state.rest, k: v}));
  void addTxs(List<Tx> l) => _set(state.copyWith(tx: [...state.tx, ...l]));

  // ---- الخطة: ميزانيات، فواتير، أهداف ----
  void setBudget(String cat, num? v) {
    final cur = state.rest['budgets'];
    final m = cur is Map ? Map<String, dynamic>.from(cur) : <String, dynamic>{};
    if (v == null || v <= 0) {
      m.remove(cat);
    } else {
      m[cat] = v;
    }
    setRest('budgets', m);
  }

  List<Map<String, dynamic>> _maps(String k) {
    final v = state.rest[k];
    return v is List
        ? [for (final e in v) if (e is Map) Map<String, dynamic>.from(e)]
        : <Map<String, dynamic>>[];
  }

  void addBill(Bill b) => setRest('bills', [..._maps('bills'), b.toJson()]);
  void delBill(String id) => setRest(
      'bills', [for (final m in _maps('bills')) if ('${m['id']}' != id) m]);

  void addGoal(Goal g) => setRest('goals', [..._maps('goals'), g.toJson()]);
  void updateGoal(String id, String name, num target) => setRest('goals', [
        for (final m in _maps('goals'))
          '${m['id']}' == id ? {...m, 'name': name, 'target': target} : m
      ]);

  /// مسح هدف: اللي اتدخّر بيرجع لرصيدك (عملية سحب)
  void delGoal(Goal g, num saved) {
    final now = DateTime.now();
    final goals = [for (final m in _maps('goals')) if ('${m['id']}' != g.id) m];
    final tx = saved > 0
        ? [
            ...state.tx,
            Tx(
              id: '${now.millisecondsSinceEpoch}',
              type: 'unsave',
              amt: saved,
              note: g.name,
              goal: g.id,
              date: isoDay(now),
              t: now.millisecondsSinceEpoch,
            ),
          ]
        : state.tx;
    _set(state.copyWith(tx: tx, rest: {...state.rest, 'goals': goals}));
  }

  void goalMove(Goal g, num amt, bool deposit) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}',
      type: deposit ? 'save' : 'unsave',
      amt: amt,
      note: g.name,
      goal: g.id,
      date: isoDay(now),
      t: now.millisecondsSinceEpoch,
    ));
  }

  void payBill(Bill b) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}',
      type: 'expense',
      cat: 'فواتير',
      amt: b.amt,
      note: b.name,
      bill: b.id,
      date: isoDay(now),
      t: now.millisecondsSinceEpoch,
    ));
  }

  // ---- محافظ ----
  void addWallet(Wallet w) => _set(state.copyWith(wallets: [...state.wallets, w]));
  void updateWallet(Wallet w) => _set(state.copyWith(
      wallets: [for (final x in state.wallets) x.id == w.id ? w : x]));
  void deleteWallet(String id) => _set(state.copyWith(
      wallets: [for (final x in state.wallets) if (x.id != id) x]));

  // ---- تخصيص الرئيسية (محفوظ في rest بنفس شكل النسخة القديمة) ----
  void _putRest(String k, dynamic v) =>
      _set(state.copyWith(rest: {...state.rest, k: v}));

  Map<String, dynamic> _stk() {
    final v = state.rest['stk'];
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    for (final k in ['hid', 'sw', 'col']) {
      final x = m[k];
      m[k] = x is Map ? Map<String, dynamic>.from(x) : <String, dynamic>{};
    }
    return m;
  }

  void stkHide(int sid, String key) {
    final m = _stk();
    (m['hid'] as Map)['$sid:$key'] = 1;
    _putRest('stk', m);
  }

  void stkHideMany(int sid, Iterable<String> keys) {
    final m = _stk();
    for (final k in keys) {
      (m['hid'] as Map)['$sid:$k'] = 1;
    }
    _putRest('stk', m);
  }

  void stkSetColor(int sid, String key, String? css) {
    final m = _stk();
    if (css == null || css.isEmpty) {
      (m['col'] as Map).remove('$sid:$key');
    } else {
      (m['col'] as Map)['$sid:$key'] = css;
    }
    _putRest('stk', m);
  }

  void stkSwap(int sid, int idx, String key) {
    final m = _stk();
    (m['sw'] as Map)['$sid:$idx'] = key;
    _putRest('stk', m);
  }

  void stkReset() => _putRest('stk', {'hid': {}, 'sw': {}});

  Map<String, dynamic> _hero() {
    final v = state.rest['heroPrefs'];
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    final h = m['hide'];
    m['hide'] = h is Map ? Map<String, dynamic>.from(h) : <String, dynamic>{};
    m['col'] = '${m['col'] ?? ''}';
    return m;
  }

  void heroSetCol(String css) {
    final m = _hero();
    m['col'] = css;
    _putRest('heroPrefs', m);
  }

  void heroToggle(String part) {
    final m = _hero();
    final h = m['hide'] as Map;
    h[part] = h[part] == true ? false : true;
    _putRest('heroPrefs', m);
  }

  void heroReset() => _putRest('heroPrefs', {'col': '', 'hide': {}});

  void addTx(Tx t) => _set(state.copyWith(tx: [...state.tx, t]));
  void deleteTx(String id) =>
      _set(state.copyWith(tx: [for (final t in state.tx) if (t.id != id) t]));

  // أدوات اختبار المرحلة 0 (هتتشال بعدين)
  void addTestTx() {
    final now = DateTime.now();
    final t = Tx(
      id: 'test${now.millisecondsSinceEpoch}',
      type: 'expense',
      cat: 'أكل',
      amt: 50,
      note: 'test',
      date: now.toIso8601String().substring(0, 10),
      t: now.millisecondsSinceEpoch,
    );
    _set(state.copyWith(tx: [...state.tx, t]));
  }

  void clearTestTx() => _set(state.copyWith(
      tx: [for (final t in state.tx) if (!t.id.startsWith('test')) t]));
}
