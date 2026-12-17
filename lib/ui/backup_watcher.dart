import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/drive_auto.dart';
import '../core/storage/drive_sync.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'drive_backup_screen.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';

/// بيتأكد إن النسخة التلقائية على درايف اتعملت لو مستحقة:
/// أول ما التطبيق يفتح، وكل ما يرجع من الخلفية. من غير أي خدمة في الخلفية.
/// الفشل بيظهر كتنبيه صغير مش بيوقف أي حاجة.
/// وكمان: لو الجهاز فاضي (تثبيت جديد) وفيه نسخ على درايف، بيقترح الاسترجاع
/// مرة واحدة بس في الجلسة - من غير ما يسترجع أي حاجة من غير موافقة صريحة.
class BackupWatcher extends ConsumerStatefulWidget {
  final Widget child;
  const BackupWatcher({super.key, required this.child});

  @override
  ConsumerState<BackupWatcher> createState() => _BackupWatcherState();
}

class _BackupWatcherState extends ConsumerState<BackupWatcher>
    with WidgetsBindingObserver {
  /// اقتراح الاسترجاع اتعرض في الجلسة دي (سواء اتقبل أو اترفض).
  static bool _restoreOffered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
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
    try {
      final d = ref.read(appProvider);
      final err = await DriveAuto.run(d, ref.read(appProvider.notifier));
      if (err != null && err != 'auth' && mounted) {
        // (402) النصوص بقت مفاتيح زي باقي التطبيق، بدل تيرناري عربي/إنجليزي
        // مكتوب في الودجت. ده تنبيه بيقراه المستخدم، فمكانه في strings.
        final tr = AppScope.of(context).tr;
        final msg = err == 'pass'
            ? tr.t('bw_need_pass')
            : err == 'offline'
                ? tr.t('bw_offline')
                : tr.t('bw_failed');
        // (416) النسخ التلقائي مش شغال: أليرت بزر بيفتح النسخ الاحتياطي.
        showFailureAlert(context,
            title: msg,
            message: msg,
            actionLabel: tr.t('bk_title'),
            cancelLabel: tr.t('cancel'),
            onAction: () => openDriveBackup(context));
      }
    } catch (_) {}
    await _maybeOfferRestore();
  }

  /// تثبيت جديد (مفيش معاملات) + دخول جوجل شغال + فيه نسخ على درايف
  /// = اقتراح استرجاع واحد في الجلسة. "لاحقًا" بتسكته لآخر الجلسة بس.
  Future<void> _maybeOfferRestore() async {
    if (_restoreOffered) return;
    try {
      final d = ref.read(appProvider);
      if (d.tx.isNotEmpty) return; // فيه بيانات محلية: ممنوع أي اقتراح
      final email = await DriveSync.silent();
      if (email == null || !mounted) return; // مش مسجّل دخول: هدوء تام
      final files = await DriveSync.list();
      if (!mounted || files.isEmpty) return;
      _restoreOffered = true; // هنعرض الاقتراح فعلاً - مرة واحدة بس
      final newest = files.first;
      final dt = DateTime.tryParse(newest.modified)?.toLocal();
      final day = dt == null ? newest.modified : isoDay(dt);
      final tr = AppScope.of(context).tr;
      final pal0 = AppScope.of(context).pal;
      final yes = await showIosAlert<bool>(
        context,
        title: Text(tr.t('bw_found_title'),
            style: TextStyle(color: pal0.text, fontSize: Fs.title)),
        content: Text(
            tr
                .t('bw_found_body')
                .replaceFirst('{n}', d2a(files.length))
                .replaceFirst('{day}', d2a(day)),
            style: TextStyle(color: pal0.text, height: 1.6)),
        actions: [
          IosAlertAction(tr.t('bw_later'), null),
          IosAlertAction(tr.t('bw_restore'), true, bold: true),
        ],
      );
      // الموافقة بتفتح شاشة درايف - نفس مسار القايمة وفك التشفير والتأكيد الموجود.
      if (yes == true && mounted) openDriveBackup(context);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
