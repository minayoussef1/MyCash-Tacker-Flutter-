import 'ios_list.dart';
import '../core/security/app_lock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/names.dart';
import '../core/i18n/strings.dart';
import '../core/util/format.dart';
import '../core/util/build_info.dart';
import '../core/models/models.dart';
import '../core/notify/reminders.dart';
import '../core/notif/notif_sources.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/logic/commit_logic.dart';
import '../core/logic/daily_questions.dart';
import '../core/models/cats.dart';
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
import 'ios_feedback.dart';
import 'plan_screen.dart';
import 'profile_screen.dart';
import 'reminders_screen.dart';
import 'crash_log_screen.dart';
import 'notif_apps_screen.dart';
import 'sms_screen.dart';
import 'salary_screen.dart';
import 'stack_menu.dart';
import 'wallets_screen.dart';
import 'widgets.dart';

/// الإعدادات: شاشة واحدة على طريقة iOS - الصفوف بنفس مقاسات صفوف التقارير (IosRow)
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
    final notifApps = NotifSources.known(d).length;
    final profName = ps.current.name.isEmpty ? t('prof_me') : ps.current.name;
    final now = DateTime.now();
    final lastLabel = last == null
        ? t('bk_never')
        : (last == isoDay(now)
            ? t('today')
            : (last == isoDay(now.subtract(const Duration(days: 1))) ? t('yesterday') : last));

    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    return LargeTitlePage(
      title: t('nav_settings'),
      body: ListView(
      padding: EdgeInsets.fromLTRB(14, 8, 14, dockBottomPad(context)),
      children: [
        IosGroup(rows: [
          _CProfile(
            name: s.name.isEmpty ? t('friend') : s.name,
            onTap: () => push(const ProfileSettingsScreen()),
          ),
        ]),
        IosGroup(rows: [
          SettingsRow(
            icon: CupertinoIcons.house_fill,
            color: const Color(0xFF007AFF),
            label: t('nav_home'),
            sub: t('set_home_sub'),
            onTap: () => push(const _HomePrefsScreen()),
          ),
        ]),
        IosGroup(rows: [
          SettingsRow(
            icon: CupertinoIcons.lock_fill,
            color: const Color(0xFF8E8E93),
            label: t('lock_row'),
            value: lockMode(d) == 'pin'
                ? t('lock_pin')
                : (lockMode(d) == 'bio' ? t('lock_bio') : t('lock_none')),
            onTap: () => push(const LockSettingsScreen()),
          ),
          SettingsRow(
            icon: CupertinoIcons.person_2_fill,
            color: const Color(0xFF007AFF),
            label: t('set_family'),
            value: profName,
            onTap: () => openProfiles(context),
          ),
          SettingsRow(
            icon: CupertinoIcons.creditcard_fill,
            color: const Color(0xFF34C759),
            label: t('set_salary'),
            value: salary.isEmpty
                ? ''
                : (salary.first.extra['freq'] == 'w' || salary.first.extra['freq'] == 'b')
                    ? wdNames(a.tr.lang, short: true)[salary.first.day.clamp(1, 7).toInt() - 1]
                    : d2a(salary.first.day),
            onTap: () => openSalary(context),
          ),
        ]),
        IosGroup(rows: [
          SettingsRow(
            icon: CupertinoIcons.cloud_fill,
            color: const Color(0xFF5AC8FA),
            label: t('bk_title'),
            value: lastLabel,
            valueColor: stale ? Sem.exp : null,
            onTap: () => openBackup(context),
          ),
          SettingsRow(
            icon: CupertinoIcons.chat_bubble_text_fill,
            color: const Color(0xFF34C759),
            label: t('sms_title'),
            value: smsPend == 0 ? '' : d2a(smsPend),
            onTap: () => openBankSms(context),
          ),
          SettingsRow(
            icon: CupertinoIcons.bell_fill,
            color: const Color(0xFF5AC8FA),
            label: t('notif_apps_title'),
            value: notifApps == 0 ? '' : d2a(notifApps),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const NotifAppsScreen())),
          ),
          SettingsRow(
            icon: CupertinoIcons.exclamationmark_bubble_fill,
            color: const Color(0xFF8E8E93),
            label: t('log_title'),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CrashLogScreen())),
          ),
          SettingsRow(
            icon: CupertinoIcons.device_phone_portrait,
            color: const Color(0xFF5856D6),
            label: t('set_transfer'),
            onTap: () => openTransfer(context),
          ),
          SettingsRow(
            icon: CupertinoIcons.mic_fill,
            color: const Color(0xFFFF9500),
            label: t('set_voice'),
            value: vmCount == 0 ? '' : d2a(vmCount),
            onTap: () => openVoiceMemory(context),
          ),
        ]),
        IosGroup(rows: [
          SettingsRow(
            icon: CupertinoIcons.bell_fill,
            color: const Color(0xFFFF3B30),
            label: t('set_reminders'),
            value: rem.on ? t('set_on') : t('set_off'),
            onTap: () => openReminders(context),
          ),
          SettingsRow(
            icon: CupertinoIcons.paintbrush,
            color: const Color(0xFFAF52DE),
            label: t('set_look'),
            onTap: () => push(const _LookScreen()),
          ),
        ]),
        IosGroup(rows: [
          SettingsRow(
            icon: CupertinoIcons.info_circle_fill,
            color: const Color(0xFF8E8E93),
            label: t('set_about'),
            onTap: () => push(const _AboutHubScreen()),
          ),
        ]),
      ],
    ),
    );
  }
}

Widget _subHeader(BuildContext context, AppScope a, String title) => IosSubHeader(title: title);

class LockSettingsScreen extends ConsumerWidget {
  const LockSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = lockMode(ref.watch(appProvider));
    final delay = lockDelaySec(ref.watch(appProvider));

    // (269) صف مدة القفل التلقائي
    Widget dly(int secs, String label) {
      final on = delay == secs;
      return PressHighlight(
        onTap: () => ref.read(appProvider.notifier).setRest('lockDelay', secs),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
              ),
              if (on) Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
            ],
          ),
        ),
      );
    }

    Widget opt(String m, IconData i, Color c, String label) {
      final on = cur == m;
      return PressHighlight(
        onTap: () => chooseLock(context, ref, m),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(7)),
                child: Icon(i, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
              ),
              if (on) Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
            ],
          ),
        ),
      );
    }

    Widget act(String label, VoidCallback onTap) => PressHighlight(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: a.acc[0])),
              ),
            ]),
          ),
        );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LargeTitlePage(
            title: t('lock_row'),
            leading: const IosBackButton(),
            body: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 40),
            children: [
              IosGroup(rows: [
                opt('none', CupertinoIcons.lock_open_fill, const Color(0xFF8E8E93), t('lock_none')),
                opt('pin', CupertinoIcons.number, const Color(0xFF007AFF), t('lock_pin')),
                opt('bio', Icons.fingerprint_rounded, const Color(0xFF34C759), t('lock_bio')),
              ]),
              if (cur != 'none') ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  child: Text(t('lock_auto'),
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: p.mut)),
                ),
                IosGroup(rows: [
                  dly(0, t('lock_auto_now')),
                  dly(30, t('lock_auto_30')),
                  dly(60, t('lock_auto_1m')),
                  dly(300, t('lock_auto_5m')),
                  dly(-1, t('lock_auto_off')),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Text(t('lock_secure'),
                      style: TextStyle(fontSize: 13, height: 1.5, color: p.mut)),
                ),
              ],
              if (cur == 'pin') ...[
                IosGroup(dividerIndent: 16, rows: [
                  act(t('lock_change_pin'), () async {
                    final n = ref.read(appProvider.notifier);
                    final pin = await askPin(context, t('lock_enter_pin'),
                        length: pinLength(ref.read(appProvider)));
                    if (pin == null) return;
                    if (!checkPin(ref.read(appProvider), pin)) {
                      lockMsg(context, t('lock_wrong'));
                      return;
                    }
                    await setNewPin(context, n, t);
                  }),
                  act(t('lock_turn_off'), () => chooseLock(context, ref, 'none')),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Text(t('lock_foot'),
                      style: TextStyle(fontSize: 13, height: 1.5, color: p.mut)),
                ),
              ],
            ],
          ),
          ),
        ),
      ),
    );
  }
}


/// صف إعدادات بنفس مقاسات IosRow بالظبط (30/17/16/سهم 18). لو مفيش سطر وصفي
/// بيستخدم IosRow نفسه مباشرة عشان يطابق صفوف التقارير بكسل لبكسل.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String sub;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;
  const SettingsRow({
    required this.icon,
    required this.color,
    required this.label,
    this.sub = '',
    this.value = '',
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (sub.isEmpty) {
      return IosRow(
          icon: icon, color: color, label: label, value: value, valueColor: valueColor, onTap: onTap);
    }
    // الصف الوحيد اللي ليه سطر وصفي: نفس مقاسات IosRow بالظبط + السطر التاني
    final p = AppScope.of(context).pal;
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
                  const SizedBox(height: 1),
                  Text(sub, style: TextStyle(fontSize: 12, color: p.mut)),
                ],
              ),
            ),
            if (value.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, color: valueColor ?? p.mut)),
              ),
              const SizedBox(width: 6),
            ],
            if (onTap != null) chev(context, size: 18),
          ],
        ),
      ),
    );
  }
}

/// سويتش بنفس مقاسات IosRow بالظبط (30/17) مع IosSwitch 51×31
class _CToggle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _CToggle({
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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

/// صف البروفايل المضغوط (من غير السطر الوصفي عشان الارتفاع)
class _CProfile extends StatelessWidget {
  final String name;
  final VoidCallback onTap;
  const _CProfile({required this.name, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: a.acc[0].withValues(alpha: .14),
              ),
              child: AppIcon('person', size: 20, color: a.acc[0]),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(name,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
            ),
            chev(context, size: 16),
          ],
        ),
      ),
    );
  }
}

/// الرئيسية: التنبيهات والتقارير الشهرية - نفس الصفوف بنفس السلوك، اتنقلت هنا بس
class _HomePrefsScreen extends ConsumerWidget {
  const _HomePrefsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _subHeader(context, a, t('nav_home')),
              IosGroup(rows: [
                _CToggle(
                  icon: CupertinoIcons.sun_max_fill,
                  color: const Color(0xFFFF9500),
                  label: t('tg_verdict'),
                  value: d.rest['showVerdict'] != false,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('showVerdict', v),
                ),
                _CToggle(
                  icon: CupertinoIcons.chart_bar_fill,
                  color: const Color(0xFF5856D6),
                  label: t('tg_forecast'),
                  value: d.rest['showForecast'] != false,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('showForecast', v),
                ),
                _CToggle(
                  icon: CupertinoIcons.creditcard_fill,
                  color: const Color(0xFFFF3B30),
                  label: t('tg_debts'),
                  value: d.rest['showDebts'] != false,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('showDebts', v),
                ),
                _CToggle(
                  icon: CupertinoIcons.chart_bar_fill,
                  color: const Color(0xFF34C759),
                  label: t('mr_auto'),
                  value: d.rest['monthRep'] != false,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('monthRep', v),
                ),
                SettingsRow(
                  icon: CupertinoIcons.chart_bar_fill,
                  color: const Color(0xFF007AFF),
                  label: t('mr_row'),
                  onTap: () => openMonthReport(context),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// المظهر واللغة: اتنقلوا لصفحة فرعية عشان الشاشة الرئيسية تفضى
class _LookScreen extends ConsumerWidget {
  const _LookScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final mode = s.theme == 'auto' ? 'auto' : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final langName = Tr.langs
        .firstWhere((l) => l.$1 == s.lang, orElse: () => ('en', 'English'))
        .$2;

    double sc(String k, double lo, double hi) =>
        (double.tryParse('${d.rest[k] ?? ''}') ?? 1.0).clamp(lo, hi).toDouble();
    final fontScale = sc('fontScale', 0.85, 1.40);
    final uiZoom = sc('uiZoom', 0.85, 1.15);
    void setScale(String k, double v) =>
        ref.read(appProvider.notifier).setRest(k, v.toStringAsFixed(2));

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _subHeader(context, a, t('set_look')),
              IosGroup(rows: [
                SettingsRow(
                  icon: CupertinoIcons.paintbrush,
                  color: const Color(0xFFAF52DE),
                  label: t('theme'),
                  value: t('mode_$mode'),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const AppearanceScreen())),
                ),
                SettingsRow(
                  icon: CupertinoIcons.globe,
                  color: const Color(0xFF30B0C7),
                  label: t('language'),
                  value: langName,
                  onTap: () => _pickLang(context, ref),
                ),
              ]),
              IosGroup(rows: [
                _ScaleRow(
                  icon: CupertinoIcons.textformat_size,
                  color: const Color(0xFF007AFF),
                  label: t('look_font_scale'),
                  value: fontScale,
                  min: 0.85,
                  max: 1.40,
                  onChanged: (v) => setScale('fontScale', v),
                ),
                _ScaleRow(
                  icon: CupertinoIcons.arrow_down_right_arrow_up_left,
                  color: const Color(0xFF34C759),
                  label: t('look_ui_zoom'),
                  value: uiZoom,
                  min: 0.85,
                  max: 1.15,
                  onChanged: (v) => setScale('uiZoom', v),
                ),
                // (237) قوة التمويه اتنقلت لشاشة المظهر تحت مفتاح «التمويه»:
                // هنا بقى صفوف الحجم بس، والريسِت لسه بيرجّع التمويه ١٠٠٪.
                SettingsRow(
                  icon: CupertinoIcons.arrow_counterclockwise,
                  color: const Color(0xFF8E8E93),
                  label: d2a(t('look_reset')),
                  onTap: () {
                    setScale('fontScale', 1.0);
                    setScale('uiZoom', 1.0);
                    setScale('blurScale', 1.0); // (185) التمويه برضه يرجع ١٠٠٪
                  },
                ),
              ]),
              IosGroup(rows: [
                _StackPicker(
                  open: d.rest['stackOpen'] == true,
                  onPick: (v) => ref.read(appProvider.notifier).setRest('stackOpen', v),
                ),
              ]),
              // كارت شكل الأرقام للعربي بس (171) — باقي اللغات أرقامهم غربية دايمًا
              if (d.settings.lang == 'ar')
                IosGroup(rows: [
                  _DigitsPicker(
                    value: d.rest['digits'] == 'arabic' ? 'arabic' : 'western',
                    onPick: (v) => ref.read(appProvider.notifier).setRest('digits', v),
                  ),
                ]),
              IosGroup(rows: [
                _CToggle(
                  icon: CupertinoIcons.bolt_slash_fill,
                  color: const Color(0xFFFF9500),
                  label: t('perf_no_anim'),
                  value: d.rest['noAnim'] == true,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('noAnim', v),
                ),
                // (218) مفتاح «زجاج الدوك» انتقل لشاشة المظهر.
                // (229) ومفتاح «التمويه» راح معاه.
                // (237) وقوة التمويه (blurScale) نزلت معاهم برضه: الكارت ده
                // بقى صفوف الحجم + الريسِت، والزجاج والتمويه وقوتهم كلهم في
                // جروب واحد في أول شاشة المظهر.
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// اختيار شكل الكومات: متراكبة (زي الأول) أو مفتوحة دايمًا كقايمة عادية
class _StackPicker extends StatelessWidget {
  final bool open;
  final ValueChanged<bool> onPick;
  const _StackPicker({required this.open, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    Widget bar(double w, Color c) => Container(
          height: 5,
          width: w,
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
        );
    Widget mini(bool stack) {
      Widget row() => Container(
            height: 22,
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: p.line),
            ),
            child: Row(children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: a.acc[0].withValues(alpha: .25),
                    borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 6),
              bar(50, p.text.withValues(alpha: .7)),
            ]),
          );
      if (!stack) {
        return Column(children: [row(), row(), row(), row()]);
      }
      return Column(children: [
        row(),
        Container(
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: p.line,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(7)),
          ),
        ),
        const SizedBox(height: 4),
        Text(t('n_more').replaceFirst('{n}', d2a(4)),
            style: TextStyle(fontSize: 10, color: p.mut)),
      ]);
    }

    Widget opt(bool o, String label) {
      final sel = open == o;
      return Expanded(
        child: GestureDetector(
          onTap: () => onPick(o),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            decoration: BoxDecoration(
              color: sel ? a.acc[0].withValues(alpha: .12) : p.inp,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? a.acc[0] : p.line, width: sel ? 2.5 : 1),
            ),
            child: Column(
              children: [
                SizedBox(height: 108, child: mini(!o)),
                const SizedBox(height: 6),
                Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: sel ? a.acc[0] : p.text)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('look_stacks'),
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
          const SizedBox(height: 2),
          Text(t('look_stacks_sub'), style: TextStyle(fontSize: 12, color: p.mut)),
          const SizedBox(height: 10),
          Row(children: [
            opt(false, t('stack_piled')),
            const SizedBox(width: 10),
            opt(true, t('stack_open')),
          ]),
          const SizedBox(height: 8),
          Text(t('stack_open_hint'), style: TextStyle(fontSize: 12, color: p.mut)),
        ],
      ),
    );
  }
}

/// اختيار شكل الأرقام المعروضة: غربية 123 أو عربية ١٢٣ — الاختيار نفسه بيوري الشكلين
class _DigitsPicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onPick;
  const _DigitsPicker({required this.value, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    Widget opt(String k, String digits, String label) {
      final sel = value == k;
      return Expanded(
        child: GestureDetector(
          onTap: () => onPick(k),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: sel ? a.acc[0].withValues(alpha: .12) : p.inp,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? a.acc[0] : p.line, width: sel ? 2.5 : 1),
            ),
            child: Column(
              children: [
                Text(digits,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: sel ? a.acc[0] : p.text)),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(fontSize: 12, color: p.mut)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('look_digits'),
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
          const SizedBox(height: 10),
          Row(children: [
            opt('western', '123', t('digits_western')),
            const SizedBox(width: 10),
            opt('arabic', '١٢٣', t('digits_arabic')),
          ]),
        ],
      ),
    );
  }
}

/// صف سلايدر رفيع بستايل آبل: عنوان + النسبة الحالية + سلايدر
class _ScaleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  const _ScaleRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final pct = (value * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label,
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
                    ),
                    Text(d2a('$pct%'), style: TextStyle(fontSize: 13.5, color: p.mut)),
                  ],
                ),
                SizedBox(
                  height: 28,
                  child: CupertinoSlider(
                    value: value,
                    min: min,
                    max: max,
                    activeColor: a.acc[0],
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شيت اختيار اللغة (نفس اللي كان في الإعدادات بالظبط)
void _pickLang(BuildContext context, WidgetRef ref) {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final p = a.pal;
  final s = ref.read(appProvider).settings;
  showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('language'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        IosGroup(dividerIndent: 16, rows: [
          for (final l in Tr.langs)
            PressHighlight(
              onTap: () {
                Navigator.pop(context);
                ref.read(appProvider.notifier).setLang(l.$1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l.$2,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
                    ),
                    if (s.lang == l.$1)
                      Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
                  ],
                ),
              ),
            ),
        ]),
      ],
    ),
    compact: true,
  );
}

/// عن التطبيق: الجولة والمساعدة وعن التطبيق في مكان واحد
class _AboutHubScreen extends StatelessWidget {
  const _AboutHubScreen();

  /// (239) عنوان قسم صغير فوق الكارت، زي هيدر مجموعة في iOS.
  Widget _sec(AppScope a, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: a.pal.mut)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    // (239) «إمكانيات التطبيق»: كل سطر هنا موجود فعلًا في التطبيق —
    // رسائل البنك (sms_auto/bank_sms)، الصوت (voice_logic)، التقارير
    // (report_pdf)، التذكيرات (reminders)، الإيصالات (receipts)، النسخ
    // (backup/drive_auto)، القفل (app_lock)، الحسابات (profiles).
    // وصفية بس: من غير onTap ومن غير سهم — مش بتفتح حاجة.
    final caps = <(IconData, String, String)>[
      (CupertinoIcons.chat_bubble_2_fill, t('cap_sms_t'), t('cap_sms_s')),
      (CupertinoIcons.mic_fill, t('cap_voice_t'), t('cap_voice_s')),
      (CupertinoIcons.chart_bar_alt_fill, t('cap_rep_t'), t('cap_rep_s')),
      (CupertinoIcons.bell_fill, t('cap_rem_t'), t('cap_rem_s')),
      (CupertinoIcons.camera_fill, t('cap_rc_t'), t('cap_rc_s')),
      (CupertinoIcons.cloud_upload_fill, t('cap_bk_t'), t('cap_bk_s')),
      (CupertinoIcons.lock_fill, t('cap_lock_t'), t('cap_lock_s')),
      (CupertinoIcons.person_2_fill, t('cap_prof_t'), t('cap_prof_s')),
    ];
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _subHeader(context, a, t('set_about')),
              // (239) هيدر التطبيق: الأيقونة والاسم وسطر النسخة
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: a.acc[0],
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const AppIcon('wallet', size: 26, color: Colors.white),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text('My Cash: Tracker',
                    style: TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text('${t('about_version')} 1.0 · $kBuildPhase',
                    style: TextStyle(fontSize: 12, color: p.mut)),
              ),
              const SizedBox(height: 18),
              _sec(a, t('ab_sec_app')),
              IosGroup(rows: [
                SettingsRow(
                  icon: CupertinoIcons.sparkles,
                  color: const Color(0xFF5856D6),
                  label: t('tour_title'),
                  onTap: () => showTour(context),
                ),
                SettingsRow(
                  icon: CupertinoIcons.question_circle_fill,
                  color: const Color(0xFF8E8E93),
                  label: t('set_help'),
                  onTap: () => openHelp(context),
                ),
                SettingsRow(
                  icon: CupertinoIcons.info_circle_fill,
                  color: const Color(0xFF8E8E93),
                  label: t('set_about'),
                  onTap: () => openAbout(context),
                ),
              ]),
              _sec(a, t('ab_sec_caps')),
              IosGroup(rows: [
                for (final c in caps)
                  _CapRow(icon: c.$1, label: c.$2, sub: c.$3),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// (239) صف «إمكانية» وصفي: دايرة بلون التمييز + الاسم + سطر شرح تحته.
/// من غير سهم ومن غير onTap — مش بيفتح حاجة (زي ما مينا وافق على الماكيت).
class _CapRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  const _CapRow({required this.icon, required this.label, required this.sub});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: a.acc[0].withValues(alpha: .14),
            ),
            child: Icon(icon, size: 16, color: a.acc[0]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: p.text)),
                const SizedBox(height: 1),
                Text(sub, style: TextStyle(fontSize: 12, color: p.mut)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شيت إضافة/تعديل سؤال يومي (182): السؤال + المبلغ + البند + تشغيل/إيقاف،
/// وحذف بتأكيد iOS لو في وضع التعديل. بيفتح كشيت نصفي (showAppSheet).
class DailyQSheet extends ConsumerStatefulWidget {
  final DailyQ? edit;
  const DailyQSheet({this.edit});

  @override
  ConsumerState<DailyQSheet> createState() => _DailyQSheetState();
}

class _DailyQSheetState extends ConsumerState<DailyQSheet> {
  late final TextEditingController _q =
      TextEditingController(text: widget.edit?.q ?? '');
  late final TextEditingController _amt = TextEditingController(
      text: widget.edit == null ? '' : '${widget.edit!.amt}');
  late String _cat = widget.edit?.cat ?? kExpenseCats.first.$2;
  late bool _on = widget.edit?.on ?? true;

  @override
  void dispose() {
    _q.dispose();
    _amt.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label, Pal p, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: p.mut),
        hintStyle: TextStyle(color: p.mut),
        filled: true,
        fillColor: p.inp,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
      );

  void _save() {
    final t = AppScope.of(context).tr.t;
    final q = _q.text.trim();
    final amt = parseAmount(_amt.text) ?? 0;
    if (q.isEmpty || amt <= 0) return;
    final n = ref.read(appProvider.notifier);
    final d = ref.read(appProvider);
    final item = DailyQ(
      id: widget.edit?.id ?? 'dq${DateTime.now().millisecondsSinceEpoch}',
      q: q,
      cat: _cat,
      amt: amt,
      on: _on,
      lastDone: widget.edit?.lastDone ?? '',
    );
    n.setRest(
        'dailyQs',
        dailyQsToJson([
          for (final x in dailyQuestions(d))
            if (x.id != item.id) x,
          item,
        ]));
    Navigator.of(context).pop();
    toast(context, t('save'), icon: CupertinoIcons.checkmark);
  }

  Future<void> _delete() async {
    final t = AppScope.of(context).tr.t;
    final sure = await showIosAlert<bool>(context,
        content: Text(widget.edit?.q ?? ''),
        actions: [
          IosAlertAction(t('cancel'), false),
          IosAlertAction(t('delete'), true, destructive: true, bold: true),
        ]);
    if (sure != true) return;
    final n = ref.read(appProvider.notifier);
    final d = ref.read(appProvider);
    n.setRest(
        'dailyQs',
        dailyQsToJson([
          for (final x in dailyQuestions(d))
            if (x.id != widget.edit!.id) x,
        ]));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(widget.edit == null ? t('dq_add') : t('dq_edit'),
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _q,
          style: TextStyle(color: p.text),
          decoration: _dec(t('dq_q'), p, hint: t('dq_q_hint')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _amt,
          keyboardType: TextInputType.number,
          style: TextStyle(color: p.text),
          decoration: _dec(t('dq_amt'), p),
        ),
        const SizedBox(height: 12),
        Text(t('dq_cat'),
            style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in kExpenseCats)
              GestureDetector(
                onTap: () => setState(() => _cat = c.$2),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _cat == c.$2
                        ? a.acc[0].withValues(alpha: .15)
                        : p.inp,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _cat == c.$2 ? a.acc[0] : p.line),
                  ),
                  child: Text('${c.$1} ${c.$2}',
                      style: TextStyle(fontSize: 13.5, color: p.text)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(t('dq_enabled'),
                  style:
                      TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
            IosSwitch(value: _on, onChanged: (v) => setState(() => _on = v)),
          ],
        ),
        const SizedBox(height: 14),
        primaryBtn(a, t('save'), _save),
        if (widget.edit != null) ...[
          const SizedBox(height: 10),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _delete,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(t('delete'),
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFF3B30))),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
