import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/accounts_data.dart';
import '../core/logic/commit_logic.dart';
import '../core/storage/profiles.dart';
import '../core/i18n/names.dart';
import '../core/logic/finance.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/backup_stamp.dart';
import '../core/util/format.dart';
import 'backup_screen.dart';
import 'cats_screen.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'profiles_screen.dart';
import 'salary_screen.dart';
import 'settings_screen.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

/// الملف الشخصي: هيرو + إحصائيات + بياناتك + تحليل شخصي محسوب من العمليات الحقيقية
class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  String _s(BuildContext c, String ar, String en) =>
      AppScope.of(c).tr.lang == 'en' ? en : ar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final s = d.settings;
    final name = s.name.isEmpty ? t('friend') : s.name;

    // (303) الاسم الحالي للحساب + آخر مرتب مسجّل (نفس حساب الضبط)
    final ps = ref.watch(profilesProvider);
    final profName = ps.current.name.isEmpty ? t('prof_me') : ps.current.name;
    final salaryRecs =
        CommitData.from(d.rest).recs.where((r) => r.id == 'salary').toList();
    final salaryLabel = salaryRecs.isEmpty
        ? ''
        : (salaryRecs.first.extra['freq'] == 'w' || salaryRecs.first.extra['freq'] == 'b')
            ? wdNames(a.tr.lang, short: true)[salaryRecs.first.day.clamp(1, 7).toInt() - 1]
            : d2a(salaryRecs.first.day);

    // (357) النسخ الاحتياطي: بقى مكان واحد في التطبيق كله — هنا.
    final last = d.rest['lastBackup'] is String ? d.rest['lastBackup'] as String : null;
    final lastDt = last == null ? null : DateTime.tryParse(last);
    final staleBk = d.tx.isNotEmpty &&
        (lastDt == null || DateTime.now().difference(lastDt).inDays > 14);
    final lastLabel = backupWhenLabel(last, t, a.tr.lang);

    // شهور الاستخدام من أول عملية
    final months = _monthsUsed(d);
    final heroLine = d.tx.isEmpty
        ? _s(context, 'لسه في أول الطريق', 'Just getting started')
        : _sinceLine(context, months);

    // الإحصائيات من الداتا الحقيقية
    final totalExp = d.tx
        .where((x) => x.type == 'expense')
        .fold<num>(0, (v, x) => v + x.base); // (271) الأساسية
    final avgMonth = months == 0 ? totalExp : totalExp / months;

    // التحليل الشخصي
    final enough = d.tx.length >= 10 &&
        {for (final x in d.tx) x.date.substring(0, 7)}.length >= 2;
    final insights = enough ? _insights(d, a.tr.lang) : const <_Insight>[];

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('set_profile'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [

            // 1) الهيرو: حرف الاسم + الاسم + مدة الاستخدام (ضغطة = تعديل الاسم)
            IosCard(
              onTap: () => _editField(
                  context, t('set_name'), t('set_name'), s.name, n.setName),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: a.acc[0].withValues(alpha: .12),
                    ),
                    child: Text(
                      name.trim().isEmpty ? '؟' : name.trim()[0],
                      style: TextStyle(
                          fontSize: Fs.big, fontWeight: FontWeight.w700, color: a.acc[0]),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: TextStyle(
                                fontSize: Fs.title, fontWeight: FontWeight.w700, color: p.text)),
                        const SizedBox(height: 3),
                        Text(heroLine,
                            style: TextStyle(fontSize: 12.5, height: 1.4, color: p.mut)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2) الإحصائيات: 3 أعمدة بفواصل رفيعة
            IosCard(
              child: Row(
                children: [
                  _stat(context, d2a(d.tx.length),
                      _s(context, 'عملية', 'transactions')),
                  _vline(p),
                  _stat(context, '${fmtNum(totalExp)} ${s.cur}',
                      _s(context, 'إجمالي المصروف', 'Total spent')),
                  _vline(p),
                  _stat(context, '${fmtNum(avgMonth.round())} ${s.cur}',
                      _s(context, 'متوسط الشهر', 'Monthly avg')),
                ],
              ),
            ),

            // (303) الحساب والأمان: القفل والحسابات والمرتب — انتقلوا هنا من الضبط.
            IosGroupHeader(title: t('set_g_account')),
            IosGroup(rows: [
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
                value: salaryLabel,
                onTap: () => openSalary(context),
              ),
            ]),

            // (357) «المال» انتقل هنا من الضبط الرئيسي بنفس الصفوف الخمسة
            // ونفس الأفعال — الضبط الرئيسي فضل ٤ مجموعات و٦ صفوف.
            IosGroupHeader(title: t('set_g_money')),
            IosGroup(rows: [
              SettingsRow(
                icon: CupertinoIcons.creditcard_fill,
                color: a.acc[0],
                label: t('set_cur'),
                value: s.cur,
                onTap: () =>
                    showAppSheet(context, const CurrencySheet(), compact: true),
              ),
              SettingsRow(
                icon: CupertinoIcons.calendar_today,
                color: const Color(0xFF007AFF),
                label: t('set_startday'),
                value: d2a(s.startDay),
                onTap: () => editStepperSheet(context, t('set_startday'),
                    s.startDay, n.setStartDay, 1, 31, 1),
              ),
              SettingsRow(
                icon: CupertinoIcons.calendar,
                color: const Color(0xFF5AC8FA),
                label: t('set_weekstart'),
                value: wdNames(a.tr.lang, short: true)[s.weekStart.clamp(1, 7) - 1],
                onTap: () => showAppSheet(context, const WeekStartSheet(),
                    compact: true),
              ),
              SettingsRow(
                icon: CupertinoIcons.percent,
                color: const Color(0xFF34C759),
                label: titheKindOf(d.rest, s.tithe) == 'zakat'
                    ? t('set_zakat')
                    : (titheKindOf(d.rest, s.tithe) == 'custom'
                        ? t('tithe_custom_label')
                        : t('set_tithe')),
                value: fmtPct(s.tithe),
                onTap: () => showAppSheet(
                  context,
                  TitheSheet(
                    kind: titheKindOf(d.rest, s.tithe),
                    value: s.tithe,
                    onChange: (k, v) {
                      n.setRest('titheKind', k);
                      n.setTithe(v);
                    },
                  ),
                  compact: true,
                ),
              ),
              SettingsRow(
                icon: CupertinoIcons.tag_fill,
                color: const Color(0xFFFF9500),
                label: t('cat_manage'),
                value: d2a(userCats.length),
                onTap: () => openCats(context),
              ),
            ]),

            // (357) النسخ الاحتياطي: ده بابه الرئيسي — بيوصل لهَب النسخ على
            // درايف (openBackup).
            // (369) وفي باب تاني في «التنبيهات والبيانات» بيعمل حاجة تانية خالص:
            // نقل البيانات من النسخة القديمة (openTransfer). مش تكرار للنسخ.
            IosGroupHeader(title: t('bk_title')),
            IosGroup(rows: [
              SettingsRow(
                icon: CupertinoIcons.cloud_fill,
                color: const Color(0xFF5AC8FA),
                label: t('bk_title'),
                value: lastLabel,
                valueColor: staleBk ? Sem.exp : null,
                onTap: () => openBackup(context),
              ),
            ]),

            // 4) التحليل الشخصي: أقوى 3 ملاحظات من الداتا، أو كارت هادي لو البيانات قليلة
            _sec(context, _s(context, 'تحليل شخصي', 'Personal insights')),
            if (insights.isEmpty)
              IosCard(
                child: _insightRow(
                  context,
                  const _Insight(
                    icon: CupertinoIcons.lightbulb,
                    color: Color(0xFF8E8E93),
                    title: '',
                    line: '',
                    stake: 0,
                  ),
                  titleOverride:
                      _s(context, 'التحليل محتاج بيانات أكتر', 'Not enough data yet'),
                  lineOverride: _s(
                      context,
                      'سجّل عملياتك يوم بيوم — بعد أول شهرين هتلاقي هنا ملاحظات عن عاداتك',
                      'Log your transactions daily — after your first two months you will see insights about your habits here'),
                ),
              )
            else
              for (final i in insights) IosCard(child: _insightRow(context, i)),
          ],
        ),
      ),
    );
  }

  Widget _sec(BuildContext c, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x18, Sp.x4, Sp.x8),
        child: Text(title,
            style: TextStyle(
                fontSize: Fs.sub, fontWeight: FontWeight.w700, color: AppScope.of(c).pal.mut)),
      );

  Widget _vline(p) => Container(width: 1, height: 40, color: p.line);

  Widget _stat(BuildContext c, String value, String label) {
    final p = AppScope.of(c).pal;
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: Fs.small, color: p.mut)),
        ],
      ),
    );
  }

  Widget _insightRow(BuildContext c, _Insight i,
      {String? titleOverride, String? lineOverride}) {
    final p = AppScope.of(c).pal;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: i.color, borderRadius: BorderRadius.circular(Rd.m)),
          child: Icon(i.icon, size: 22, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titleOverride ?? i.title,
                  style:
                      TextStyle(fontSize: Fs.bodyL, fontWeight: FontWeight.w700, color: p.text)),
              const SizedBox(height: 3),
              Text(lineOverride ?? i.line,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: p.mut)),
            ],
          ),
        ),
      ],
    );
  }

  /// عدد شهور الاستخدام من أول عملية (0 لو مفيش عمليات)
  int _monthsUsed(AppData d) {
    if (d.tx.isEmpty) return 0;
    var first = d.tx.first.date;
    for (final x in d.tx) {
      if (x.date.compareTo(first) < 0) first = x.date;
    }
    final f = DateTime.tryParse(first);
    if (f == null) return 0;
    final now = DateTime.now();
    return (now.year - f.year) * 12 + (now.month - f.month) + 1;
  }

  String _sinceLine(BuildContext c, int months) {
    final en = AppScope.of(c).tr.lang == 'en';
    if (en) return 'Using the app for ${months == 1 ? '1 month' : '$months months'}';
    if (months <= 1) return 'بتستخدم التطبيق من شهر';
    if (months == 2) return 'بتستخدم التطبيق من شهرين';
    if (months <= 10) return 'بتستخدم التطبيق من ${d2a(months)} شهور';
    return 'بتستخدم التطبيق من ${d2a(months)} شهر';
  }

  void _editField(BuildContext context, String title, String label, String value,
      ValueChanged<String> onSave) {
    final p = AppScope.of(context).pal;
    showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(title,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
          ),
          const SizedBox(height: 14),
          _Field(label: label, value: value, onSave: onSave),
        ],
      ),
      compact: true,
    );
  }

  void editStepper(BuildContext context, String title, int value,
      ValueChanged<int> onChanged, int min, int max, int step,
      {String suffix = ''}) =>
      editStepperSheet(context, title, value, onChanged, min, max, step,
          suffix: suffix);
}

/// (286) ستيبر رقمي في شيت — مشترك بين البروفايل والإعدادات.
void editStepperSheet(BuildContext context, String title, int value,
    ValueChanged<int> onChanged, int min, int max, int step,
    {String suffix = ''}) {
  showAppSheet(
    context,
    _StepperSheet(
        title: title,
        value: value,
        onChanged: onChanged,
        min: min,
        max: max,
        step: step,
        suffix: suffix),
    compact: true,
  );
}

/// صف مضغوط بنفس ستايل الإعدادات (148)
/// ملاحظة تحليل واحدة
class _Insight {
  final IconData icon;
  final Color color;
  final String title, line;
  final num stake;
  const _Insight({
    required this.icon,
    required this.color,
    required this.title,
    required this.line,
    required this.stake,
  });
}

/// محرك الملاحظات: بيحسب من العمليات الحقيقية ويرتّب حسب الفلوس اللي على المحك.
/// أي قاعدة مش قادرة تحسب رقم حقيقي بترجع null وما بتتعرضش.
List<_Insight> _insights(AppData d, String lang) {
  final en = lang == 'en';
  final cur = d.settings.cur;
  final now = DateTime.now();
  final curP = periodOf(d.settings.startDay, now, 0);
  final prevP = periodOf(d.settings.startDay, now, -1);

  List<Tx> within(Period p) => [
        for (final t in d.tx)
          if (t.date.compareTo(p.si) >= 0 && t.date.compareTo(p.ei) <= 0) t
      ];
  final curTx = within(curP);
  final prevTx = within(prevP);

  num expOf(Iterable<Tx> l) =>
      l.where((t) => t.type == 'expense').fold<num>(0, (v, t) => v + t.base);
  num incOf(Iterable<Tx> l) =>
      l.where((t) => t.type == 'income').fold<num>(0, (v, t) => v + t.base);
  Map<String, num> byCat(Iterable<Tx> l) {
    final m = <String, num>{};
    for (final t in l) {
      if (t.type == 'expense' && t.cat.isNotEmpty) {
        m[t.cat] = (m[t.cat] ?? 0) + t.base;
      }
    }
    return m;
  }

  final out = <_Insight>[];
  final curExp = expOf(curTx);
  final curCats = byCat(curTx);
  final prevCats = byCat(prevTx);

  // R1: أكبر بند الشهر ده (ونسبته ونموه عن اللي فات)
  if (curExp > 0 && curCats.isNotEmpty) {
    final top = curCats.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final share = top.value / curExp;
    if (share >= .15) {
      final prev = prevCats[top.key] ?? 0;
      final growth = prev > 0 ? ((top.value - prev) / prev * 100).round() : null;
      final save = (top.value * .25).round();
      out.add(_Insight(
        icon: CupertinoIcons.flame_fill,
        color: const Color(0xFFFF9500),
        title: growth != null && growth >= 25
            ? (en
                ? '${top.key} - you spent $growth% more than last month'
                : '${top.key} — مصاريفك عليه زادت ${d2a('$growth%')} عن الشهر اللي فات')
            : (en
                ? '${top.key} - the category you spend most on this month'
                : '${top.key} — أكتر بند بتصرف عليه الشهر ده'),
        line: en
            ? '${(share * 100).round()}% of this month\'s spending went to it - cut it by a quarter and save about ${fmtNum(save)} $cur'
            : '${d2a('${(share * 100).round()}%')} من مصاريفك الشهر ده رايحة لبند ${top.key} · لو قللته الربع توفر حوالي ${fmtNum(save)} $cur',
        stake: top.value,
      ));
    }
  }

  // R2: أغلى يوم في الأسبوع (على الشهرين عشان العيّنة تكفي)
  {
    final byDay = <int, List<num>>{};
    for (final t in [...curTx, ...prevTx]) {
      if (t.type != 'expense') continue;
      final dt = DateTime.tryParse(t.date);
      if (dt == null) continue;
      (byDay[dt.weekday] ??= []).add(t.amt);
    }
    if (byDay.length >= 3) {
      final avgs = {
        for (final e in byDay.entries)
          e.key: e.value.fold<num>(0, (v, x) => v + x) / e.value.length
      };
      final topDay = avgs.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final others = avgs.entries.where((e) => e.key != topDay.key).toList();
      final otherAvg =
          others.fold<num>(0, (v, e) => v + e.value) / (others.isEmpty ? 1 : others.length);
      final mult = otherAvg > 0 ? topDay.value / otherAvg : 0;
      final samples = byDay[topDay.key]!.length;
      if (mult >= 1.5 && samples >= 3) {
        final dayName = wdNames(lang)[topDay.key - 1];
        final m = mult >= 10 || mult == mult.roundToDouble()
            ? mult.round().toString()
            : mult.toStringAsFixed(1);
        out.add(_Insight(
          icon: CupertinoIcons.calendar_today,
          color: const Color(0xFF007AFF),
          title: en
              ? '$dayName - the day you spend most'
              : '$dayName — أغلى يوم بتصرف فيه',
          line: en
              ? 'You spend about ${m}x what a normal day costs you - try a cap for that day'
              : 'بتصرف فيه حوالي ${d2a('$m×')} قد اليوم العادي عندك · جرّب تحط سقف لليوم ده',
          stake: byDay[topDay.key]!.fold<num>(0, (v, x) => v + x),
        ));
      }
    }
  }

  // R3: معدل التوفير مقارنة بالشهر اللي فات
  {
    final inc = incOf(curTx);
    final prevInc = incOf(prevTx);
    if (inc > 0) {
      final rate = (inc - curExp) / inc * 100;
      final prevRate = prevInc > 0 ? (prevInc - expOf(prevTx)) / prevInc * 100 : null;
      if (rate >= 0) {
        out.add(_Insight(
          icon: CupertinoIcons.arrow_up_right_circle_fill,
          color: const Color(0xFF34C759),
          title: en
              ? 'You saved ${rate.round()}% of your income this month'
              : 'وفرت ${d2a('${rate.round()}%')} من دخلك الشهر ده',
          line: prevRate == null
              ? (en
                  ? 'Your first month where income covered spending with some left over - keep going'
                  : 'أول شهر دخلك يغطّي مصاريفك ويفضل منه فلوس · كمّل كده')
              : (rate >= prevRate
                  ? (en
                      ? 'Better than last month, when you saved ${prevRate.round()}% - keep going'
                      : 'أحسن من الشهر اللي فات (وفرت فيه ${d2a('${prevRate.round()}%')} من دخلك) · كمّل كده')
                  : (en
                      ? 'Less than last month, when you saved ${prevRate.round()}%'
                      : 'أقل من الشهر اللي فات (وفرت فيه ${d2a('${prevRate.round()}%')} من دخلك)')),
          stake: inc - curExp,
        ));
      } else {
        final diff = curExp - inc;
        out.add(_Insight(
          icon: CupertinoIcons.arrow_down_right_circle_fill,
          color: const Color(0xFFFF3B30),
          title: en ? 'You spent more than you earned' : 'صرفت أكتر من دخلك الشهر ده',
          line: en
              ? 'By ${fmtNum(diff)} $cur - check your top category above'
              : 'بفرق ${fmtNum(diff)} $cur · راجع أكبر بند فوق',
          stake: diff,
        ));
      }
    }
  }

  // R4: أكبر مصروف واحد الشهر ده
  {
    Tx? mx;
    for (final t in curTx) {
      if (t.type != 'expense') continue;
      if (mx == null || t.amt > mx.amt) mx = t;
    }
    if (mx != null) {
      final dt = DateTime.tryParse(mx.date);
      final when = dt == null
          ? ''
          : (en
              ? ' on ${dt.day} ${monthNames('en', short: true)[dt.month - 1]}'
              : ' يوم ${d2a(dt.day)} ${monthNames('ar', short: true)[dt.month - 1]}');
      out.add(_Insight(
        icon: CupertinoIcons.tag_fill,
        color: const Color(0xFFFF3B30),
        title: en
            ? 'Biggest single expense: ${fmtNum(mx.amt)} $cur'
            : 'أكبر مصروف لوحده: ${fmtNum(mx.amt)} $cur',
        line: (en ? 'went to ${mx.cat}$when' : 'راح على بند ${mx.cat}$when'),
        stake: mx.amt,
      ));
    }
  }

  // R5: بند اختفى أو قلّ كتير (ملاحظة إيجابية)
  {
    MapEntry<String, num>? best;
    for (final e in prevCats.entries) {
      final now0 = curCats[e.key] ?? 0;
      if (e.value >= 100 && e.value >= now0 * 2) {
        if (best == null || (e.value - now0) > (best.value - (curCats[best.key] ?? 0))) {
          best = e;
        }
      }
    }
    if (best != null) {
      final now0 = curCats[best.key] ?? 0;
      final saved = best.value - now0;
      out.add(_Insight(
        icon: CupertinoIcons.chart_pie_fill,
        color: const Color(0xFF30B0C7),
        title: en
            ? '${best.key} - you spent much less on it this month'
            : '${best.key} — مصاريفك عليه قلّت كتير الشهر ده',
        line: en
            ? 'From ${fmtNum(best.value)} down to ${fmtNum(now0)} $cur - that is ${fmtNum(saved)} $cur saved'
            : 'من ${fmtNum(best.value)} لـ ${fmtNum(now0)} $cur · يعني وفّرت ${fmtNum(saved)} $cur',
        stake: saved,
      ));
    }
  }

  out.sort((a, b) => b.stake.compareTo(a.stake));
  return out.take(3).toList();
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
          borderRadius: BorderRadius.circular(Rd.l),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.l),
          borderSide: BorderSide(color: p.line),
        ),
      ),
    );
  }
}

/// شيت العشور والزكاة (191): مقسوم 3 (عشور 10 | زكاة 2.5 | مخصص)، القيمة كبيرة،
/// وفي المخصص ستيبر − | + بخطوة 0.5. الاختيار بيتطبق فوراً (زي باقي الإعدادات)
/// وزر تمام بيقفل. القيمة القديمة (10 مثلاً) بتظهر على قسم العشور من غير ترحيل.
class TitheSheet extends StatefulWidget {
  final String kind;
  final num value;
  final void Function(String kind, num value) onChange;
  const TitheSheet({required this.kind, required this.value, required this.onChange});

  @override
  State<TitheSheet> createState() => TitheSheetState();
}

class TitheSheetState extends State<TitheSheet> {
  late String _k = widget.kind;
  late num _v = widget.value;

  void _set(String k, num v) {
    setState(() {
      _k = k;
      _v = v;
    });
    widget.onChange(k, v);
  }

  void _bump(double d) {
    final n = (((_v + d) * 2).round() / 2).clamp(0.0, 100.0);
    if (n == _v) return;
    _set('custom', n);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final seg = <(String, String, num?)>[
      ('tithe', '${t('tithe_kind_tithe')} ${fmtPct(10)}', 10),
      ('zakat', '${t('tithe_kind_zakat')} ${fmtPct(2.5)}', 2.5),
      ('custom', t('tithe_kind_custom'), null),
    ];
    Widget half(IconData i, double d, bool on) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: on ? () => _bump(d) : null,
            child: Opacity(
              opacity: on ? 1 : .35,
              child: SizedBox(
                height: 40,
                child: Center(child: Icon(i, size: 20, color: p.text)),
              ),
            ),
          ),
        );
    final kindLabel = t('tithe_kind_$_k');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('tithe_title'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(Sp.x2),
          decoration: BoxDecoration(color: p.inp, borderRadius: BorderRadius.circular(9)),
          child: Row(
            children: [
              for (final e in seg)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => e.$3 == null ? _set('custom', _v) : _set(e.$1, e.$3!),
                    child: Container(
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _k == e.$1 ? p.panel.withValues(alpha: 1) : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(e.$2,
                            style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: _k == e.$1 ? FontWeight.w700 : FontWeight.w500,
                                color: p.text)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(fmtPct(_v),
              style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: a.acc[0])),
        ),
        const SizedBox(height: 2),
        Center(
          child: Text(t('tithe_of_income').replaceFirst('{k}', _k == 'custom' ? t('tithe_custom_label') : kindLabel),
              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
        ),
        if (_k == 'custom') ...[
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 156,
              decoration: BoxDecoration(color: p.inp, borderRadius: BorderRadius.circular(Rd.s)),
              child: Row(
                children: [
                  half(CupertinoIcons.minus, -0.5, _v > 0),
                  Container(width: .5, height: 22, color: p.line),
                  half(CupertinoIcons.add, 0.5, _v < 100),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(t('tithe_step').replaceFirst('{s}', fmtPctNum(0.5)),
                style: TextStyle(fontSize: Fs.small, color: p.mut)),
          ),
        ],
        const SizedBox(height: 16),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.pop(context),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: a.acc[0], borderRadius: BorderRadius.circular(Rd.l)),
            child: Text(t('ok'),
                style: const TextStyle(
                    fontSize: Fs.title, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

/// شيت قيمة واحدة بستايل iOS (190): العنوان مرة واحدة، القيمة كبيرة في النص،
/// ستيبر مقسوم مدوّر (− | +) وزر تمام. القيمة محلية للشيت فبتتحدّث قدام عينه،
/// وبتتطبق على طول عن طريق onChanged. الأرقام بإعداد شكل الأرقام (d2a).
class _StepperSheet extends StatefulWidget {
  final String title;
  final int value, min, max, step;
  final String suffix;
  final ValueChanged<int> onChanged;
  const _StepperSheet({
    required this.title,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.step,
    this.suffix = '',
  });

  @override
  State<_StepperSheet> createState() => _StepperSheetState();
}

class _StepperSheetState extends State<_StepperSheet> {
  late int _v = widget.value;

  void _bump(int d) {
    final n = (_v + d).clamp(widget.min, widget.max).toInt();
    if (n == _v) return;
    setState(() => _v = n);
    widget.onChanged(n);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    Widget half(IconData i, int d, bool on) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: on ? () => _bump(d) : null,
            child: Opacity(
              opacity: on ? 1 : .35,
              child: SizedBox(
                height: 40,
                child: Center(child: Icon(i, size: 20, color: p.text)),
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(widget.title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(d2a('$_v${widget.suffix}'),
              style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: a.acc[0])),
        ),
        const SizedBox(height: 14),
        Center(
          child: Container(
            width: 156,
            decoration: BoxDecoration(color: p.inp, borderRadius: BorderRadius.circular(Rd.s)),
            child: Row(
              children: [
                half(CupertinoIcons.minus, -widget.step, _v > widget.min),
                Container(width: .5, height: 22, color: p.line),
                half(CupertinoIcons.add, widget.step, _v < widget.max),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.pop(context),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: a.acc[0], borderRadius: BorderRadius.circular(Rd.l)),
            child: Text(t('ok'),
                style: const TextStyle(
                    fontSize: Fs.title, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

/// شيت اختيار العملة (181): عجلة iOS فيها العلم + الاسم الكامل + الرمز لكل عملة
/// من kCurrencies. الاختيار بيتطبق أول ما العجلة توقف على سطر (ستايل iOS).
/// الرمز المختصر هو اللي بيتخزن (زي ج.م)، فشكل الفلوس في التطبيق مابيتكسرش.
class CurrencySheet extends ConsumerStatefulWidget {
  const CurrencySheet();

  @override
  ConsumerState<CurrencySheet> createState() => CurrencySheetState();
}

class CurrencySheetState extends ConsumerState<CurrencySheet> {
  late final FixedExtentScrollController _c;

  int _initial() {
    final cur = ref.read(appProvider).settings.cur;
    final i = kCurrencies.indexWhere((c) => c.sym == cur || c.code == cur);
    return i < 0 ? 0 : i;
  }

  @override
  void initState() {
    super.initState();
    _c = FixedExtentScrollController(initialItem: _initial());
  }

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
    final ar = a.tr.isAr;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(t('set_cur'),
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 200,
          child: CupertinoPicker(
            scrollController: _c,
            itemExtent: 42,
            onSelectedItemChanged: (i) =>
                ref.read(appProvider.notifier).setCur(kCurrencies[i].sym),
            children: [
              for (final c in kCurrencies)
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(c.flag, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Text(ar ? c.nameAr : c.nameEn,
                          style: TextStyle(
                              fontSize: Fs.title,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                      const SizedBox(width: 8),
                      Text(c.sym, style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
