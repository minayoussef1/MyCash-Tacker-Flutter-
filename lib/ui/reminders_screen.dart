import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../core/logic/daily_questions.dart';
import '../core/notify/reminders.dart';
import '../core/theme/app_icons.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'settings_screen.dart' show SettingsRow, DailyQSheet;
import 'stack_menu.dart';
import 'wheel_pickers.dart';
import 'widgets.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';

void openReminders(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const RemindersScreen()));

/// جرس الإشعارات في الرئيسية: بيظهر لما التذكيرات مفعّلة
class BellButton extends ConsumerWidget {
  const BellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final p = a.pal;
    final d = ref.watch(appProvider);
    if (!RemPrefs.from(d.rest).on) return const SizedBox.shrink();
    final now = DateTime.now();
    final near = remItems(d, a.tr, now)
        .where((x) => !x.key.startsWith('daily') && x.at.isBefore(now.add(const Duration(days: 2))))
        .length;
    return GestureDetector(
      onTap: () => showAppSheet(context, const _BellSheet()),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              shape: BoxShape.circle,
              border: Border.all(color: p.line),
              boxShadow: [BoxShadow(color: p.shadowColor, blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Center(child: PngIcon('bell', size: 24, color: p.text)),
          ),
          if (near > 0)
            Positioned(
              top: -3,
              left: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: Sem.exp, borderRadius: BorderRadius.circular(Rd.s)),
                child: Text(d2a(near),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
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
    final items = remItems(d, a.tr, now)
        .where((x) => !x.key.startsWith('daily') && x.at.isBefore(now.add(const Duration(days: 8))))
        .toList();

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
          child: Text('🔔 ${t('bell_title')}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          EmptyState(a: a, icon: CupertinoIcons.bell, title: t('bell_empty')),
        for (final it in items)
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              remRoute.value = (it.to, it.ref);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: Sp.x8),
              padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x10),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.title, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        Text(it.body, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                        Text(when(it.at), style: TextStyle(fontSize: Fs.cap, color: a.acc[0])),
                      ],
                    ),
                  ),
                  // (322) CupertinoButton بدل IconButton
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44),
                    child: Icon(CupertinoIcons.xmark, size: 18, color: p.mut),
                    onPressed: () {
                      final cur = d.rest['remDone'];
                      final m = cur is Map ? Map<String, dynamic>.from(cur) : <String, dynamic>{};
                      m[it.key] = 1;
                      ref.read(appProvider.notifier).setRest('remDone', m);
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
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
    final sm = Overlay.of(context, rootOverlay: true);

    Widget switchRow(String label, bool v, ValueChanged<bool> f) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.x4),
          child: Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: p.text))),
              IosSwitch(value: v, onChanged: f),
            ],
          ),
        );

    Widget btn(String l, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(top: Sp.x10),
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
                border: Border.all(color: p.line),
              ),
              child: Text(l,
                  style: TextStyle(
                      fontWeight: FontWeight.w800, fontSize: Fs.bodyL, color: p.text)),
            ),
          ),
        );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, Sp.x30),
            children: [
              IosSubHeader(title: t('set_reminders')),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    switchRow(t('rem_enable'), r.on, (v) async {
                      if (v) {
                        final ok = await Reminders.requestPermission();
                        if (!ok) {
                          toastOv(sm, t('rem_denied'));
                          if (context.mounted) {
                            showAppSheet(context,
                                const _NotifHelp(kind: NotifTest.blocked));
                          }
                          return;
                        }
                        toastOv(sm, t('rem_enabled'));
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
                      btn('🔔 ${t('rem_test')}', () async {
                        final res = await Reminders.test(
                            t('app_name'), t('rem_test_body'));
                        if (res == NotifTest.ok) {
                          toastOv(sm, t('rem_t_ok'), ok: true);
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
                    onTap: () => showAppSheet(context, DailyQSheet(edit: q)),
                  ),
                SettingsRow(
                  icon: CupertinoIcons.plus_circle_fill,
                  color: const Color(0xFF34C759),
                  label: t('dq_add'),
                  onTap: () => showAppSheet(context, const DailyQSheet()),
                ),
              ]),

            ],
          ),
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
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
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
          GestureDetector(
            onTap: () async {
              Navigator.pop(context);
              await ph.openAppSettings();
            },
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: a.acc[0],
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
