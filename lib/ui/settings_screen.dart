import 'field_dec.dart';
import 'look_widgets.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import '../core/voice/tts.dart';
import '../core/security/app_lock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/names.dart';
import '../core/i18n/strings.dart';
import '../core/util/backup_stamp.dart';
import '../core/util/format.dart';
import '../core/util/build_info.dart';
import '../core/notify/reminders.dart';
import '../core/notif/notif_sources.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/logic/daily_questions.dart';
import '../core/models/cats.dart';
import 'about_screen.dart';
import 'appearance_screens.dart';
import 'backup_screen.dart';
import '../core/data/accounts_data.dart';
import 'country_sheet.dart';
import 'wallets_screen.dart';
import 'help_screen.dart';
import 'month_report_sheet.dart';
import 'tour_screen.dart';
import 'voice_memory_screen.dart';
import 'kit.dart';
import 'ios_feedback.dart';
import 'profile_screen.dart';
import 'reminders_screen.dart';
import 'wheel_pickers.dart';
import 'crash_log_screen.dart';
import 'notif_apps_screen.dart';
import 'sms_screen.dart';
import 'stack_menu.dart';
import 'widgets.dart';

/// الإعدادات: شاشة واحدة على طريقة iOS - الصفوف بنفس مقاسات صفوف التقارير (IosRow)
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

/// (379) اسم العملة من جدول العملات، ومعاه الرمز لو لقيناه.
String _curLabel(String cur, bool ar) {
  for (final c in kCurrencies) {
    if (c.sym == cur || c.code == cur) {
      return ar ? '${c.nameAr} · ${c.sym}' : '${c.nameEn} · ${c.sym}';
    }
  }
  return cur;
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _q = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final s = d.settings;
    final rem = RemPrefs.from(d.rest);
    // (357) السطر التحتاني في صف الحساب: الاسم + العملة + آخر نسخة — عشان
    // العملة تفضل مكشوفة من غير ما تدخل شاشة الحساب.
    final last = d.rest['lastBackup'] is String ? d.rest['lastBackup'] as String : null;
    // (358) «امبارح 9:40 م» — الوقت بقى جزء من الختم، والقيمة القديمة بتتعرض
    // من غير وقت (الترحيل في backupWhenLabel).
    final lastLabel = backupWhenLabel(last, t, a.tr.lang);

    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    final profileLabel = s.name.isEmpty ? t('friend') : s.name;
    final mode = s.theme == 'auto' ? 'auto' : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final langName = Tr.langs
        .firstWhere((l) => l.$1 == s.lang, orElse: () => ('en', 'English'))
        .$2;

    // (379) الضبط اتعاد ترتيبه على ترتيب آبل: الحساب فوق، بعده اللي
    // بيتغيّر كتير، وبعده الباقي، و«حول» آخر مجموعة. الصفوف أبواب بتفتح
    // مكان الإعداد نفسه — مفيش كنترول تاني لنفس القيمة هنا.
    final lowBal = d.rest['lowBal'] is int ? d.rest['lowBal'] as int : 0;
    final countryCode = '${d.rest['country'] ?? 'eg'}';
    final groups = <(String, List<(String, Widget)>)>[
      (t('set_h_account'), [
        (t('set_profile_sub'), SettingsRow(
          icon: CupertinoIcons.person_fill,
          color: const Color(0xFF007AFF),
          label: t('set_profile_sub'),
          sub: '$profileLabel · ${s.cur} · $lastLabel',
          onTap: () => push(const ProfileSettingsScreen()),
        )),
      ]),
      (t('set_g_general'), [
        (t('set_cur'), SettingsRow(
          icon: CupertinoIcons.creditcard_fill,
          color: a.acc[0],
          label: t('set_cur'),
          // (379) اسم العملة مش رمزها: الرمز لوحده مش اسم.
          value: _curLabel(s.cur, a.tr.isAr),
          onTap: () => showAppSheet(context, const CurrencySheet(), compact: true),
        )),
        (t('set_startday'), SettingsRow(
          icon: CupertinoIcons.calendar_today,
          color: const Color(0xFF007AFF),
          label: t('set_startday'),
          value: d2a(s.startDay),
          onTap: () => editStepperSheet(
              context, t('set_startday'), s.startDay, n.setStartDay, 1, 31, 1),
        )),
        (t('set_weekstart'), SettingsRow(
          icon: CupertinoIcons.time,
          color: const Color(0xFF007AFF),
          label: t('set_weekstart'),
          value: wdNames(a.tr.lang)[s.weekStart.clamp(1, 7) - 1],
          onTap: () => showAppSheet(context, const WeekStartSheet(), compact: true),
        )),
        (t('country'), SettingsRow(
          icon: CupertinoIcons.globe,
          color: const Color(0xFF34C759),
          label: t('country'),
          value: accCountry(countryCode).name(a.tr.isAr),
          onTap: () => openCountrySheet(context, ref, countryCode),
        )),
      ]),
      (t('set_h_look'), [
        (t('set_look'), IosRow(
          icon: CupertinoIcons.paintbrush,
          color: const Color(0xFFAF52DE),
          label: t('set_look'),
          value: '${t('mode_$mode')}${t('sep_comma')}$langName',
          onTap: () => push(const AppearanceScreen()),
        )),
      ]),
      (t('set_g_alerts'), [
        (t('nd_manage'), SettingsRow(
          icon: CupertinoIcons.bell_fill,
          color: const Color(0xFFFF3B30),
          label: t('nd_manage'),
          value: rem.on ? t('set_on') : t('set_off'),
          onTap: () => push(const NotifDataScreen(initial: 0)),
        )),
        // (379) الوحيد الجديد في الشاشة: حد التنبيه. صفر = مقفول.
        (t('set_lowbal'), SettingsRow(
          // أيقونة فلوس بتنزل، مش جرس: الصف ده عن المتاح مش عن الإشعارات.
          icon: CupertinoIcons.arrow_down_right,
          color: const Color(0xFFFF9500),
          label: t('set_lowbal'),
          value: lowBal <= 0 ? t('set_lowbal_off') : '${fmtNum(lowBal)} ${s.cur}',
          onTap: () => editStepperSheet(
              context, t('set_lowbal'), lowBal <= 0 ? 0 : lowBal,
              n.setLowBal, 0, 10000, 100),
        )),
      ]),
      (t('set_g_data'), [
        (t('bk_title'), SettingsRow(
          icon: CupertinoIcons.cloud_fill,
          color: const Color(0xFF5AC8FA),
          label: t('bk_title'),
          value: lastLabel,
          onTap: () => openBackup(context),
        )),
        (t('fx_title'), SettingsRow(
          icon: CupertinoIcons.arrow_left_right,
          color: const Color(0xFF5856D6),
          label: t('fx_title'),
          onTap: () => push(const WalletsScreen()),
        )),
        // (379) نقل البيانات ومسحها اتنقلوا هنا من «التنبيهات والبيانات»:
        // مكانهم مع النسخ والأسعار، مش مدفونين مستوى تحت.
        (t('set_transfer'), SettingsRow(
          icon: CupertinoIcons.device_phone_portrait,
          color: const Color(0xFF5856D6),
          label: t('set_transfer'),
          onTap: () => openTransfer(context),
        )),
        (t('wipe_row'), SettingsRow(
          icon: CupertinoIcons.trash_fill,
          color: Sem.exp,
          label: t('wipe_row'),
          onTap: () => showAppSheet(context, const _WipeSheet(), compact: true),
        )),
      ]),
      (t('set_h_secure'), [
        (t('lock_row'), SettingsRow(
          icon: CupertinoIcons.lock_fill,
          color: a.acc[0],
          label: t('lock_row'),
          value: lockMode(d) == 'pin'
              ? t('lock_pin')
              : (lockMode(d) == 'bio' ? t('lock_bio') : t('lock_none')),
          onTap: () => push(const LockSettingsScreen()),
        )),
        (t('set_secure'), _CToggle(
          icon: CupertinoIcons.eye_slash_fill,
          color: a.acc[0],
          label: t('set_secure'),
          value: d.rest['screenSecure'] == true,
          onChanged: (v) => n.setRest('screenSecure', v),
        )),
      ]),
      (t('nd_app'), [
        (t('set_about'), SettingsRow(
          icon: CupertinoIcons.info_circle_fill,
          color: a.acc[0],
          label: t('set_about'),
          onTap: () => push(const _AboutHubScreen()),
        )),
        (t('set_help'), SettingsRow(
          icon: CupertinoIcons.question_circle_fill,
          color: a.acc[0],
          label: t('set_help'),
          onTap: () => openHelp(context),
        )),
        (t('tour_title'), SettingsRow(
          icon: CupertinoIcons.sparkles,
          color: const Color(0xFF5856D6),
          label: t('tour_title'),
          onTap: () => showTour(context),
        )),
        (t('log_title'), SettingsRow(
          icon: CupertinoIcons.exclamationmark_bubble_fill,
          color: a.acc[0],
          label: t('log_title'),
          onTap: () => push(const CrashLogScreen()),
        )),
      ]),
    ];

    final q = _query.trim().toLowerCase();
    bool hit(String label) => q.isEmpty || label.toLowerCase().contains(q);
    final shown = <Widget>[
      for (final g in groups)
        if (g.$2.any((r) => hit(r.$1))) ...[
          IosGroupHeader(title: g.$1, tight: true),
          IosGroup(
              rows: [for (final r in g.$2) if (hit(r.$1)) r.$2],
              marginBottom: Sp.x12),
        ],
    ];

    // (402) الضبط بيرسم خلفية صفحته زي السجل والتقارير. قبل كده كان معتمد
    // على اللي وراه، فكان بيبان من غير صفحة لما يتصور لوحده (ومعاه اختفت
    // المجموعات لأن الكارت الأبيض محتاج صفحة وراه).
    return ColoredBox(
      color: p.page,
      child: LargeTitlePage(
      title: t('nav_settings'),
      // (488) المحتوى بيفوت ورا الدوك: الحشو السفلي جوه الليستة بقيمة
      // dockClearance، فالآخر بيسكرول لفوق الشريط.
      body: Padding(
        padding: EdgeInsets.zero,
        child: ListView(
        padding: EdgeInsets.fromLTRB(
            Sp.x16, Sp.x8, Sp.x16, dockBottomPad(context) + Sp.x12),
        children: [
          SettingsSearchField(
            controller: _q,
            hint: t('search'),
            onChanged: (v) => setState(() => _query = v),
            onClear: () {
              _q.clear();
              setState(() => _query = '');
            },
          ),
          // (359) مسافة أول عنوان قسم = نفس 20pt بتاعة التلاتة التانية (كانت 25).
          const SizedBox(height: Sp.x16 - 5),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Sp.x30),
              child: EmptyState(a: a, icon: CupertinoIcons.search, title: t('no_match')),
            )
          else
            ...shown,
        ],
      ),
      ),
    ),
    );
  }
}

/// (286) مسح كل البيانات: عرض نسخة أولًا، بعدها كتابة تأكيد، وبعدها مسح
/// قابل للتراجع من شريط التراجع زي أي إجراء تاني.
class _WipeSheet extends ConsumerStatefulWidget {
  const _WipeSheet();

  @override
  ConsumerState<_WipeSheet> createState() => _WipeSheetState();
}

class _WipeSheetState extends ConsumerState<_WipeSheet> {
  final _c = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final ok = _c.text.trim() == t('wipe_word');
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x6, Sp.x16, Sp.x18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('wipe_title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: 8),
          Text(t('wipe_body'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Fs.sub, height: 1.6, color: p.mut)),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
              openBackup(context);
            },
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('wipe_backup_first'),
                  style: TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
            ),
          ),
          const SizedBox(height: 12),
          IosField(
            controller: _c,
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              hintText: t('wipe_type_hint').replaceFirst('{w}', t('wipe_word')),
              hintStyle: TextStyle(color: p.mut, fontSize: Fs.sub),
              filled: true,
              fillColor: p.inp,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Rd.l),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: ok && !_busy
                ? () async {
                    setState(() => _busy = true);
                    await ref.read(appProvider.notifier).wipeAll();
                    if (context.mounted) Navigator.of(context).pop();
                  }
                : null,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ok ? Sem.exp : p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('wipe_do'),
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w800,
                      color: ok ? Colors.white : p.mut)),
            ),
          ),
        ],
      ),
    );
  }
}

/// (286) اختيار أول يوم في الأسبوع: سبعة أيام بأسماء اللغة الحالية.
class WeekStartSheet extends ConsumerWidget {
  const WeekStartSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = ref.watch(appProvider).settings.weekStart;
    final names = wdNames(a.tr.lang, short: false);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x6, Sp.x16, Sp.x18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('set_weekstart'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: 10),
          for (var i = 0; i < 7; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                ref.read(appProvider.notifier).setWeekStart(i + 1);
                Navigator.of(context).pop();
              },
              child: Container(
                height: 42,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(names[i],
                          style: TextStyle(
                              fontSize: Fs.body,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                    ),
                    if (cur == i + 1)
                      Icon(CupertinoIcons.checkmark_alt,
                          size: 18, color: a.acc[0]),
                  ],
                ),
              ),
            ),
        ],
      ),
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
    final delay = lockDelaySec(ref.watch(appProvider));

    // (269) صف مدة القفل التلقائي
    Widget dly(int secs, String label) {
      final on = delay == secs;
      return PressHighlight(
        onTap: () => ref.read(appProvider.notifier).setRest('lockDelay', secs),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7.5),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
              ),
              if (on) Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
            ],
          ),
        ),
      );
    }

    Widget opt(String m, Widget i, Color c, String label) {
      final on = cur == m;
      return PressHighlight(
        onTap: () => chooseLock(context, ref, m),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7.5),
          child: Row(
            children: [
              Container(
                width: Ic.tile,
                height: Ic.tile,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(Rd.xs)),
                child: i,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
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
            padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: 13),
            child: Row(children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w500,
                        color: accentTextOn(p, a.acc[0]))),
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
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, 40),
            children: [
              IosGroup(rows: [
                opt('none', const Icon(CupertinoIcons.lock_open_fill, size: Ic.glyph, color: Colors.white),
                    a.acc[0], t('lock_none')),
                opt('pin', const Icon(CupertinoIcons.number, size: 18, color: Colors.white),
                    const Color(0xFF007AFF), t('lock_pin')),
                opt('bio', const FingerprintIcon(size: 18, color: Colors.white),
                    const Color(0xFF34C759), t('lock_bio')),
              ]),
              if (cur != 'none') ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x18, Sp.x16, Sp.x8),
                  child: Text(t('lock_auto'),
                      style: TextStyle(
                          fontSize: Fs.sub,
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
                  padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x10, Sp.x16, Sp.x14),
                  child: Text(t('lock_secure'),
                      style: TextStyle(fontSize: Fs.sub, height: 1.5, color: p.mut)),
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
                      lockFail(context, t('lock_wrong'));
                      return;
                    }
                    await setNewPin(context, n, t);
                  }),
                  act(t('lock_turn_off'), () => chooseLock(context, ref, 'none')),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x14),
                  child: Text(t('lock_foot'),
                      style: TextStyle(fontSize: Fs.sub, height: 1.5, color: p.mut)),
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
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7.5),
        child: Row(
          children: [
            Container(
              width: 29,
              height: 29,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Rd.xs)),
              child: Icon(icon, size: 17, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: Fs.body, fontWeight: FontWeight.w500, color: p.text)),
                  const SizedBox(height: 1),
                  Text(sub, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ],
              ),
            ),
            if (value.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.bodyS, color: valueColor ?? p.mut)),
              ),
              const SizedBox(width: 6),
            ],
            if (onTap != null) chev(context, size: 13),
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
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7.5),
      child: Row(
        children: [
          Container(
            width: Ic.tile,
            height: Ic.tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Rd.xs)),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
          ),
          IosSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}


/// المظهر واللغة: اتنقلوا لصفحة فرعية عشان الشاشة الرئيسية تفضى
/// شيت اختيار اللغة (نفس اللي كان في الإعدادات بالظبط)
class _AboutHubScreen extends StatelessWidget {
  const _AboutHubScreen();

  /// (239) عنوان قسم صغير فوق الكارت، زي هيدر مجموعة في iOS.
  Widget _sec(AppScope a, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(label,
              style: TextStyle(
                  fontSize: Fs.sub, fontWeight: FontWeight.w600, color: a.pal.mut)),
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
        body: IosNavPage(
          title: t('set_about'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            // (239) هيدر التطبيق: الأيقونة والاسم وسطر النسخة
            Center(
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentFill(a.acc[0]),
                  borderRadius: BorderRadius.circular(Rd.l),
                ),
                child: const AppIcon('wallet', size: 26, color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text('My Cash: Tracker',
                  style: TextStyle(
                      fontSize: Fs.p19, fontWeight: FontWeight.w800, color: p.text)),
            ),
            const SizedBox(height: 2),
            Center(
              child: Text('${t('about_version')} $kAppVersion · $kBuildNumber',
                  style: TextStyle(fontSize: Fs.small, color: p.mut)),
            ),
            const SizedBox(height: 18),
            _sec(a, t('ab_sec_app')),
            IosGroup(rows: [
              SettingsRow(
                icon: CupertinoIcons.info_circle_fill,
                color: a.acc[0],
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
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
      child: Row(
        children: [
          Container(
            width: Ic.tile,
            height: Ic.tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: a.acc[0].withValues(alpha: .14),
            ),
            child: Icon(icon, size: Ic.glyph, color: a.acc[0]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: Fs.bodyL,
                        fontWeight: FontWeight.w500,
                        color: p.text)),
                const SizedBox(height: 1),
                Text(sub, style: TextStyle(fontSize: Fs.small, color: p.mut)),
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

  /// (439) وقت السؤال: فاضي = وقت التذكير اليومي. الأسئلة القديمة تفضل كده.
  late String _time = widget.edit?.time ?? '';

  @override
  void initState() {
    super.initState();
    // (444) حالة إذن الإشعارات وقت فتح الشيت، عشان سطر «مش هينبّهك» يبقى صح.
    Reminders.refreshPerm().then((_) {
      if (mounted) setState(() {});
    });
  }

  /// (444) ليه السؤال مش هينبّهه؟ null = هيشتغل.
  String? _cantFire() {
    if (!_on) return null;
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    if (!RemPrefs.from(d.rest).on) return t('dq_cant_rem_off');
    if (!Reminders.ready) return t('dq_cant_not_ready');
    if (!Reminders.permOk) return t('dq_cant_no_perm');
    return null;
  }

  @override
  void dispose() {
    _q.dispose();
    _amt.dispose();
    super.dispose();
  }

  Future<void> _save() async {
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
      time: _time,
    );
    n.setRest(
        'dailyQs',
        dailyQsToJson([
          for (final x in dailyQuestions(d))
            if (x.id != item.id) x,
          item,
        ]));
    // (444) الإذن بيتطلب لحظة ما المستخدم بيقول «عايز السؤال ده ينبّهني»،
    // مش من صف في الإعدادات.
    if (_on) await Reminders.requestPermission();
    if (!mounted) return;
    Navigator.of(context).pop();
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
    final cur = ref.watch(appProvider).settings.cur;
    final dark = p.brightness == Brightness.dark;
    // (439) وقت التذكير اليومي: الافتراضي لوقت السؤال.
    final daily = RemPrefs.from(ref.watch(appProvider).rest).time;

    // (438) صف بحقل: العنوان في الأول، القيمة في الآخر، وال✕ على حرف الصف
    // جنب القيمة. ال✕ كان جوّه الحقل كـsuffixIcon فكان بيبعد عن القيمة اللي
    // بيده يمسحها بحوالي ٣١٤ نقطة.
    Widget fieldRow({
      required String label,
      required TextEditingController c,
      String? suffix,
      TextInputType? kb,
    }) {
      final clear = c.text.isEmpty
          ? const SizedBox(width: 44, height: 44)
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(c.clear),
              child: Semantics(
                button: true,
                label: t('clear'),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: Icon(CupertinoIcons.xmark_circle_fill,
                        size: Fs.title, color: p.mut.withValues(alpha: .55)),
                  ),
                ),
              ),
            );
      return Padding(
        padding: const EdgeInsetsDirectional.only(
            start: Sp.x14, top: Sp.x2, bottom: Sp.x2),
        child: Row(
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w600,
                    color: p.text)),
            const SizedBox(width: Sp.x12),
            Expanded(
              child: IosField(
                controller: c,
                keyboardType: kb,
                textAlign: TextAlign.end,
                showClear: false,
                onChanged: (_) => setState(() {}),
                style: TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w600,
                    color: p.text),
                decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: Sp.x10),
                ),
              ),
            ),
            // (438) العملة بعد الرقم بنص لوحدها: suffixText جوه الحقل كان
            // بيرسمها قبل الرقم («ج.م50»).
            if (suffix != null) ...[
              const SizedBox(width: Sp.x4),
              Text(suffix,
                  style: TextStyle(fontSize: Fs.bodyL, color: p.mut)),
            ],
            clear,
          ],
        ),
      );
    }

    // (438) الحفظ بيتفعّل لما السؤال والمبلغ يبقوا موجودين، زي شاشة الإضافة.
    final canSave = _q.text.trim().isNotEmpty &&
        (parseAmount(_amt.text) ?? 0) > 0;

    // (444) سطر واحد بيقول ليه السؤال مش هينبّهه، لو فيه سبب.
    final cant = _cantFire();

    // (438) كارت أبيض زي كروت الفورم: الفاصل بيبدأ بعد العنوان.
    Widget card(List<Widget> rows) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: Sp.x14),
                    child: Container(
                        height: .5, color: dark ? p.line : kSepLine),
                  ),
                rows[i],
              ],
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // (438) ترتيب آبل في الشيتات: «إلغاء» على الحرف الأمامي و«حفظ» على
        // الخلفي. في RTL: إلغاء يمين وحفظ شمال. والحفظ بقى هنا بس — الزرار
        // الأزرق الكبير في الجسم اتشال، زي شاشة الإضافة.
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Sp.x8),
                    child: Text(t('cancel'),
                        style: const TextStyle(
                            fontSize: Fs.title, color: Color(0xFFFF3B30))),
                  ),
                ),
              ),
            ),
            Text(widget.edit == null ? t('dq_add') : t('dq_edit'),
                style: TextStyle(
                    fontSize: Fs.p18,
                    fontWeight: FontWeight.w800,
                    color: p.text)),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: canSave ? _save : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Sp.x8),
                    child: Text(t('save'),
                        style: TextStyle(
                            fontSize: Fs.title,
                            fontWeight: FontWeight.w600,
                            color: canSave
                                ? accentTextOn(a.pal, a.acc[0])
                                : p.mut.withValues(alpha: .45))),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Sp.x14),
        card([
          fieldRow(label: t('dq_q'), c: _q),
          fieldRow(
              label: t('dq_amt'),
              c: _amt,
              kb: TextInputType.number,
              suffix: cur),
          // (439) وقت السؤال: صف في نفس الفورم، وافتراضيًا وقت التذكير
          // اليومي اللي هو معاه في الإعدادات.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              final shown = _time.isEmpty ? daily : _time;
              final tp = shown.split(':');
              final x = await pickTimeWheel(context,
                  initial: TimeOfDay(
                      hour: int.tryParse(tp[0]) ?? 21,
                      minute: int.tryParse(tp.length > 1 ? tp[1] : '') ?? 0));
              if (x != null) {
                setState(() => _time =
                    '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}');
              }
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                  start: Sp.x14, top: Sp.x2, bottom: Sp.x2),
              child: Row(
                children: [
                  Text(t('dq_time'),
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                  const Spacer(),
                  Text(_time.isEmpty ? daily : _time,
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w600,
                          color: _time.isEmpty ? p.mut : a.acc[0])),
                  const SizedBox(width: Sp.x6),
                  Icon(chevIconOf(context, start: false),
                      size: Ic.chev, color: p.mut),
                  const SizedBox(width: Sp.x8),
                ],
              ),
            ),
          ),
        ]),
        if (cant != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
                start: Sp.x14, end: Sp.x14, top: Sp.x8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(cant,
                  style: TextStyle(
                      fontSize: Fs.small, color: const Color(0xFFFF9F0A))),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
              start: 6, top: Sp.x16, bottom: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(t('dq_cat'),
                style: TextStyle(fontSize: Fs.sub, color: p.mut)),
          ),
        ),
        card([
          Padding(
            padding: const EdgeInsets.all(Sp.x12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in kExpenseCats)
                  GestureDetector(
                    onTap: () => setState(() => _cat = c.$2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: Sp.x12, vertical: Sp.x8),
                      decoration: BoxDecoration(
                        color: _cat == c.$2
                            ? a.acc[0].withValues(alpha: .15)
                            : p.inp,
                        borderRadius: BorderRadius.circular(Rd.m),
                        border: Border.all(
                            color: _cat == c.$2 ? a.acc[0] : p.line),
                      ),
                      child: Text('${c.$2}',
                          style: TextStyle(
                              fontSize: Fs.p13_5, color: p.text)),
                    ),
                  ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: Sp.x16),
        card([
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Sp.x14, vertical: Sp.x10),
            child: Row(
              children: [
                Expanded(
                  child: Text(t('dq_enabled'),
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                ),
                IosSwitch(
                    value: _on, onChanged: (v) => setState(() => _on = v)),
              ],
            ),
          ),
        ]),
        // (438) «حذف» صف في آخر كارت مجمّع، أحمر في النص، مش كلمة عايمة
        // على الخلفية.
        if (widget.edit != null) ...[
          const SizedBox(height: Sp.x16),
          card([
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _delete,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                child: Text(t('delete'),
                    style: const TextStyle(
                        fontSize: Fs.bodyL,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFF3B30))),
              ),
            ),
          ]),
        ],
      ],
    );
  }
}

/// (296) شيت مفتاح الرد بالصوت. لو الجهاز مفيهوش صوت عربي، المفتاح بيتقفل
/// والسبب بيتقال مرة واحدة — من غير ما نمنع الحفظ أو نرمي أي خطأ.
void _ttsSheet(BuildContext c, WidgetRef ref, int vmCount) {
  final d = ref.read(appProvider);
  final n = ref.read(appProvider.notifier);
  final on = d.rest['ttsOn'] == true;
  showAppSheet(
    c,
    _TtsSheet(
      on: on,
      vmCount: vmCount,
      onChange: (v) => n.setRest('ttsOn', v),
      // (357) باب «ذاكرة الصوت» بقى هنا بعد ما صفها اتدمج في صف الرد بالصوت.
      onVoice: () {
        Navigator.of(c).pop();
        openVoiceMemory(c);
      },
    ),
    compact: true,
  );
}

class _TtsSheet extends StatefulWidget {
  final bool on;
  final int vmCount;
  final ValueChanged<bool> onChange;
  final VoidCallback onVoice;
  const _TtsSheet(
      {required this.on,
      required this.vmCount,
      required this.onChange,
      required this.onVoice});

  @override
  State<_TtsSheet> createState() => _TtsSheetState();
}

class _TtsSheetState extends State<_TtsSheet> {
  late bool _on = widget.on;
  bool _checked = false;
  TtsStatus _st = TtsStatus.failed;

  @override
  void initState() {
    super.initState();
    Tts.check().then((st) {
      if (mounted) setState(() {
        _st = st;
        _checked = true;
      });
    });
  }

  /// (298) الجملة الوحيدة اللي بتظهر تحت المفتاح.
  String _note(String Function(String) t) {
    if (!_checked || _st == TtsStatus.ok) return t('tts_on_sub');
    if (_st == TtsStatus.noLanguage) return t('tts_off_sub');
    return t('tts_why').replaceFirst('{r}', _why(t));
  }

  /// (297) سبب الفشل بالنص، مش سكوت.
  String _why(String Function(String) t) {
    switch (_st) {
      case TtsStatus.ok:
        return '';
      case TtsStatus.missingBridge:
        return t('tts_r_bridge');
      case TtsStatus.noEngine:
        return t('tts_r_engine');
      case TtsStatus.noLanguage:
        return t('tts_r_lang');
      case TtsStatus.failed:
        return t('tts_r_other');
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('tts_title'),
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: Sp.x14),
        IosGroup(rows: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
            child: Row(
              children: [
                Expanded(
                  child: Text(t('tts_on'),
                      style: TextStyle(
                          fontSize: Fs.body, fontWeight: FontWeight.w600, color: p.text)),
                ),
                IosSwitch(
                  // (298) المفتاح بيفضل شكله زي ما المستخدم سيبه لحد ما الفحص
                  // يخلص؛ بعدها بيتقفل لو الصوت مش شغال.
                  value: _on && (!_checked || _st == TtsStatus.ok),
                  onChanged: (v) {
                    if (_checked && _st != TtsStatus.ok) return;
                    setState(() => _on = v);
                    widget.onChange(v);
                  },
                ),
              ],
            ),
          ),
        ]),
        // (298) سطر واحد بس للسبب، ومصدره واحد. «الصوت مش متاح على الجهاز»
        // بتتقال بس لما السبب فعلًا إن مفيش صوت عربي على الجهاز — مش لما
        // تكون المشكلة في البناء أو المحرك.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
          child: Text(_note(t),
              style: TextStyle(
                  fontSize: Fs.small,
                  color: _checked && _st != TtsStatus.ok && _st != TtsStatus.noLanguage
                      ? const Color(0xFFFF3B30)
                      : p.mut,
                  height: 1.7)),
        ),
        const SizedBox(height: Sp.x14),
        // (357) ذاكرة الصوت: كانت صف في «التنبيهات والبيانات»، بقت هنا.
        GestureDetector(
          onTap: widget.onVoice,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x4, vertical: Sp.x6),
            child: Row(children: [
              const Icon(CupertinoIcons.mic_fill,
                  size: 18, color: Color(0xFFFF9500)),
              const SizedBox(width: Sp.x8),
              Text(t('set_voice'),
                  style: TextStyle(fontSize: Fs.body, color: p.text)),
              const Spacer(),
              Text(widget.vmCount == 0 ? '' : d2a(widget.vmCount),
                  style: TextStyle(fontSize: Fs.sub, color: p.mut)),
              const SizedBox(width: 4),
              chev(context),
            ]),
          ),
        ),
        const SizedBox(height: Sp.x20),
      ],
    );
  }
}

/// (350) «التنبيهات والبيانات»: الشاشة اللي صفوف «المزيد» التلاتة بتفتحها،
/// وكل صف بيفتح على القسم بتاعه. ٣ أقسام، ١٣ صف — دي اللي شايلة الوظايف
/// اللي كانت متفرقة على ٢٥ صف في الضبط القديم.
class NotifDataScreen extends ConsumerStatefulWidget {
  /// 0 = التنبيهات، 1 = البيانات، 2 = التطبيق
  final int initial;
  const NotifDataScreen({super.key, this.initial = 0});

  @override
  ConsumerState<NotifDataScreen> createState() => _NotifDataScreenState();
}

class _NotifDataScreenState extends ConsumerState<NotifDataScreen> {
  final _keys = <GlobalKey>[GlobalKey(), GlobalKey(), GlobalKey()];

  @override
  void initState() {
    super.initState();
    // الصف بيفتح على القسم بتاعه: لو الشاشة أطول من الجهاز بنزّل عليه،
    // ولو كله ظاهر (الحالة على 393×852) مفيش حاجة بتتحرك.
    if (widget.initial > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _keys[widget.initial].currentContext;
        if (c != null) {
          Scrollable.ensureVisible(c,
              alignment: 0.02,
              duration: Duration.zero,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final rem = RemPrefs.from(d.rest);
    final vmCount = (d.rest['vlearn'] is Map ? (d.rest['vlearn'] as Map).length : 0) +
        (d.rest['vlearnW'] is Map ? (d.rest['vlearnW'] as Map).length : 0);
    final smsPend = SmsInbox.pending(d).length;
    final notifApps = NotifSources.known(d).length;

    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // (367) ناف بار حقيقي: العنوان الكبير بيقفل على صف صغير مثبّت
        // والمحتوى بيمر تحته، بدل صف عنوان بيسكرول ويُقصّ عند حد الـSafeArea.
        // (369) بقى بيستخدم IosNavPage زي باقي الشاشات — جسم واحد للكل.
        body: IosNavPage(
          title: t('nd_title'),
          children: [
            KeyedSubtree(key: _keys[0], child: IosGroupHeader(title: t('nd_alerts'), tight: true)),
            IosGroup(rows: [
              SettingsRow(
                icon: CupertinoIcons.bell_fill,
                color: const Color(0xFFFF3B30),
                label: t('set_reminders'),
                sub: t('nd_rem_sub'),
                value: rem.on ? t('set_on') : t('set_off'),
                onTap: () => openReminders(context),
              ),
              SettingsRow(
                icon: CupertinoIcons.chat_bubble_text_fill,
                color: const Color(0xFF34C759),
                label: t('sms_title'),
                sub: t('nd_sms_sub'),
                value: smsPend == 0 ? '' : d2a(smsPend),
                onTap: () => openBankSms(context),
              ),
              SettingsRow(
                icon: CupertinoIcons.bell_fill,
                color: const Color(0xFF5AC8FA),
                label: t('notif_apps_title'),
                sub: t('nd_apps_sub'),
                value: notifApps == 0 ? '' : d2a(notifApps),
                onTap: () => push(const NotifAppsScreen()),
              ),
              // (296) الرد بالصوت: مقفول افتراضيًا، وبيتقفل لوحده لو الجهاز مفيهوش صوت.
              // (357) «ذاكرة الصوت» اندمجت هنا كقيمة على نفس السطر، وبابها
              // بقى جوه شيت الرد بالصوت (مش صف مستقل) — الصفوف نزلت من ١٣ لـ١٠.
              SettingsRow(
                icon: CupertinoIcons.speaker_2_fill,
                color: a.acc[0],
                label: t('tts_on'),
                value:
                    '${d.rest['ttsOn'] == true ? t('tts_val_on') : t('tts_val_off')} · ${d2a(vmCount)} ${t('vm_words')}',
                onTap: () => _ttsSheet(context, ref, vmCount),
              ),
            ]),
            KeyedSubtree(key: _keys[1], child: IosGroupHeader(title: t('nd_data'), tight: true)),
            IosGroup(rows: [
              // (350) تقرير الشهر فضل هنا زي ما هو — متحوّلش للتقارير في البيلد ده.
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
    );
  }
}
