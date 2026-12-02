import 'ios_list.dart';
import '../core/security/app_lock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/strings.dart';
import '../core/models/models.dart';
import '../core/notify/reminders.dart';
import '../core/sms/sms_inbox.dart';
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
import 'month_report_sheet.dart';
import 'tour_screen.dart';
import 'profiles_screen.dart';
import 'voice_memory_screen.dart';
import 'kit.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'sms_screen.dart';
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
    final smsPend = SmsInbox.pending(d).length;
    final mode = s.theme == 'auto' ? 'auto' : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final profName = ps.current.name.isEmpty ? t('prof_me') : ps.current.name;
    final langName = Tr.langs
        .firstWhere((l) => l.$1 == s.lang, orElse: () => ('en', 'English'))
        .$2;

    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 130),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
          child: Text(t('nav_settings'),
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: p.text)),
        ),
        IosGroup(rows: [
          IosProfileRow(
            name: s.name.isEmpty ? t('friend') : s.name,
            sub: t('set_sub'),
            onTap: () => push(const ProfileSettingsScreen()),
          ),
        ]),
        IosGroup(rows: [
          _ToggleRow(
            icon: CupertinoIcons.sun_max_fill,
            color: const Color(0xFFFF9500),
            label: t('tg_verdict'),
            value: d.rest['showVerdict'] != false,
            onChanged: (v) => ref.read(appProvider.notifier).setRest('showVerdict', v),
          ),
          _ToggleRow(
            icon: CupertinoIcons.chart_bar_fill,
            color: const Color(0xFF5856D6),
            label: t('tg_forecast'),
            value: d.rest['showForecast'] != false,
            onChanged: (v) => ref.read(appProvider.notifier).setRest('showForecast', v),
          ),
          _ToggleRow(
            icon: CupertinoIcons.creditcard_fill,
            color: const Color(0xFFFF3B30),
            label: t('tg_debts'),
            value: d.rest['showDebts'] != false,
            onChanged: (v) => ref.read(appProvider.notifier).setRest('showDebts', v),
          ),
          _ToggleRow(
            icon: CupertinoIcons.chart_bar_fill,
            color: const Color(0xFF34C759),
            label: t('mr_auto'),
            value: d.rest['monthRep'] != false,
            onChanged: (v) => ref.read(appProvider.notifier).setRest('monthRep', v),
          ),
          IosRow(
            icon: CupertinoIcons.chart_bar_fill,
            color: const Color(0xFF007AFF),
            label: t('mr_row'),
            value: '',
            onTap: () => openMonthReport(context),
          ),
        ]),
        IosGroup(rows: [
          IosRow(
            icon: CupertinoIcons.lock_fill,
            color: const Color(0xFF8E8E93),
            label: t('lock_row'),
            value: lockMode(d) == 'pin'
                ? t('lock_pin')
                : (lockMode(d) == 'bio' ? t('lock_bio') : t('lock_none')),
            onTap: () => push(const LockSettingsScreen()),
          ),
          IosRow(
            icon: CupertinoIcons.person_2_fill,
            color: const Color(0xFF007AFF),
            label: t('set_family'),
            value: profName,
            onTap: () => openProfiles(context),
          ),
          IosRow(
            icon: CupertinoIcons.creditcard_fill,
            color: const Color(0xFF34C759),
            label: t('set_salary'),
            value: salary.isEmpty ? '' : '${salary.first.day}',
            onTap: () => openSalary(context),
          ),
        ]),
        IosGroup(rows: [
          IosRow(
            icon: CupertinoIcons.cloud_fill,
            color: const Color(0xFF5AC8FA),
            label: t('bk_title'),
            value: last ?? t('bk_never'),
            valueColor: stale ? Sem.exp : null,
            onTap: () => openBackup(context),
          ),
          IosRow(
            icon: CupertinoIcons.chat_bubble_text_fill,
            color: const Color(0xFF34C759),
            label: t('sms_title'),
            value: smsPend == 0 ? '' : '$smsPend',
            onTap: () => openBankSms(context),
          ),
          IosRow(
            icon: CupertinoIcons.device_phone_portrait,
            color: const Color(0xFF5856D6),
            label: t('set_transfer'),
            onTap: () => openTransfer(context),
          ),
          IosRow(
            icon: CupertinoIcons.mic_fill,
            color: const Color(0xFFFF9500),
            label: t('set_voice'),
            value: vmCount == 0 ? '' : '$vmCount',
            onTap: () => openVoiceMemory(context),
          ),
        ]),
        IosGroup(rows: [
          IosRow(
            icon: CupertinoIcons.bell_fill,
            color: const Color(0xFFFF3B30),
            label: t('set_reminders'),
            value: rem.on ? t('set_on') : t('set_off'),
            onTap: () => openReminders(context),
          ),
          IosRow(
            icon: CupertinoIcons.paintbrush,
            color: const Color(0xFFAF52DE),
            label: t('theme'),
            value: t('mode_$mode'),
            onTap: () => push(const AppearanceScreen()),
          ),
          IosRow(
            icon: CupertinoIcons.globe,
            color: const Color(0xFF30B0C7),
            label: t('language'),
            value: langName,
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
                  for (final l in Tr.langs)
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        ref.read(appProvider.notifier).setLang(l.$1);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: s.lang == l.$1
                              ? a.acc[0].withValues(alpha: .14)
                              : p.inp,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: s.lang == l.$1 ? a.acc[0] : p.line),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(l.$2,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: p.text)),
                            ),
                            if (s.lang == l.$1)
                              Icon(CupertinoIcons.checkmark_alt,
                                  size: 18, color: a.acc[0]),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ]),
        IosGroup(rows: [
          IosRow(
            icon: CupertinoIcons.sparkles,
            color: const Color(0xFF5856D6),
            label: t('tour_title'),
            onTap: () => showTour(context),
          ),
          IosRow(
            icon: CupertinoIcons.question_circle_fill,
            color: const Color(0xFF8E8E93),
            label: t('set_help'),
            onTap: () => openHelp(context),
          ),
          IosRow(
            icon: CupertinoIcons.info_circle_fill,
            color: const Color(0xFF8E8E93),
            label: t('set_about'),
            onTap: () => openAbout(context),
          ),
        ]),
      ],
    );
  }
}

Widget _subHeader(BuildContext context, AppScope a, String title) => IosSubHeader(title: title);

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
    Widget section(String title, List<Widget> kids) => IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.mut)),
              const SizedBox(height: 10),
              ...kids,
            ],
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
        btn(CupertinoIcons.minus, -step),
        SizedBox(
          width: 52,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: a.acc[0])),
        ),
        btn(CupertinoIcons.add, step),
      ],
    );
  }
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
        onTap: () => chooseLock(context, ref, m),
        child: IosCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(i, color: on ? a.acc[0] : p.mut),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
              ),
              if (on) Icon(CupertinoIcons.checkmark_circle_fill, color: a.acc[0]),
            ],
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
            opt('none', CupertinoIcons.lock_open_fill, t('lock_none')),
            opt('pin', CupertinoIcons.number, t('lock_pin')),
            opt('bio', Icons.fingerprint_rounded, t('lock_bio')),
            if (cur == 'pin')
              GestureDetector(
                onTap: () async {
                  final n = ref.read(appProvider.notifier);
                  final pin = await askPin(context, t('lock_enter_pin'));
                  if (pin == null) return;
                  if (!checkPin(ref.read(appProvider), pin)) {
                    lockMsg(context, t('lock_wrong'));
                    return;
                  }
                  await setNewPin(context, n, t);
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: IosCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      Icon(CupertinoIcons.pencil, color: p.mut),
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

/// صف فيه مفتاح تشغيل/إطفاء على طريقة iOS
class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
          ),
          IosSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
