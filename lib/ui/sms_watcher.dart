import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notif/notif_capture.dart';
import '../core/sms/sms_auto.dart';
import '../core/state/app_state.dart';

/// بيراقب حياة التطبيق: أول ما يفتح، وكل ما يرجع من الخلفية، بيسحب
/// رسائل المرسلين المعلنين ويحطها في قائمة الانتظار.
/// مفيش أي تسجيل تلقائي — المستخدم هو اللي بيأكد كل حاجة.
class SmsWatcher extends ConsumerStatefulWidget {
  final Widget child;
  const SmsWatcher({super.key, required this.child});

  @override
  ConsumerState<SmsWatcher> createState() => _SmsWatcherState();
}

class _SmsWatcherState extends ConsumerState<SmsWatcher> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  Future<void> _sync() async {
    try {
      await SmsAuto.sync(ref.read(appProvider), ref.read(appProvider.notifier));
    } catch (_) {
      // أي مشكلة في القناة مش بتوقف التطبيق
    }
    // نفس اللحظة: إشعارات التطبيقات اللي اتسمح بيها (لو الخدمة مفعّلة)
    try {
      await NotifCapture.sync(
          ref.read(appProvider), ref.read(appProvider.notifier));
    } catch (_) {
      // الخدمة مش مركّبة أو الإذن مقفول: التطبيق بيكمل عادي
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
