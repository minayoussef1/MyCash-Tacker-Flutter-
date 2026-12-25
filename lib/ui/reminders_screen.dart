import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../core/logic/daily_questions.dart';
import '../core/models/models.dart';
import '../core/notify/bell_rows.dart';
import '../core/notify/reminders.dart';
import '../core/sms/sms_ask.dart';
import '../core/theme/app_icons.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart' show noAnim;
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'settings_screen.dart' show SettingsRow, DailyQSheet;
import 'sms_ask_row.dart';
import 'stack_menu.dart';
import 'wheel_pickers.dart';
import 'widgets.dart';
import 'kit.dart';
import 'digit_roll.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

void openReminders(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const RemindersScreen()));

/// (550) نبضة الجرس: كل زيادة في القيمة = نبضة واحدة. الكارت اللي بيطير من
/// سكشن «الجاي قريب» بيزوّدها لما يبقى في الهوا.
final ValueNotifier<int> bellPulse = ValueNotifier(0);

/// (550) مكان الجرس في الهيدر.
final GlobalKey bellAnchor = GlobalKey();

/// (551) زاوية دقّة الجرس: ±٦ درجات.
const double kBellSwingDeg = 6;

/// تحويل الدرجات لراديان للرسم.
double bellSwingRadians(double deg) => deg * math.pi / 180;

/// (551) لفّة رقم البادج: ١٨٠ms.
const int kBadgeRollMs = 180;

/// جرس الإشعارات في الرئيسية: بيظهر لما التذكيرات مفعّلة
class BellButton extends ConsumerStatefulWidget {
  /// (392) bare = من غير دايرته: بيتحط جوه كبسولة الهيدر بدل ما يبقى دايرة لوحده.
  final bool bare;

  /// (529bc) always = يبان حتى لو التذكيرات مقفولة، لأن الهيدر الجديد فيه
  /// دايرة جرس ثابتة، والشيت نفسه بيشرح إن مفيش حاجة.
  final bool always;
  const BellButton({super.key, this.bare = false, this.always = false});

  @override
  ConsumerState<BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends ConsumerState<BellButton>
    with TickerProviderStateMixin {
  // (551) البادج: ٣٠٠ms، بيدخل من ٠٫٦ لـ١٫١٥ ويرجع ١ بمنحنى مرن.
  // بيبدأ على ١ عشان البادج الواقف يترسم بحجمه الطبيعي مش ٠٫٦.
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300), value: 1);
  late final Animation<double> _badge = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween<double>(begin: .6, end: 1.15)
            .chain(CurveTween(curve: const Cubic(0.2, 1.6, 0.35, 1))),
        weight: 45),
    TweenSequenceItem(
        tween: Tween<double>(begin: 1.15, end: 1)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 55),
  ]).animate(_pulse);

  // (551) دقّة الجرس: ٠ → ٦ → -٦ → ٠ في ٢٤٠ms، easeInOut، وترجع صفر.
  late final AnimationController _swing = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240));
  late final Animation<double> _deg = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 0, end: kBellSwingDeg), weight: 25),
    TweenSequenceItem(tween: Tween<double>(begin: kBellSwingDeg, end: -kBellSwingDeg), weight: 50),
    TweenSequenceItem(tween: Tween<double>(begin: -kBellSwingDeg, end: 0), weight: 25),
  ]).animate(CurvedAnimation(parent: _swing, curve: Curves.easeInOut));
  int _seen = 0;

  /// (551) مقاس رقم البادج بنص عادي — نفس مقاس ٥٥٠ بالظبط، واللف جوّه.
  static const TextStyle _numStyle =
      TextStyle(color: Colors.white, fontSize: Fs.p10, fontWeight: FontWeight.w800);
  double _numW = 0;
  double _numH = 0;

  @override
  void initState() {
    super.initState();
    _seen = bellPulse.value;
    bellPulse.addListener(_bump);
  }

  void _bump() {
    if (bellPulse.value == _seen) return;
    _seen = bellPulse.value;
    if (noAnim) return;
    _pulse.forward(from: 0);
    _swing.forward(from: 0);
  }

  @override
  void dispose() {
    bellPulse.removeListener(_bump);
    _pulse.dispose();
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final d = ref.watch(appProvider);
    if (!RemPrefs.from(d.rest).on && !widget.always) {
      return const SizedBox.shrink();
    }
    final now = DateTime.now();
    // (555) البادج بيعدّ صفوف الجرس نفسها: رقم حقيقي مش تقدير.
    final near = bellRows(d, a.tr, now).length;
    // المقاس بيتقاس بالخط الفعلي (نفس اللي النص بيرثه)، مش بخط المنصة.
    final numStyle = DefaultTextStyle.of(context).style.merge(_numStyle);
    final tp = TextPainter(
        text: TextSpan(text: d2a(near), style: numStyle),
        textDirection: TextDirection.ltr)
      ..layout();
    _numW = tp.width;
    _numH = tp.height;
    return GestureDetector(
      onTap: () => showAppSheet(context, const _BellSheet()),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            // (550) مثبّت الجرس في الهيدر.
            key: widget.always ? bellAnchor : null,
            width: widget.bare ? 44 : 48,
            height: widget.bare ? 44 : 48,
            decoration: widget.bare
                ? null
                : BoxDecoration(
                    color: iosSurfaceOf(p),
                    shape: BoxShape.circle,

                  ),
            // (551) الجرس بيدق ±٦ درجات ويرجع — الحركة على الأيقونة نفسها،
            // والباج ثابت في مكانه.
            child: Center(
              child: AnimatedBuilder(
                animation: _deg,
                builder: (c, w) => Transform.rotate(
                  angle: bellSwingRadians(_deg.value),
                  child: w,
                ),
                child: AppIcon('bell', size: 24, color: p.text),
              ),
            ),
          ),
          if (near > 0)
            Positioned(
              top: -3,
              left: -3,
              // (551) البادج بيدخل/بينبض بحركة مرنة، والرقم بيلف لو اتغيّر.
              // اللف محصور جوّه مقاس النص العادي، فشكل البادج زي ٥٥٠ بالحرف.
              child: AnimatedBuilder(
                animation: _badge,
                builder: (c, w) => Transform.scale(scale: _badge.value, child: w),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: Sem.exp, borderRadius: BorderRadius.circular(Rd.s)),
                  child: ClipRect(
                    child: SizedBox(
                      width: _numW,
                      height: _numH,
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: 0,
                        maxWidth: double.infinity,
                        minHeight: 0,
                        maxHeight: double.infinity,
                        child: DigitRoll(
                            text: d2a(near),
                            ms: kBadgeRollMs,
                            style: _numStyle),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BellSheet extends ConsumerWidget {
  const _BellSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // (555) قايمة واحدة: تجديدات + رسايل بنك + تذكيرات، مرتّبة بالوقت.
    final items = bellRows(d, a.tr, now);
    // (557) اقتراح المصدر كان آخر كارت «حساباتك» في الرئيسية، والكارت ده
    // خرج. مكانه الطبيعي الجرس: هو الحاجة الوحيدة في التطبيق اللي بتقول
    // «فيه رقم بيبعتلك فلوس، تسجّله كمصدر؟».
    final asks = SmsAsk.all(d);

    String when(DateTime at) {
      final dd = DateTime(at.year, at.month, at.day).difference(today).inDays;
      if (dd <= 0) return t('today');
      if (dd == 1) return t('sub_tomorrow');
      return t('sub_in').replaceFirst('{n}', '$dd');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.bell_fill, size: Fs.p18, color: p.text),
              const SizedBox(width: 7),
              Text(t('bell_title'),
                  style: TextStyle(
                      fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty && asks.isEmpty)
          EmptyState(a: a, icon: CupertinoIcons.bell, title: t('bell_empty'))
        else
          // (555) زي القوايم المجمّعة في iOS: الشيت خلفيته رمادية مجمّعة
          // والصفوف بيضة بخط شعرة بينها — عكس اللي كان (صفوف رمادية على
          // شيت أبيض)، وده اللي مينا علّم عليه.
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Column(children: [
              if (asks.isNotEmpty)
                SmsAskRow(
                    who: '${asks.first['s'] ?? ''}', topDivider: false),
              if (asks.isNotEmpty && items.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: Sp.x16),
                  child: Container(
                    height: 1 / MediaQuery.of(context).devicePixelRatio,
                    color: p.line,
                  ),
                ),
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: Sp.x16),
                    child: Container(
                      height: 1 / MediaQuery.of(context).devicePixelRatio,
                      color: p.line,
                    ),
                  ),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    remRoute.value = (items[i].to, items[i].ref);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x16, vertical: Sp.x12),
                    child: Row(
                      children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(items[i].title,
                                style: TextStyle(
                                    fontWeight: FontWeight.w700, color: p.text)),
                            if (items[i].body.isNotEmpty)
                              Text(items[i].body,
                                  style: TextStyle(
                                      fontSize: Fs.small, color: p.mut)),
                            Text(when(items[i].at),
                                style: TextStyle(
                                    fontSize: Fs.cap, color: a.acc[0])),
                          ],
                        ),
                      ),
                      // (322) CupertinoButton بدل IconButton
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        child: Icon(CupertinoIcons.xmark, size: 18, color: p.mut),
                        onPressed: () => _dismissRow(ref, d, items[i]),
                      ),
                      ],
                    ),
                  ),
                ),
              ],
            ]),
          ),
      ],
    );
  }

  /// (555) × على أي صف بيشيله من القايمة. لكل نوع طريقته:
  /// رسالة بنك = تتشال من الانتظار وتتسجل متشافتة، والتجديد = يتسجل snooze
  /// لنفس الدورة (نفس سلوك السحب اللي كان)، والباقي = remDone بالمفتاح.
  void _dismissRow(WidgetRef ref, AppData d, BellRow row) {
    final n = ref.read(appProvider.notifier);
    if (row.to == 'sms') {
      n.smsDismiss(row.ref);
      return;
    }
    final cur = d.rest['remDone'];
    final m = cur is Map ? Map<String, dynamic>.from(cur) : <String, dynamic>{};
    m[row.key] = 1;
    n.setRest('remDone', m);
    if (row.to == 'sub' && row.next.isNotEmpty) {
      final raw = d.rest['renewSnooze'];
      final s = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      s[row.ref] = row.next;
      n.setRest('renewSnooze', s);
    }
  }
}

/// إعدادات التذكيرات
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final r = RemPrefs.from(d.rest);
    final n = ref.read(appProvider.notifier);
    void put(RemPrefs x) => n.setRest('rem', x.toJson());

    Widget switchRow(String label, bool v, ValueChanged<bool> f) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.x4),
          child: Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: p.text))),
              IosSwitch(value: v, onChanged: f),
            ],
          ),
        );

    Widget btn(String l, VoidCallback f, {IconData? icon}) => Padding(
          padding: const EdgeInsets.only(top: Sp.x10),
          child: PressDim(
            onTap: f,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 17, color: p.text),
                    const SizedBox(width: 7),
                  ],
                  Text(l,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: Fs.bodyL,
                          color: p.text)),
                ],
              ),
            ),
          ),
        );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('set_reminders'),
          // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, Sp.x30),
          children: [
            IosCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  switchRow(t('rem_enable'), r.on, (v) async {
                    if (v) {
                      final ok = await Reminders.requestPermission();
                      if (!ok) {
                        // (417) شيت المساعدة نفسه بيقول الإذن مرفوض،
                        // فمفيش رسالة تانية وراه.
                        if (context.mounted) {
                          showAppSheet(context,
                              const _NotifHelp(kind: NotifTest.blocked));
                        }
                        return;
                      }
                    }
                    put(r.copy(on: v));
                  }),
                  if (r.on) ...[
                    Divider(color: p.line),
                    switchRow(t('rem_daily'), r.daily, (v) => put(r.copy(daily: v))),
                    if (r.daily)
                      GestureDetector(
                        onTap: () async {
                          final tp = r.time.split(':');
                          final init = TimeOfDay(
                              hour: int.tryParse(tp[0]) ?? 21,
                              minute: int.tryParse(tp.length > 1 ? tp[1] : '') ?? 0);
                          final x = await pickTimeWheel(context, initial: init);
                          if (x != null) {
                            put(r.copy(
                                time:
                                    '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}'));
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Sp.x8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(t('rem_time'), style: TextStyle(color: p.mut)),
                              ),
                              Text(r.time,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: Fs.bodyL,
                                      color: a.acc[0])),
                            ],
                          ),
                        ),
                      ),
                    switchRow(t('rem_due'), r.due, (v) => put(r.copy(due: v))),
                    // (439) لو إذن التنبيهات بالظبط مش ممنوح، التذكير بيشتغل
                    // بـsetAndAllowWhileIdle وممكن يتأخر. الزرار ده بيفتح
                    // صفحة الإذن بدل ما يفضل ي drift في السكوت.
                    const _ExactAlarmRow(),
                    btn(t('rem_test'), icon: CupertinoIcons.bell, () async {
                      final res = await Reminders.test(
                          t('app_name'), t('rem_test_body'));
                      if (res == NotifTest.ok) {
                      } else if (context.mounted) {
                        showAppSheet(context, _NotifHelp(kind: res));
                      }
                    }),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(t('rem_hint'), style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.7)),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x6),
              child: Text(t('dq_sec'),
                  style: TextStyle(
                      fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: p.text)),
            ),
            // (311) P3-10: الشرح قبل صف الإضافة، والفراغ اللي تحته اتقلل
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
              child: Text(t('dq_sec_hint'),
                  style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.7)),
            ),
            IosGroup(rows: [
              for (final q in dailyQuestions(d))
                SettingsRow(
                  icon: CupertinoIcons.question_circle_fill,
                  color: const Color(0xFFA56E3C),
                  label: q.q,
                  sub: '${fmtNum(q.amt)} ${d.settings.cur} · ${q.cat}',
                  value: q.on ? t('set_on') : t('set_off'),
                  // (439) شيت على ارتفاع محتواه: عايم بزوايا مدوّرة كلها،
                  // من غير ثلث فاضي تحته ومن غير سكرول. لو المحتوى كبر
                  // بيسقف عند 92% وبيسكرول من هناك (compact بيعمل ده).
                  showChevron: false,
                  onTap: () => showAppSheet(context, DailyQSheet(edit: q),
                      grouped: true, compact: true),
                ),
              SettingsRow(
                icon: CupertinoIcons.plus_circle_fill,
                color: Sys.incomeLight,
                label: t('dq_add'),
                showChevron: false,
                onTap: () => showAppSheet(context, const DailyQSheet(),
                    grouped: true, compact: true),
              ),
            ]),

          ],
        ),
      ),
    );
  }
}

/// رسالة واضحة لما اختبار الإشعار مايطلعش، مع زرار فتح إعدادات التطبيق
class _NotifHelp extends StatelessWidget {
  final NotifTest kind;
  const _NotifHelp({required this.kind});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final key = switch (kind) {
      NotifTest.denied => 'rem_t_denied',
      NotifTest.blocked => 'rem_t_blocked',
      NotifTest.channelOff => 'rem_t_chan',
      NotifTest.hidden => 'rem_t_hidden',
      _ => 'rem_t_err',
    };
    final settings = kind != NotifTest.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('rem_t_title'),
              style: TextStyle(
                  fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 10),
        Text(t(key),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.bodyS, height: 1.6, color: p.text)),
        if (kind == NotifTest.error && Reminders.lastError.isNotEmpty) ...[
          const SizedBox(height: 8),
          SelectableText(Reminders.lastError,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: Fs.cap, color: p.mut)),
        ],
        const SizedBox(height: 14),
        if (settings)
          PressDim(
            onTap: () async {
              Navigator.pop(context);
              await ph.openAppSettings();
            },
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accentFill(a.acc[0]),
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('rem_open_set'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: Fs.bodyL)),
            ),
          ),
      ],
    );
  }
}


/// (439) صف إذن التنبيهات بالظبط: بيظهر بس لما الإذن مش ممنوح.
class _ExactAlarmRow extends StatefulWidget {
  const _ExactAlarmRow();

  @override
  State<_ExactAlarmRow> createState() => _ExactAlarmRowState();
}

class _ExactAlarmRowState extends State<_ExactAlarmRow> {
  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    if (Reminders.exactOk) return const SizedBox.shrink();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Reminders.askExact();
        if (mounted) setState(() {});
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Sp.x8),
        child: Row(
          children: [
            Icon(CupertinoIcons.time, size: Fs.title, color: const Color(0xFFFF9F0A)),
            const SizedBox(width: Sp.x8),
            Expanded(
              child: Text(t('rem_exact'),
                  style: TextStyle(fontSize: Fs.bodyS, color: p.text)),
            ),
            Icon(chevIconOf(context, start: false), size: Ic.chev, color: p.mut),
          ],
        ),
      ),
    );
  }
}
