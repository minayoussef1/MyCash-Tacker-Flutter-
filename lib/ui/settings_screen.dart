import 'ios_list.dart';
import '../core/security/app_lock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/strings.dart';
import '../core/util/format.dart';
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
import 'profile_screen.dart';
import 'reminders_screen.dart';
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
    final profName = ps.current.name.isEmpty ? t('prof_me') : ps.current.name;
    final now = DateTime.now();
    final lastLabel = last == null
        ? t('bk_never')
        : (last == isoDay(now)
            ? t('today')
            : (last == isoDay(now.subtract(const Duration(days: 1))) ? t('yesterday') : last));

    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    return ListView(
      padding: EdgeInsets.fromLTRB(14, 8, 14, dockBottomPad(context)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
          child: Text(t('nav_settings'),
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: p.text)),
        ),
        IosGroup(rows: [
          _CProfile(
            name: s.name.isEmpty ? t('friend') : s.name,
            onTap: () => push(const ProfileSettingsScreen()),
          ),
        ]),
        IosGroup(rows: [
          _CRow(
            icon: CupertinoIcons.house_fill,
            color: const Color(0xFF007AFF),
            label: t('nav_home'),
            sub: t('set_home_sub'),
            onTap: () => push(const _HomePrefsScreen()),
          ),
        ]),
        IosGroup(rows: [
          _CRow(
            icon: CupertinoIcons.lock_fill,
            color: const Color(0xFF8E8E93),
            label: t('lock_row'),
            value: lockMode(d) == 'pin'
                ? t('lock_pin')
                : (lockMode(d) == 'bio' ? t('lock_bio') : t('lock_none')),
            onTap: () => push(const LockSettingsScreen()),
          ),
          _CRow(
            icon: CupertinoIcons.person_2_fill,
            color: const Color(0xFF007AFF),
            label: t('set_family'),
            value: profName,
            onTap: () => openProfiles(context),
          ),
          _CRow(
            icon: CupertinoIcons.creditcard_fill,
            color: const Color(0xFF34C759),
            label: t('set_salary'),
            value: salary.isEmpty ? '' : d2a(salary.first.day),
            onTap: () => openSalary(context),
          ),
        ]),
        IosGroup(rows: [
          _CRow(
            icon: CupertinoIcons.cloud_fill,
            color: const Color(0xFF5AC8FA),
            label: t('bk_title'),
            value: lastLabel,
            valueColor: stale ? Sem.exp : null,
            onTap: () => openBackup(context),
          ),
          _CRow(
            icon: CupertinoIcons.chat_bubble_text_fill,
            color: const Color(0xFF34C759),
            label: t('sms_title'),
            value: smsPend == 0 ? '' : d2a(smsPend),
            onTap: () => openBankSms(context),
          ),
          _CRow(
            icon: CupertinoIcons.device_phone_portrait,
            color: const Color(0xFF5856D6),
            label: t('set_transfer'),
            onTap: () => openTransfer(context),
          ),
          _CRow(
            icon: CupertinoIcons.mic_fill,
            color: const Color(0xFFFF9500),
            label: t('set_voice'),
            value: vmCount == 0 ? '' : d2a(vmCount),
            onTap: () => openVoiceMemory(context),
          ),
        ]),
        IosGroup(rows: [
          _CRow(
            icon: CupertinoIcons.bell_fill,
            color: const Color(0xFFFF3B30),
            label: t('set_reminders'),
            value: rem.on ? t('set_on') : t('set_off'),
            onTap: () => openReminders(context),
          ),
          _CRow(
            icon: CupertinoIcons.paintbrush,
            color: const Color(0xFFAF52DE),
            label: t('set_look'),
            onTap: () => push(const _LookScreen()),
          ),
        ]),
        IosGroup(rows: [
          _CRow(
            icon: CupertinoIcons.info_circle_fill,
            color: const Color(0xFF8E8E93),
            label: t('set_about'),
            onTap: () => push(const _AboutHubScreen()),
          ),
        ]),
      ],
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


/// صف إعدادات بنفس مقاسات IosRow بالظبط (30/17/16/سهم 18). لو مفيش سطر وصفي
/// بيستخدم IosRow نفسه مباشرة عشان يطابق صفوف التقارير بكسل لبكسل.
class _CRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String sub;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;
  const _CRow({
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
    return PressScale(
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
    return PressScale(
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
                _CRow(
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
                _CRow(
                  icon: CupertinoIcons.paintbrush,
                  color: const Color(0xFFAF52DE),
                  label: t('theme'),
                  value: t('mode_$mode'),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const AppearanceScreen())),
                ),
                _CRow(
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
                _CRow(
                  icon: CupertinoIcons.arrow_counterclockwise,
                  color: const Color(0xFF8E8E93),
                  label: t('look_reset'),
                  onTap: () {
                    setScale('fontScale', 1.0);
                    setScale('uiZoom', 1.0);
                  },
                ),
              ]),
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
                _CToggle(
                  icon: CupertinoIcons.square_stack_3d_up_slash,
                  color: const Color(0xFF8E8E93),
                  label: t('perf_no_blur'),
                  value: d.rest['noBlur'] == true,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('noBlur', v),
                ),
              ]),
            ],
          ),
        ),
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
                color: s.lang == l.$1 ? a.acc[0].withValues(alpha: .14) : p.inp,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: s.lang == l.$1 ? a.acc[0] : p.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l.$2,
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  ),
                  if (s.lang == l.$1)
                    Icon(CupertinoIcons.checkmark_alt, size: 18, color: a.acc[0]),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// عن التطبيق: الجولة والمساعدة وعن التطبيق في مكان واحد
class _AboutHubScreen extends StatelessWidget {
  const _AboutHubScreen();

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _subHeader(context, a, t('set_about')),
              IosGroup(rows: [
                _CRow(
                  icon: CupertinoIcons.sparkles,
                  color: const Color(0xFF5856D6),
                  label: t('tour_title'),
                  onTap: () => showTour(context),
                ),
                _CRow(
                  icon: CupertinoIcons.question_circle_fill,
                  color: const Color(0xFF8E8E93),
                  label: t('set_help'),
                  onTap: () => openHelp(context),
                ),
                _CRow(
                  icon: CupertinoIcons.info_circle_fill,
                  color: const Color(0xFF8E8E93),
                  label: t('set_about'),
                  onTap: () => openAbout(context),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
