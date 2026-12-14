import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import 'store.dart';

class ProfileMeta {
  final String id, name;
  const ProfileMeta(this.id, this.name);
}

class ProfileState {
  final List<ProfileMeta> list;
  final String active;
  const ProfileState(this.list, this.active);

  ProfileMeta get current => list.firstWhere((p) => p.id == active, orElse: () => list.first);
}

class Profiles {
  static Future<File> _metaFile() async {
    final d = await getApplicationDocumentsDirectory();
    return File('${d.path}/profiles.json');
  }

  static const ProfileState defaults = ProfileState([ProfileMeta('p0', '')], 'p0');

  static Future<ProfileState> loadMeta() async {
    try {
      final f = await _metaFile();
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString());
        if (j is Map && j['list'] is List) {
          final list = [
            for (final e in j['list'] as List)
              if (e is Map) ProfileMeta('${e['id']}', '${e['name'] ?? ''}')
          ];
          if (list.isNotEmpty) {
            final a = '${j['active']}';
            return ProfileState(list, list.any((p) => p.id == a) ? a : list.first.id);
          }
        }
      }
    } catch (_) {}
    return defaults;
  }

  static Future<void> saveMeta(ProfileState s) async {
    try {
      final f = await _metaFile();
      await f.writeAsString(
          jsonEncode({
            'active': s.active,
            'list': [for (final p in s.list) {'id': p.id, 'name': p.name}],
          }),
          flush: true);
    } catch (e) {
      // (306) قايمة الحسابات جزء من بياناتك: فشل حفظها مايتاكلش في السكوت.
      if (storeHealth.value.ok) {
        storeHealth.value = StoreHealth(
            fault: StoreFault.saveFailed, detail: 'profiles.json: $e');
      }
    }
  }
}

final profilesProvider = StateNotifierProvider<ProfilesNotifier, ProfileState>(
  (ref) => ProfilesNotifier(ref, Profiles.defaults),
);

class ProfilesNotifier extends StateNotifier<ProfileState> {
  final Ref ref;
  ProfilesNotifier(this.ref, super.state);

  Future<void> _persist() => Profiles.saveMeta(state);

  /// بدّل لحساب تاني: بنحفظ الحالي الأول وبعدين نحمّل التاني
  Future<void> switchTo(String id) async {
    if (id == state.active) return;
    await Store.saveNow(ref.read(appProvider));
    Store.cancelPending();
    Store.activeId = id;
    final next = await Store.load();
    state = ProfileState(state.list, id);
    await _persist();
    ref.read(appProvider.notifier).replaceAll(next);
  }

  Future<void> add(String name) async {
    final id = 'p${DateTime.now().millisecondsSinceEpoch}';
    final cur = ref.read(appProvider);
    // حساب جديد فاضي بنفس إعدادات الشكل واللغة
    final seed = AppData(
      settings: cur.settings.copyWith(name: ''),
      tx: const [],
      wallets: const [],
      rest: const {},
    );
    await Store.writeProfile(id, seed);
    state = ProfileState([...state.list, ProfileMeta(id, name)], state.active);
    await _persist();
    await switchTo(id);
  }

  Future<void> rename(String id, String name) async {
    state = ProfileState([for (final p in state.list) p.id == id ? ProfileMeta(id, name) : p], state.active);
    await _persist();
  }

  Future<void> remove(String id) async {
    if (id == state.active || state.list.length <= 1) return;
    await Store.deleteProfile(id);
    state = ProfileState([for (final p in state.list) if (p.id != id) p], state.active);
    await _persist();
  }
}
