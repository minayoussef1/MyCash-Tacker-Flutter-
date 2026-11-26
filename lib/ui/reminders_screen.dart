import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notify/reminders.dart';
import '../core/theme/app_icons.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'widgets.dart';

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
                decoration: BoxDecoration(color: Sem.exp, borderRadius: BorderRadius.circular(10)),
                child: Text('$near',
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
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(t('bell_empty'), textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          ),
        for (final it in items)
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              remRoute.value = (it.to, it.ref);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.title, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        Text(it.body, style: TextStyle(fontSize: 12, color: p.mut)),
                        Text(when(it.at), style: TextStyle(fontSize: 11, color: a.acc[0])),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: p.mut),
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
    final sm = ScaffoldMessenger.of(context);

    Widget switchRow(String label, bool v, ValueChanged<bool> f) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: p.text))),
              Switch(value: v, activeColor: a.acc[0], onChanged: f),
            ],
          ),
        );

    Widget btn(String l, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Text(l, style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
        );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.text, size: 20),
                  ),
                  Expanded(
                    child: Text('🔔 ${t('set_reminders')}',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    switchRow(t('rem_enable'), r.on, (v) async {
                      if (v) {
                        final ok = await Reminders.requestPermission();
                        if (!ok) {
                          sm.showSnackBar(SnackBar(content: Text(t('rem_denied'))));
                          return;
                        }
                        sm.showSnackBar(SnackBar(content: Text(t('rem_enabled'))));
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
                            final x = await showTimePicker(context: context, initialTime: init);
                            if (x != null) {
                              put(r.copy(
                                  time:
                                      '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}'));
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(t('rem_time'), style: TextStyle(color: p.mut)),
                                ),
                                Text(r.time,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: a.acc[0])),
                              ],
                            ),
                          ),
                        ),
                      switchRow(t('rem_due'), r.due, (v) => put(r.copy(due: v))),
                      btn('🔔 ${t('rem_test')}', () => Reminders.showNow(t('app_name'), t('rem_test_body'))),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(t('rem_hint'), style: TextStyle(fontSize: 12, color: p.mut, height: 1.7)),
            ],
          ),
        ),
      ),
    );
  }
}
