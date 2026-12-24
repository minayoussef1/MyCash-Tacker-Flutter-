import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/store.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'backup_screen.dart';
import 'dock.dart' show glassFilter;
import 'kit.dart';
import 'stack_menu.dart';

/// (275) شريطين فوق التطبيق كله:
/// ١) فوق: حالة التخزين — «مش قادر أحفظ» أو «مش قادر أقرا الملف»، وكل واحد
///    فيه زرار يعمل حاجة (جرّب دلوقتي / استرجاع من نسخة). قبل كده الحفظ الفاشل
///    كان بيتاكل في سكوت، والملف التالف كان بيفتح تطبيق فاضي من غير كلمة.
/// ٢) فوق الدوك: شريط التراجع — بيفضل خمس ثواني وبعدها بيقفل لوحده.
///    (484) قبل كده كان قرار مكتوب إنه يفضل لحد أول إجراء تاني، وده اللي
///    خلاه يقعد على الشاشة ويغطي الدوك عند مينا.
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
        st == AppLifecycleState.hidden ||
        st == AppLifecycleState.detached) {
      // (275) تفريغ فوري: مفيش نافذة ٧٠٠ مللي تضيع فيها آخر عملية
      // (306) detached كمان: النظام بيقفل العملية من غير paused في بعض الحالات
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
          child: Consumer(
            builder: (ctx, ref, _) => ValueListenableBuilder<StoreHealth>(
              valueListenable: storeHealth,
              builder: (c, h, _) =>
                  h.ok ? const SizedBox.shrink() : _banner(c, h, ref),
            ),
          ),
        ),
        // (484) شريط التراجع كان بيتحط على dockBottomPad - 16، يعني جوّه
        // شريط الدوك بـ16pt: بيغطي نص الدوك والتابات اللي وراه. بقى فوق
        // الدوك بفجوة، وفوق الكومبوزر كمان لما يكون ظاهر.
        ValueListenableBuilder<double>(
          valueListenable: dockExtraInset,
          // (490) ١٦ من الجناب و١٦ فوق الدوك (القاعدة المشتركة ١٢ للباقي).
          builder: (c, extra, _) => Positioned(
            left: Sp.x16,
            right: Sp.x16,
            bottom: aboveDock(context, extra: extra, gap: Sp.x16),
            child: ValueListenableBuilder<UndoEntry?>(
              valueListenable: undoEntry,
              builder: (ctx, u, _) =>
                  u == null ? const SizedBox.shrink() : _undoBar(ctx, u),
            ),
          ),
        ),
      ],
    );
  }

  /// شريط الخطر اللي فوق: بيتغطى بالـ safe area، ألوانه من الثيم عشان يبان
  /// في الفاتح والداكن.
  Widget _banner(BuildContext context, StoreHealth h, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final corrupt = h.fault == StoreFault.loadCorrupt;
    // (306) تالف ومقدرناش ننقله: الحفظ مقفول، والمستخدم لازم يختار.
    final blocked = corrupt && h.blocked;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x10, Sp.x6, Sp.x10, 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x10, Sp.x10, Sp.x10),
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
                      blocked
                          ? t('store_load_blocked_title')
                          : corrupt
                              ? t('store_load_failed_title')
                              : t('store_save_failed_title'),
                      style: TextStyle(
                          fontSize: Fs.bodyS, fontWeight: FontWeight.w800, color: p.text),
                    ),
                    const SizedBox(height: Sp.x3),
                    Text(
                      blocked
                          ? t('store_load_blocked_sub')
                          : corrupt
                              ? t('store_load_failed_sub')
                                  .replaceFirst('{p}', h.badPath ?? '-')
                              : t('store_save_failed_sub'),
                      textDirection: corrupt && !blocked
                          ? TextDirection.ltr
                          : TextDirection.rtl,
                      textAlign: corrupt && !blocked
                          ? TextAlign.left
                          : TextAlign.right,
                      style: TextStyle(
                          fontSize: Fs.p11_5, height: 1.5, color: p.mut),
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
                            const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 7),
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
                    // (306) ولو الحفظ مقفول، البديل التاني «ابدأ فاضي» بسؤال.
                    if (corrupt) ...[
                      const SizedBox(width: Sp.x8),
                      GestureDetector(
                        onTap: blocked
                            ? () async {
                                final yes = await showIosAlert<bool>(
                                  context,
                                  content: Text(t('store_start_empty_q')),
                                  actions: [
                                    IosAlertAction(t('cancel'), false),
                                    IosAlertAction(t('store_start_empty'), true,
                                        destructive: true, bold: true),
                                  ],
                                );
                                if (yes == true) {
                                  await Store.startFresh(ref.read(appProvider));
                                }
                              }
                            : () => storeHealth.value = const StoreHealth(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          child: Text(
                              blocked ? t('store_start_empty') : t('store_dismiss'),
                              style: TextStyle(
                                  fontSize: Fs.p13_5,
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
  Widget _undoBar(BuildContext context, UndoEntry u) => _UndoBar(entry: u);
}

/// (484) شريط التراجع بيفضل خمس ثواني وبعدها بيقفل لوحده. قبل كده ما كانش
/// ليه أي مؤقت خالص: بيفضل على الشاشة لحد أول تغيير في البيانات، وده اللي
/// خلاه «مش بيمشي» في إيده. المؤقت جوه الودجت عشان يتلغي معاها.
class _UndoBar extends ConsumerStatefulWidget {
  const _UndoBar({required this.entry});
  final UndoEntry entry;

  @override
  ConsumerState<_UndoBar> createState() => _UndoBarState();
}

class _UndoBarState extends ConsumerState<_UndoBar> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      if (identical(undoEntry.value, widget.entry)) undoEntry.value = null;
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    {
      final a = AppScope.of(context);
      final t = a.tr.t;
      final p = a.pal;
      final dark = Theme.of(context).brightness == Brightness.dark;
      // (490) قرار مينا: «تراجع» بيتبع الوضع — أخضر في الفاتح وأزرق في الغامق،
      // من نفس توكنز الأكسنت (أخضر #22c55e / أزرق الغامق #0A84FF).
      // (490) مادة HUD زي آبل: بلور الدوك نفسه (١٤ + تشبع ١.٥) وقاعدة غامقة
      // شفافة في الوضعين — الشريط ده سطح طاير فوق المحتوى، والفاتح على فاتح
      // كان بيكاد يختفي. النص أبيض، و«تراجع» بلون الأكسنت. من غير ظل،
      // وحدود hairline في الغامق بس.
      // (541) الشريط نفسه زي ما هو؛ اللي بيتغيّر هو الفلتر اللي حواليه.
      final bar = Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E).withValues(alpha: .82),
          borderRadius: BorderRadius.circular(22),
          border: dark ? Border.all(color: p.line, width: .5) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                t(widget.entry.label),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: Fs.body,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                    decoration: TextDecoration.none),
              ),
            ),
            const SizedBox(width: Sp.x16),
            GestureDetector(
              onTap: () => ref.read(appProvider.notifier).undoLast(),
              child: Text(
                t('undo_action'),
                style: TextStyle(
                    fontSize: Fs.body,
                    fontWeight: FontWeight.w600,
                    color: dark
                        ? hexColor(kAccents['blue']![1])
                        : hexColor(kAccents['green']![0]),
                    decoration: TextDecoration.none),
              ),
            ),
          ],
        ),
      );
      return Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          // (541) «كامل» = نفس فلتر 490 بالحرف (14 + تشبع 1.5)، «أخف» = 8،
          // و«بدون» = مفيش BackdropFilter في الشجرة خالص.
          child: glassSigma <= 0 || !blurOn
              ? bar
              : BackdropFilter(
                  filter: glassFilter(blurScale: glassSigma),
                  child: bar,
                ),
        ),
      );
    }
  }
}
