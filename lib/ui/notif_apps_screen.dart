import 'dart:convert';
import '../core/sms/sms_unread.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notif/notif_bridge.dart';
import '../core/notif/notif_capture.dart';
import '../core/notif/notif_sources.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'widgets.dart';

/// اختيار التطبيقات اللي إشعاراتها بتتحوّل لاقتراحات.
/// القائمة بتبني نفسها من الإشعارات اللي وصلت فعلًا، فمفيش أي صلاحية زيادة
/// ومفيش سؤال عن كل تطبيقات الموبايل.
class NotifAppsScreen extends ConsumerWidget {
  const NotifAppsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final apps = NotifSources.known(d);
    final picked = NotifSources.selected(d);
    final all = picked == null;

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              IosSubHeader(title: t('notif_apps_title')),
              IosCard(
                child: Text(t('notif_apps_all_sub'),
                    style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
              ),
              const _AccessCard(),
              IosCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('notif_on_t'),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: p.text)),
                          const SizedBox(height: 3),
                          Text(t('notif_on_s'),
                              style: TextStyle(
                                  fontSize: 12, color: p.mut, height: 1.6)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    IosSwitch(
                      value: NotifCapture.isOn(d),
                      haptic: false,
                      onChanged: (v) => NotifCapture.setOn(n, v),
                    ),
                  ],
                ),
              ),
              IosGroup(rows: [
                _Row(
                  title: t('notif_apps_all'),
                  letter: null,
                  icon: null,
                  on: all,
                  onTap: () {
                    NotifSources.setAll(n);
                    NotifCapture.pushConfig(ref.read(appProvider));
                  },
                ),
              ]),
              if (apps.isEmpty)
                IosCard(
                  child: Column(
                    children: [
                      Icon(CupertinoIcons.bell, size: 26, color: p.mut),
                      const SizedBox(height: 8),
                      Text(t('notif_apps_empty'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: p.mut, height: 1.6)),
                      const SizedBox(height: 6),
                      Text(t('notif_apps_hint'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                    ],
                  ),
                )
              else ...[
                const SizedBox(height: 4),
                IosSubHeader(title: t('notif_apps_pick')),
                IosGroup(rows: [
                  for (final app in apps)
                    _Row(
                      title: app.name,
                      letter: app.name.isEmpty ? '?' : app.name.characters.first,
                      icon: app.icon,
                      on: picked != null && picked.contains(app.pkg),
                      onTap: () {
                        final next = {...?picked};
                        if (all) {
                          NotifSources.setPicked(n, [app.pkg]);
                          NotifCapture.pushConfig(ref.read(appProvider));
                          return;
                        }
                        if (next.contains(app.pkg)) {
                          next.remove(app.pkg);
                        } else {
                          next.add(app.pkg);
                        }
                        NotifSources.setPicked(n, next);
                        NotifCapture.pushConfig(ref.read(appProvider));
                      },
                    ),
                ]),
              ],
              const SizedBox(height: 4),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.delete_left_fill,
                  color: const Color(0xFFFF3B30),
                  label: t('notif_wipe'),
                  onTap: () async {
                    await NotifBridge.clear();
                    n.setRest(NotifSources.seenKey, const <String>[]);
                    // (288) ونفس الزرار بيمسح قائمة رسائل البنك اللي مقدرناش نقراها.
                    SmsUnread.clear(n);
                    if (!context.mounted) return;
                    toast(context, t('notif_wipe_done'));
                  },
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// الإفصاح قبل إذن النظام: إيه اللي بيتقرا، بيتخزن فين، وإمتى بيتمسح.
/// بيظهر قبل ما شاشة أندرويد تتفتح، وبيتطلب موافقة صريحة.
void showNotifDisclosure(BuildContext c, VoidCallback onConfirm) =>
    showAppSheet(c, _NotifDisclosure(onConfirm: onConfirm), compact: true);

class _NotifDisclosure extends StatelessWidget {
  final VoidCallback onConfirm;
  const _NotifDisclosure({required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('notif_disc_t'),
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: 10),
          for (final k in const ['notif_disc_1', 'notif_disc_2', 'notif_disc_3'])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 8, right: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                          color: a.acc[0],
                          borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  Expanded(
                    child: Text(t(k),
                        style: TextStyle(
                            fontSize: 12.5, color: p.mut, height: 1.7)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.inp,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.line),
                    ),
                    child: Text(t('cancel'),
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: p.text)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).maybePop();
                    onConfirm();
                  },
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: a.acc[0],
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(t('notif_disc_ok'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// حالة الوصول للإشعارات: سطر دايماً ظاهر (شغال / مقفول)،
/// ولما يكون مقفول بيظهر تحته الشرح وزرار يفتح إعدادات أندرويد.
/// الحالة بتتعاد لوحدها كل ما التطبيق يرجع من الخلفية (يعني بعد ما يرجع
/// من شاشة النظام) من غير ما يحتاج يعمل حاجة.
class _AccessCard extends StatefulWidget {
  const _AccessCard();

  @override
  State<_AccessCard> createState() => _AccessCardState();
}

class _AccessCardState extends State<_AccessCard> with WidgetsBindingObserver {
  bool? _ok;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final v = await NotifBridge.available();
    if (mounted && v != _ok) setState(() => _ok = v);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final on = _ok == true;
    return IosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(on ? CupertinoIcons.bell_fill : CupertinoIcons.bell_slash_fill,
                  size: 18, color: on ? const Color(0xFF34C759) : a.acc[0]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t('notif_access_t'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: p.text, height: 1.4)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (on ? const Color(0xFF34C759) : const Color(0xFFF2B01E))
                      .withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(on ? t('notif_state_on') : t('notif_state_off'),
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: on ? const Color(0xFF1F8A3B) : const Color(0xFFB07A00))),
              ),
            ],
          ),
          if (!on) ...[
            const SizedBox(height: 8),
            Text(t('notif_need_s'),
                style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
            const SizedBox(height: 10),
            PressScale(
              onTap: () => showNotifDisclosure(context, () async {
                await NotifBridge.request();
                await _check();
              }),
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: a.acc[0],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(t('notif_need_b'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String title;
  final String? letter;
  final String? icon;
  final bool on;
  final VoidCallback onTap;

  const _Row({
    required this.title,
    required this.letter,
    required this.icon,
    required this.on,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    Widget lead;
    if (icon != null && icon!.isNotEmpty) {
      try {
        lead = ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.memory(base64Decode(icon!), width: 34, height: 34),
        );
      } catch (_) {
        lead = _avatar(context);
      }
    } else if (letter != null) {
      lead = _avatar(context);
    } else {
      lead = Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: a.acc[0].withValues(alpha: .15),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(CupertinoIcons.square_stack_3d_up, size: 18, color: a.acc[0]),
      );
    }
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            lead,
            const SizedBox(width: 11),
            Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
            Icon(on ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                size: 22, color: on ? a.acc[0] : p.line),
          ],
        ),
      ),
    );
  }

  Widget _avatar(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.inp,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: p.line),
      ),
      child: Text(letter ?? '?',
          style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
    );
  }
}
