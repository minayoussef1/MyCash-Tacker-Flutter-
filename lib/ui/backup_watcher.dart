import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/drive_auto.dart';
import '../core/theme/app_scope.dart';

/// بيتأكد إن النسخة التلقائية على درايف اتعملت لو مستحقة:
/// أول ما التطبيق يفتح، وكل ما يرجع من الخلفية. من غير أي خدمة في الخلفية.
/// الفشل بيظهر كتنبيه صغير مش بيوقف أي حاجة.
class BackupWatcher extends ConsumerStatefulWidget {
  final Widget child;
  const BackupWatcher({super.key, required this.child});

  @override
  ConsumerState<BackupWatcher> createState() => _BackupWatcherState();
}

class _BackupWatcherState extends ConsumerState<BackupWatcher>
    with WidgetsBindingObserver {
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
      if (err == null || err == 'auth' || !mounted) return;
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
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
