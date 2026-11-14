import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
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

  void setName(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(name: v)));
  void setCur(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(cur: v)));
  void setStartDay(int v) => _set(state.copyWith(
      settings: state.settings.copyWith(startDay: v.clamp(1, 28).toInt())));
  void setTithe(num v) => _set(state.copyWith(
      settings: state.settings.copyWith(tithe: v.clamp(0, 100))));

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
