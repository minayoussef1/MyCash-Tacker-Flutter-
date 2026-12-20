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
import '../core/theme/palette.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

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
        body: IosNavPage(
          title: t('notif_apps_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            IosCard(
              child: Text(t('notif_apps_all_sub'),
                  style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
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
                                fontSize: Fs.small, color: p.mut, height: 1.6)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  IosSwitch(
                    label: t('notif_on_t'),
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
            // (490) «كل التطبيقات» شغال: القايمة بتختفي وسطر رمادي واحد
            // مكانها. صفوف بمفاتيح مقفولة تحت مفتاح شغال شكلها معطّل.
            if (all)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: 17, end: 17, top: 7),
                child: Text(t('notif_apps_all_on'),
                    style: TextStyle(
                        fontSize: Fs.small, color: p.mut, height: 1.6)),
              )
            // (307) نفس الحالة الفاضية الموحّدة
            else if (apps.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Sp.x20),
                child: EmptyState(
                  a: a,
                  icon: CupertinoIcons.bell,
                  title: t('notif_apps_empty'),
                  sub: t('notif_apps_hint'),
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
                    on: picked.contains(app.pkg),
                    onTap: () {
                      final next = {...picked};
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
            const SizedBox(height: 14),
            // (490) «امسح كل اللي اتخزن» طلعت من المجموعة وبقت كارت لوحدها
            // بنص أحمر في النص (شكل آبل للحذف)، والتأكيد بييجي بعدها.
            IosGroup(rows: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  await NotifBridge.clear();
                  n.setRest(NotifSources.seenKey, const <String>[]);
                  // (288) ونفس الزرار بيمسح قائمة رسائل البنك اللي مقدرناش نقراها.
                  SmsUnread.clear(n);
                  if (!context.mounted) return;
                },
                child: SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(t('notif_wipe'),
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFFF3B30))),
                  ),
                ),
              ),
            ]),
          ],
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
      padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x6, Sp.x18, Sp.x18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('notif_disc_t'),
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: 10),
          for (final k in const ['notif_disc_1', 'notif_disc_2', 'notif_disc_3'])
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.x8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x6, left: Sp.x8, right: Sp.x8),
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
                            fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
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
                      borderRadius: BorderRadius.circular(Rd.l),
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
                      color: accentFill(a.acc[0]),
                      borderRadius: BorderRadius.circular(Rd.l),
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
                padding: const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: Sp.x3),
                decoration: BoxDecoration(
                  color: (on ? const Color(0xFF34C759) : const Color(0xFFF2B01E))
                      .withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(Rd.xs),
                ),
                child: Text(on ? t('notif_state_on') : t('notif_state_off'),
                    style: TextStyle(
                        fontSize: Fs.p11_5,
                        fontWeight: FontWeight.w800,
                        color: on ? const Color(0xFF1F8A3B) : const Color(0xFFB07A00))),
              ),
            ],
          ),
          if (!on) ...[
            const SizedBox(height: 8),
            Text(t('notif_need_s'),
                style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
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
                  color: accentFill(a.acc[0]),
                  borderRadius: BorderRadius.circular(Rd.m),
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
          borderRadius: BorderRadius.circular(Rd.s),
          child: Image.memory(base64Decode(icon!), width: 34, height: 34),
        );
      } catch (_) {
        lead = _neutral(context);
      }
    } else if (letter != null) {
      // (490) مفيش حرف أول: الرمز الرمادي المحايد لحد ما أيقونة التطبيق
      // الحقيقية (من PackageManager عن طريق البرديج) توصل.
      lead = _neutral(context);
    } else {
      lead = Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: a.acc[0].withValues(alpha: .15),
          borderRadius: BorderRadius.circular(Rd.s),
        ),
        child: Icon(CupertinoIcons.square_stack_3d_up, size: 18, color: a.acc[0]),
      );
    }
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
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
            // (310) P2-09: نفس نوع المفتاح اللي فوق في الشاشة
            IosSwitch(label: title, value: on, haptic: false, onChanged: (_) => onTap()),
          ],
        ),
      ),
    );
  }

  Widget _neutral(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.inp,
        borderRadius: BorderRadius.circular(Rd.s),
      ),
      child: Icon(CupertinoIcons.app, size: 19, color: p.mut),
    );
  }
}
