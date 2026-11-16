import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'backup_screen.dart';
import 'reminders_screen.dart';
import 'widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final s = ref.watch(appProvider.select((d) => d.settings));
    final n = ref.read(appProvider.notifier);

    Widget section(String title, List<Widget> kids) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15, color: p.mut)),
                const SizedBox(height: 10),
                ...kids,
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t('nav_settings'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
        ),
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
        section(t('set_backup'), [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openBackup(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.cloud_upload_rounded, color: a.acc[0], size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t('bk_title'),
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  ),
                  Icon(Icons.chevron_left_rounded, color: p.mut),
                ],
              ),
            ),
          ),
        ]),
        section(t('set_reminders'), [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openReminders(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.notifications_rounded, color: a.acc[0], size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t('set_reminders'),
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  ),
                  Icon(Icons.chevron_left_rounded, color: p.mut),
                ],
              ),
            ),
          ),
        ]),
        section(t('set_appearance'), [
          Seg<String>(
            value: s.theme,
            onChanged: n.setTheme,
            items: [
              for (final k in ['glass', 'glasslight', 'dark', 'light', 'auto'])
                (k, t('theme_$k')),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final k in kAccents.keys)
                GestureDetector(
                  onTap: () => n.setAccent(k),
                  child: Container(
                    width: 34,
                    height: 34,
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
          const SizedBox(height: 14),
          Seg<Perf>(
            value: s.perf,
            onChanged: n.setPerf,
            items: [for (final k in Perf.values) (k, t('perf_${k.name}'))],
          ),
          const SizedBox(height: 14),
          Seg<String>(
            value: s.lang,
            onChanged: n.setLang,
            items: const [('ar', 'العربية'), ('en', 'English')],
          ),
        ]),
      ],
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
