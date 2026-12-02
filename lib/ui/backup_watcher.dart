import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/drive_auto.dart';
import '../core/storage/drive_sync.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'drive_backup_screen.dart';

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
        final ar = AppScope.of(context).tr.isAr;
        final msg = err == 'pass'
            ? (ar
                ? 'النسخ التلقائي محتاج كلمة السر من جديد (اتفتح شاشة النسخ الاحتياطي)'
                : 'Automatic backup needs the password again (open the backup screen)')
            : (ar
                ? 'النسخة التلقائية فشلت — هنجرب تاني بعدين'
                : 'Automatic backup failed - will retry later');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 4)));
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
      final ar = AppScope.of(context).tr.isAr;
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final a = AppScope.of(ctx);
          return AlertDialog(
            backgroundColor: a.pal.panel,
            title: Text(ar ? 'فيه نسخ احتياطية على درايف' : 'Backups found on Drive',
                style: TextStyle(color: a.pal.text, fontSize: 17)),
            content: Text(
                ar
                    ? 'لقينا ${files.length} نسخة مشفّرة على جوجل درايف، أحدثها $day. الجهاز ده فاضي - تحب تسترجعها دلوقتي؟'
                    : 'Found ${files.length} encrypted backups on Google Drive, newest from $day. This device is empty - restore them now?',
                style: TextStyle(color: a.pal.text, height: 1.6)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(ar ? 'لاحقًا' : 'Later')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(ar ? 'استرجاع' : 'Restore')),
            ],
          );
        },
      );
      // الموافقة بتفتح شاشة درايف - نفس مسار القايمة وفك التشفير والتأكيد الموجود.
      if (yes == true && mounted) openDriveBackup(context);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
