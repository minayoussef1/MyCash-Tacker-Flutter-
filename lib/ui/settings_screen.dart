import '../core/security/app_lock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/notify/reminders.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/logic/commit_logic.dart';
import '../core/storage/profiles.dart';
import 'about_screen.dart';
import 'appearance_screens.dart';
import 'backup_screen.dart';
import 'debts_screen.dart';
import 'help_screen.dart';
import 'profiles_screen.dart';
import 'voice_memory_screen.dart';
import 'kit.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'salary_screen.dart';
import 'stack_menu.dart';
import 'wallets_screen.dart';
import 'widgets.dart';

/// الإعدادات: نفس صفوف التطبيق القديم بالترتيب
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final ps = ref.watch(profilesProvider);
    final s = d.settings;
    final rem = RemPrefs.from(d.rest);
    final salary = CommitData.from(d.rest).recs.where((r) => r.id == 'salary').toList();
    final last = d.rest['lastBackup'] is String ? d.rest['lastBackup'] as String : null;
    final lastDt = last == null ? null : DateTime.tryParse(last);
    final stale = d.tx.isNotEmpty && (lastDt == null || DateTime.now().difference(lastDt).inDays > 14);
    final vmCount = (d.rest['vlearn'] is Map ? (d.rest['vlearn'] as Map).length : 0) +
        (d.rest['vlearnW'] is Map ? (d.rest['vlearnW'] as Map).length : 0);
    final mode = s.theme == 'auto' ? 'auto' : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final profName = ps.current.name.isEmpty ? t('prof_me') : ps.current.name;

    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 130),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
          child: Text(t('nav_settings'),
              style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: p.text)),
        ),
        GestureDetector(
          onTap: () => push(const LockSettingsScreen()),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 17),
            child: GlassCard(
              radius: 25,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.lock_rounded, color: a.acc[0]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t('lock_row'),
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text)),
                  ),
                  Text(
                    lockMode(d) == 'pin' ? t('lock_pin') : (lockMode(d) == 'bio' ? t('lock_bio') : t('lock_none')),
                    style: TextStyle(color: p.mut),
                  ),
                ],
              ),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => push(const ProfileSettingsScreen()),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 17),
            child: GlassCard(
              radius: 25,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: a.acc[0].withValues(alpha: .12)),
                    child: AppIcon('person', size: 30, color: a.acc[0]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name.isEmpty ? t('friend') : s.name,
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                        const SizedBox(height: 2),
                        Text(t('set_sub'), style: TextStyle(fontSize: 14, color: p.mut)),
                      ],
                    ),
                  ),
                  chev(context),
                ],
              ),
            ),
          ),
        ),
        MenuGroup(rows: [
          ListRow(
              icon: 'wallet',
              label: t('set_salary'),
              value: salary.isEmpty ? '' : '${salary.first.day}',
              onTap: () => openSalary(context)),
          ListRow(
              icon: 'person',
              label: t('set_family'),
              value: profName,
              onTap: () => openProfiles(context)),
        ]),
        MenuGroup(rows: [
          ListRow(
              icon: 'cloud',
              label: t('bk_title'),
              value: last ?? t('bk_never'),
              valueColor: stale ? Sem.exp : null,
              onTap: () => openBackup(context)),
          ListRow(icon: 'devices', label: t('set_transfer'), onTap: () => openTransfer(context)),
          ListRow(
              icon: 'mic',
              label: t('set_voice'),
              value: vmCount == 0 ? '' : '$vmCount',
              onTap: () => openVoiceMemory(context)),
        ]),
        MenuGroup(rows: [
          ListRow(
              icon: 'bell',
              label: t('set_reminders'),
              value: rem.on ? t('set_on') : t('set_off'),
              onTap: () => openReminders(context)),
          ListRow(
              icon: 'palette',
              label: t('theme'),
              value: t('mode_$mode'),
              onTap: () => push(const AppearanceScreen())),
          ListRow(
            icon: 'globe',
            label: t('language'),
            value: s.lang == 'en' ? 'English' : 'العربية',
            onTap: () => showAppSheet(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Text(t('language'),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                  const SizedBox(height: 14),
                  Seg2<String>(
                    value: s.lang,
                    onChanged: (v) {
                      Navigator.pop(context);
                      ref.read(appProvider.notifier).setLang(v);
                    },
                    items: const [('ar', 'العربية'), ('en', 'English')],
                  ),
                ],
              ),
            ),
          ),
        ]),
        MenuGroup(rows: [
          ListRow(icon: 'help', label: t('set_help'), onTap: () => openHelp(context)),
          ListRow(icon: 'info', label: t('set_about'), onTap: () => openAbout(context)),
        ]),
      ],
    );
  }
}

Widget _subHeader(BuildContext context, AppScope a, String title) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: a.pal.text)),
          Expanded(
            child: Center(
              child: Text(title,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: a.pal.text)),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );

/// الملف الشخصي والشهر المالي
class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final s = ref.watch(appProvider.select((d) => d.settings));
    final n = ref.read(appProvider.notifier);
    Widget section(String title, List<Widget> kids) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: GlassCard(
            radius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.mut)),
                const SizedBox(height: 10),
                ...kids,
              ],
            ),
          ),
        );
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _subHeader(context, a, t('set_profile')),
              section(t('set_profile'), [
                _Field(label: t('set_name'), value: s.name, onSave: n.setName),
                const SizedBox(height: 10),
                _Field(label: t('set_cur'), value: s.cur, onSave: n.setCur),
              ]),
              section(t('set_month'), [
                _Stepper(
                  label: t('set_startday'),
                  value: s.startDay,
                  onChanged: (v) => n.setStartDay(v),
                  min: 1,
                  max: 28,
                  step: 1,
                ),
                const SizedBox(height: 10),
                _Stepper(
                  label: t('set_tithe'),
                  value: s.tithe.toInt(),
                  onChanged: (v) => n.setTithe(v),
                  min: 0,
                  max: 100,
                  step: 5,
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// حقل نص بيحفظ لما تدوس Enter أو تخرج منه.
class _Field extends StatefulWidget {
  final String label, value;
  final ValueChanged<String> onSave;
  const _Field({required this.label, required this.value, required this.onSave});

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final TextEditingController _c = TextEditingController(text: widget.value);
  final FocusNode _f = FocusNode();

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (!_f.hasFocus) widget.onSave(_c.text.trim());
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return TextField(
      controller: _c,
      focusNode: _f,
      style: TextStyle(color: p.text),
      onSubmitted: (v) => widget.onSave(v.trim()),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: TextStyle(color: p.mut),
        filled: true,
        fillColor: p.inp,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final int value, min, max, step;
  final ValueChanged<int> onChanged;
  const _Stepper({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.step,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    Widget btn(IconData i, int d) => GestureDetector(
          onTap: () => onChanged((value + d).clamp(min, max).toInt()),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line),
            ),
            child: Icon(i, size: 20, color: p.text),
          ),
        );
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
        ),
        btn(Icons.remove_rounded, -step),
        SizedBox(
          width: 52,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: a.acc[0])),
        ),
        btn(Icons.add_rounded, step),
      ],
    );
  }
}

void _lockMsg(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

/// إعداد PIN جديد (مرتين). بيرجع true لو اتحفظ.
Future<bool> _setNewPin(BuildContext c, AppNotifier n, String Function(String) t) async {
  final p1 = await askPin(c, t('lock_new_pin'));
  if (p1 == null) return false;
  final p2 = await askPin(c, t('lock_repeat_pin'));
  if (p2 == null) return false;
  if (p1 != p2) {
    _lockMsg(c, t('lock_mismatch'));
    return false;
  }
  savePin(n, p1);
  n.setRest('lockMode', 'pin');
  return true;
}

Future<void> _chooseLock(BuildContext context, WidgetRef ref, String m) async {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  final cur = lockMode(ref.read(appProvider));
  if (m == cur) return;

  // أي تغيير من PIN لازم يتأكد بالـ PIN الأول
  if (cur == 'pin') {
    final pin = await askPin(context, t('lock_enter_pin'));
    if (pin == null) return;
    if (!checkPin(ref.read(appProvider), pin)) {
      _lockMsg(context, t('lock_wrong'));
      return;
    }
  }
  // إلغاء القفل من البصمة لازم بصمة الأول
  if (cur == 'bio' && m == 'none') {
    final e = await bioAuth(t('lock_bio_reason'));
    if (e != null) {
      _lockMsg(context, '${t('lock_bio_fail')} ($e)');
      return;
    }
  }

  if (m == 'none') {
    n.setRest('lockMode', 'none');
    n.setRest('pinH', null);
    n.setRest('pinS', null);
    return;
  }
  if (m == 'bio') {
    if (!await bioSupported()) {
      _lockMsg(context, t('lock_bio_unsupported'));
      return;
    }
    final e = await bioAuth(t('lock_bio_reason'));
    if (e != null) {
      _lockMsg(context, '${t('lock_bio_fail')} ($e)');
      return;
    }
    n.setRest('pinH', null);
    n.setRest('pinS', null);
    n.setRest('lockMode', 'bio');
    return;
  }
  await _setNewPin(context, n, t);
}

class LockSettingsScreen extends ConsumerWidget {
  const LockSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = lockMode(ref.watch(appProvider));

    Widget opt(String m, IconData i, String label) {
      final on = cur == m;
      return GestureDetector(
        onTap: () => _chooseLock(context, ref, m),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            radius: 25,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(i, color: on ? a.acc[0] : p.mut),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
                ),
                if (on) Icon(Icons.check_circle_rounded, color: a.acc[0]),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
          children: [
            _subHeader(context, a, t('lock_row')),
            opt('none', Icons.lock_open_rounded, t('lock_none')),
            opt('pin', Icons.pin_rounded, t('lock_pin')),
            opt('bio', Icons.fingerprint_rounded, t('lock_bio')),
            if (cur == 'pin')
              GestureDetector(
                onTap: () async {
                  final n = ref.read(appProvider.notifier);
                  final pin = await askPin(context, t('lock_enter_pin'));
                  if (pin == null) return;
                  if (!checkPin(ref.read(appProvider), pin)) {
                    _lockMsg(context, t('lock_wrong'));
                    return;
                  }
                  await _setNewPin(context, n, t);
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: GlassCard(
                    radius: 25,
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      Icon(Icons.edit_rounded, color: p.mut),
                      const SizedBox(width: 12),
                      Text(t('lock_change_pin'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
