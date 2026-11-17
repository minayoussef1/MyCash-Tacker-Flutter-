import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/notify/reminders.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'backup_screen.dart';
import 'debts_screen.dart';
import 'kit.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'stack_menu.dart';
import 'wallets_screen.dart';
import 'widgets.dart';

/// الإعدادات: قايمة بكروت وصفوف بأيقونات (زي التطبيق القديم)
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final rem = RemPrefs.from(d.rest);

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
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: a.acc[0].withValues(alpha: .12),
                    ),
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
              label: t('set_accounts'),
              value: '${d.wallets.length}',
              onTap: () => push(const WalletsScreen())),
          ListRow(icon: 'goal', label: t('set_plan'), onTap: () => openPlan(context)),
          ListRow(icon: 'coin', label: t('set_debts'), onTap: () => openDebts(context)),
        ]),
        MenuGroup(rows: [
          ListRow(icon: 'cloud', label: t('bk_title'), onTap: () => openBackup(context)),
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
              value: t('theme_${s.theme}'),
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

/// المظهر: الثيم + لون التمييز + الأداء
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final s = ref.watch(appProvider.select((d) => d.settings));
    final n = ref.read(appProvider.notifier);
    Widget section(String title, Widget body) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: GlassCard(
            radius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.mut)),
                const SizedBox(height: 12),
                body,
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
              _subHeader(context, a, t('theme')),
              section(
                t('theme'),
                Seg<String>(
                  value: s.theme,
                  onChanged: n.setTheme,
                  items: [
                    for (final k in ['glass', 'glasslight', 'dark', 'light', 'auto']) (k, t('theme_$k')),
                  ],
                ),
              ),
              section(
                t('accent'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final k in kAccents.keys)
                      GestureDetector(
                        onTap: () => n.setAccent(k),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [
                              hexColor(kAccents[k]![0]),
                              hexColor(kAccents[k]![1]),
                            ]),
                            border: Border.all(
                              color: s.accent == k ? p.text : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              section(
                t('perf'),
                Seg<Perf>(
                  value: s.perf,
                  onChanged: n.setPerf,
                  items: [for (final k in Perf.values) (k, t('perf_${k.name}'))],
                ),
              ),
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
