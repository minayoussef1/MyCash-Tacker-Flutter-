import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/store.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'backup_screen.dart';
import 'kit.dart';

/// (275) شريطين فوق التطبيق كله:
/// ١) فوق: حالة التخزين — «مش قادر أحفظ» أو «مش قادر أقرا الملف»، وكل واحد
///    فيه زرار يعمل حاجة (جرّب دلوقتي / استرجاع من نسخة). قبل كده الحفظ الفاشل
///    كان بيتاكل في سكوت، والملف التالف كان بيفتح تطبيق فاضي من غير كلمة.
/// ٢) فوق الدوك: شريط التراجع — بيفضل ظاهر لحد أول إجراء تاني، مش ٤ ثواني.
///
/// وكمان بيفرّغ أي كتابة مستنية لما التطبيق يخرج من المقدمة (paused/inactive)
/// عشان القفل ٧٠٠ مللي ما يضيّعش آخر تعديل لو اتنطبق من الـ recents.
class StatusOverlays extends StatefulWidget {
  final Widget child;
  const StatusOverlays({super.key, required this.child});

  @override
  State<StatusOverlays> createState() => _StatusOverlaysState();
}

class _StatusOverlaysState extends State<StatusOverlays>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.paused ||
        st == AppLifecycleState.inactive ||
        st == AppLifecycleState.hidden) {
      // (275) تفريغ فوري: مفيش نافذة ٧٠٠ مللي تضيع فيها آخر عملية
      Store.flushPending();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: ValueListenableBuilder<StoreHealth>(
            valueListenable: storeHealth,
            builder: (ctx, h, _) =>
                h.ok ? const SizedBox.shrink() : _banner(ctx, h),
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: dockBottomPad(context) - 16,
          child: ValueListenableBuilder<UndoEntry?>(
            valueListenable: undoEntry,
            builder: (ctx, u, _) =>
                u == null ? const SizedBox.shrink() : _undoBar(ctx, u),
          ),
        ),
      ],
    );
  }

  /// شريط الخطر اللي فوق: بيتغطى بالـ safe area، ألوانه من الثيم عشان يبان
  /// في الفاتح والداكن.
  Widget _banner(BuildContext context, StoreHealth h) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final corrupt = h.fault == StoreFault.loadCorrupt;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            color: p.panel,
            borderRadius: BorderRadius.circular(Rd.xl),
            border: Border.all(color: Sem.exp.withValues(alpha: .55)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(CupertinoIcons.exclamationmark_triangle_fill,
                  size: 19, color: Sem.exp),
              const SizedBox(width: Sp.x8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      corrupt
                          ? t('store_load_failed_title')
                          : t('store_save_failed_title'),
                      style: TextStyle(
                          fontSize: Fs.bodyS, fontWeight: FontWeight.w800, color: p.text),
                    ),
                    const SizedBox(height: Sp.x3),
                    Text(
                      corrupt
                          ? t('store_load_failed_sub')
                              .replaceFirst('{p}', h.badPath ?? '-')
                          : t('store_save_failed_sub'),
                      textDirection:
                          corrupt ? TextDirection.ltr : TextDirection.rtl,
                      textAlign: corrupt ? TextAlign.left : TextAlign.right,
                      style: TextStyle(
                          fontSize: 11.5, height: 1.5, color: p.mut),
                    ),
                    const SizedBox(height: Sp.x8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                    GestureDetector(
                      onTap: () {
                        if (corrupt) {
                          openBackup(context);
                        } else {
                          Store.retryNow();
                        }
                      },
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: Sem.exp,
                          borderRadius: BorderRadius.circular(Rd.m),
                        ),
                        child: Text(
                          corrupt ? t('store_restore_btn') : t('store_retry'),
                          style: const TextStyle(
                              fontSize: Fs.sub,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                      ),
                    ),
                    // «تم»: الشريط بيفضل ظاهر لحد ما يقفله بنفسه — مش بيختفي لوحده
                    // لأن المعلومة (فيه نسخة محفوظة في مكان آمن) مهمة.
                    if (corrupt) ...[
                      const SizedBox(width: Sp.x8),
                      GestureDetector(
                        onTap: () => storeHealth.value = const StoreHealth(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          child: Text(t('store_dismiss'),
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.text.withValues(alpha: .65))),
                        ),
                      ),
                    ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// شريط التراجع: كبسولة غامقة فوق الدوك، نص + «تراجع».
  Widget _undoBar(BuildContext context, UndoEntry u) {
    return Consumer(builder: (ctx, ref, _) {
      final a = AppScope.of(ctx);
      final t = a.tr.t;
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: const Color(0xF21C1C1E),
          borderRadius: BorderRadius.circular(Rd.xxl),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Text(
                t(u.label),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white),
              ),
            ),
            const SizedBox(width: Sp.x6),
            GestureDetector(
              onTap: () => ref.read(appProvider.notifier).undoLast(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  t('undo_action'),
                  style: const TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF64D2FF)),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
