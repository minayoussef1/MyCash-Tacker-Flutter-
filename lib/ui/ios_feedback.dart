import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/export/report_pdf.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/theme/display_prefs.dart';
import 'kit.dart';
import 'stack_menu.dart';

/// عناصر واجهة آيفون الموحّدة (178):
/// toast/toastOv: الرسالة السريعة كبسولة غامقة فوق الدوك بدل SnackBar أندرويد.
/// showLoadingToast/showLoadingToastOv: نفس الكبسولة مع سبينر آيفون الرفيع،
///   وتفضل ظاهرة لحد ما تقفلها بـ ToastHandle.close().
/// EmptyState: الشاشة الفاضية الموحّدة (أيقونة كبيرة في دايرة رمادية + سطرين).
/// primaryBtn: الزرار الرئيسي الموحّد (ممتلئ بلون التمييز، ارتفاع ٥٢ وحواف ١٤).
/// showShareSheet: شيت مشاركة آيفون للـ PDF (مشاركة / حفظ في الملفات).

// ---------------------------------------------------------------- Toast

/// مقبض التوست اللي بيتقفل يدوي (للتحميل). close() بتعمل انطفاء ناعم وبعده إزالة.
class ToastHandle {
  ToastHandle._();
  OverlayEntry? _entry;
  final ValueNotifier<bool> closing = ValueNotifier<bool>(false);
  bool _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    closing.value = true;
  }

  void _remove() {
    _entry?.remove();
    _entry = null;
  }
}

ToastHandle _showToast(OverlayState ov, String msg,
    {IconData? icon,
    Duration? duration,
    bool loading = false,
    bool? ok,
    VoidCallback? onRetry,
    String? retryLabel}) {
  final h = ToastHandle._();
  late OverlayEntry e;
  e = OverlayEntry(
    builder: (_) => _ToastView(
      msg: msg,
      icon: icon,
      ok: ok,
      loading: loading,
      duration: duration,
      closing: h.closing,
      onGone: h._remove,
      onRetry: onRetry,
      retryLabel: retryLabel,
    ),
  );
  h._entry = e;
  ov.insert(e);
  return h;
}

/// رسالة سريعة كبسولة فوق الدوك. duration افتراضيًا ٢٫٢ ثانية.
/// ok: true نجاح (أيقونة صح خضرا) · false تنبيه/خطأ (برتقالي) · null محايد.
void toast(BuildContext c, String msg, {IconData? icon, Duration? duration, bool? ok}) =>
    toastOv(Overlay.of(c, rootOverlay: true), msg, icon: icon, duration: duration, ok: ok);

/// نفس toast لكن من OverlayState متخزّن (بديل ScaffoldMessenger المتخزّن قبل pop).
void toastOv(OverlayState ov, String msg, {IconData? icon, Duration? duration, bool? ok}) =>
    _showToast(ov, msg,
        icon: icon, ok: ok, duration: duration ?? const Duration(milliseconds: 2200));

/// (276) توست فيه «جرّب تاني»: الفشل اللي ممكن يتكرر بقى له زرار بدل ما
/// المستخدم يدوّر على الزرار الأصلي من الأول. بيقعد ٨ ثواني عشان يلحق.
void toastRetryOv(OverlayState ov, String msg, VoidCallback onRetry,
        {String? retryLabel, IconData? icon, Duration? duration}) =>
    _showToast(ov, msg,
        icon: icon,
        ok: false,
        duration: duration ?? const Duration(seconds: 8),
        onRetry: onRetry,
        retryLabel: retryLabel);

void toastRetry(BuildContext c, String msg, VoidCallback onRetry,
        {String? retryLabel, IconData? icon}) =>
    toastRetryOv(Overlay.of(c, rootOverlay: true), msg, onRetry,
        retryLabel: retryLabel, icon: icon);

/// كبسولة تحميل بسبينر آيفون؛ بتفضل شغالة لحد ما تتقفل بالمقبض.
ToastHandle showLoadingToast(BuildContext c, String msg) =>
    showLoadingToastOv(Overlay.of(c, rootOverlay: true), msg);

ToastHandle showLoadingToastOv(OverlayState ov, String msg) =>
    _showToast(ov, msg, loading: true);

class _ToastView extends StatefulWidget {
  final String msg;
  final IconData? icon;
  final bool? ok;
  final bool loading;
  final Duration? duration;
  final ValueNotifier<bool> closing;
  final VoidCallback onGone;

  /// (276) إجراء اختياري جوه الكبسولة نفسها («جرّب تاني»)
  final VoidCallback? onRetry;
  final String? retryLabel;
  const _ToastView(
      {required this.msg,
      this.icon,
      this.ok,
      required this.loading,
      this.duration,
      required this.closing,
      required this.onGone,
      this.onRetry,
      this.retryLabel});

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 360),
      reverseDuration: noAnim ? Duration.zero : const Duration(milliseconds: 200));
  Timer? _auto;
  bool _reversing = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    widget.closing.addListener(_onClose);
    if (!widget.loading) {
      _auto = Timer(widget.duration ?? const Duration(milliseconds: 2200),
          () => widget.closing.value = true);
    }
  }

  void _onClose() {
    if (_reversing || !mounted) return;
    _reversing = true;
    _c.reverse().then((_) => widget.onGone());
  }

  @override
  void dispose() {
    _auto?.cancel();
    widget.closing.removeListener(_onClose);
    _c.dispose();
    super.dispose();
  }

  /// (193) كبسولة بستايل آيفون: خامة شبه شفافة مع بلور (حسب سلايدر البلور)،
  /// أو لون صلب لو البلور مقفول، أيقونة نجاح/تنبيه في الأول، وخط التطبيق.
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blurOn = blurScale > 0;
    final fill = dark
        ? Color(blurOn ? 0xEB3A3A3C : 0xFF3A3A3C)
        : Color(blurOn ? 0xEBF9F9FB : 0xFFF9F9FB);
    final textCol = dark ? Colors.white : Colors.black;
    final ok = widget.ok;
    final IconData? ic = ok == true
        ? CupertinoIcons.checkmark_circle
        : (ok == false ? CupertinoIcons.exclamationmark_circle : widget.icon);
    final Color icCol = ok == true
        ? (dark ? const Color(0xFF30D158) : const Color(0xFF34C759))
        : (ok == false
            ? (dark ? const Color(0xFFFF9F0A) : const Color(0xFFFF9500))
            : textCol);
    final fade = CurvedAnimation(
        parent: _c, curve: Curves.easeOut, reverseCurve: Curves.easeIn);
    final alpha = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    final radius = BorderRadius.circular(26);
    // (290) التوست بيتقرا لوحده لما يظهر (liveRegion)، من غير كده رسالة
    // النجاح أو الخطأ مش بتوصل لقارئ الشاشة خالص.
    final body = Semantics(
      liveRegion: true,
      container: true,
      child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(
            color: dark ? const Color(0x28FFFFFF) : const Color(0x12000000), width: .5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.loading) ...[
            CupertinoActivityIndicator(radius: 10, color: textCol),
            const SizedBox(width: Sp.x10),
          ] else if (ic != null) ...[
            Icon(ic, size: 22, color: icCol),
            const SizedBox(width: Sp.x10),
          ],
          Flexible(
            child: Text(
              widget.msg,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: textCol,
                  fontSize: Fs.body,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.none),
            ),
          ),
          if (widget.onRetry != null) ...[
            const SizedBox(width: Sp.x10),
            GestureDetector(
              onTap: () {
                widget.closing.value = true;
                widget.onRetry!();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: 7),
                decoration: BoxDecoration(
                  color: dark ? const Color(0x22FFFFFF) : const Color(0x11000000),
                  borderRadius: BorderRadius.circular(Rd.l),
                ),
                child: Text(
                  widget.retryLabel ?? '',
                  style: TextStyle(
                      color:
                          dark ? const Color(0xFF64D2FF) : const Color(0xFF007AFF),
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w800,
                      decoration: TextDecoration.none),
                ),
              ),
            ),
          ],
        ],
      ),
      ),
    );
    return Positioned(
      left: 0,
      right: 0,
      bottom: dockBottomPad(context) + 14,
      // (276) الكبسولة اللي فيها «جرّب تاني» لازم تستقبل اللمس، غير كده تفضل
      // زي الأول شفافة للمس (رسالة بس).
      child: IgnorePointer(
        ignoring: widget.onRetry == null,
        child: FadeTransition(
          opacity: alpha,
          child: AnimatedBuilder(
            animation: fade,
            builder: (_, child) =>
                Transform.translate(offset: Offset(0, 24 * (1 - fade.value)), child: child),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 48),
                child: Material(
                  type: MaterialType.transparency,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      boxShadow: [
                        BoxShadow(
                            color: Color(dark ? 0x4D000000 : 0x2E000000),
                            blurRadius: 20,
                            offset: const Offset(0, 6))
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: radius,
                      child: blurOn
                          ? BackdropFilter(
                              filter: ImageFilter.blur(
                                  sigmaX: 12 * blurScale, sigmaY: 12 * blurScale),
                              child: body)
                          : body,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- EmptyState

/// الشاشة الفاضية الموحّدة: أيقونة كبيرة في دايرة رمادية + عنوان + سطر توضيح + زرار اختياري.
class EmptyState extends StatelessWidget {
  final AppScope a;
  final IconData icon;
  final String title;
  final String? sub;
  final String? btnLabel;
  final VoidCallback? onBtn;

  /// (253) حركة استقرار واحدة + حلقة خفيفة أول ما الحالة الفاضية تظهر
  final bool settle;
  const EmptyState(
      {super.key,
      required this.a,
      required this.icon,
      required this.title,
      this.sub,
      this.btnLabel,
      this.onBtn,
      this.settle = false});

  @override
  Widget build(BuildContext context) {
    final p = a.pal;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Sp.x28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            settle
                ? _SettleCircle(
                    color: p.inp,
                    ring: p.mut,
                    child: Icon(icon, size: 46, color: p.mut),
                  )
                : Container(
                    width: 104,
                    height: 104,
                    alignment: Alignment.center,
                    decoration:
                        BoxDecoration(shape: BoxShape.circle, color: p.inp),
                    child: Icon(icon, size: 46, color: p.mut),
                  ),
            const SizedBox(height: Sp.x18),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
            if (sub != null) ...[
              const SizedBox(height: Sp.x6),
              Text(sub!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: Fs.bodyS, color: p.mut, height: 1.5)),
            ],
            if (btnLabel != null && onBtn != null) ...[
              const SizedBox(height: Sp.x16),
              SizedBox(
                width: 230,
                child: primaryBtn(a, btnLabel!, onBtn!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// (253) لحظة ما القايمة تفضى: الأيقونة بتستقر مرة واحدة (حوالي ٦٪ من حجمها)
/// وحلقة خفيفة بتتسع وتختفي حواليها، وبعدها مفيش أي حركة تانية.
class _SettleCircle extends StatefulWidget {
  final Color color, ring;
  final Widget child;
  const _SettleCircle(
      {required this.color, required this.ring, required this.child});

  @override
  State<_SettleCircle> createState() => _SettleCircleState();
}

class _SettleCircleState extends State<_SettleCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: noAnim ? 0 : 520),
      value: noAnim ? 1 : 0);

  @override
  void initState() {
    super.initState();
    if (!noAnim) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = Curves.easeOutCubic.transform(_c.value);
          final ring = Curves.easeOut.transform((_c.value / .72).clamp(0.0, 1.0));
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (ring > 0 && ring < 1)
                Container(
                  width: 104 + 26 * ring,
                  height: 104 + 26 * ring,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: widget.ring.withValues(alpha: .30 * (1 - ring)),
                        width: 1.6),
                  ),
                ),
              Transform.scale(
                scale: .94 + .06 * t,
                child: Container(
                  width: 104,
                  height: 104,
                  alignment: Alignment.center,
                  decoration:
                      BoxDecoration(shape: BoxShape.circle, color: widget.color),
                  child: widget.child,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- primaryBtn

/// الزرار الرئيسي الموحّد: ممتلئ بلون التمييز، ارتفاع ٥٢ وحواف ١٤، خط ١٦ أبيض عريض.
/// primary=false: نفس المقاسات بخلفية الحقول وحواف رفيعة.
Widget primaryBtn(AppScope a, String label, VoidCallback? f, {bool primary = true}) =>
    Padding(
      padding: const EdgeInsets.only(top: Sp.x8),
      child: GestureDetector(
        onTap: f,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? a.acc[0] : a.pal.inp,
            borderRadius: BorderRadius.circular(Rd.l),
            border: primary ? null : Border.all(color: a.pal.line),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: Fs.bodyL,
                  color: primary ? Colors.white : a.pal.text)),
        ),
      ),
    );

// ---------------------------------------------------------------- showShareSheet

/// شيت مشاركة آيفون لملف PDF: اسم الملف وحجمه + مشاركة / حفظ في الملفات + إلغاء.
/// «مشاركة» بيفتح شيت المشاركة الأصلي (share_plus)، و«حفظ في الملفات» بيفتح
/// نافذة الحفظ الحالية (ReportPdf.save) ويطلع توست بالنتيجة.
Future<void> showShareSheet(BuildContext c,
    {required String name,
    String? kind,
    required Future<Uint8List> Function() build}) async {
  final a = AppScope.of(c);
  final t = a.tr.t;
  // منخزّن الـ Overlay قبل فتح الشيت وبعد قفله عشان التوست يشتغل في كل الأحوال
  final ov = Overlay.of(c, rootOverlay: true);
  await showAppSheet(
    c,
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: Fs.body, fontWeight: FontWeight.w800, color: a.pal.text)),
        const SizedBox(height: Sp.x4),
        Text(kind ?? t('share_pdf_kind'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.sub, color: a.pal.mut)),
        const SizedBox(height: Sp.x16),
        Row(
          children: [
            _shareAction(a, CupertinoIcons.share, t('share_action'), () async {
              Navigator.pop(c);
              // (276) فشل المشاركة بقى له «جرّب تاني» جوه الكبسولة نفسها
              Future<void> run() async {
                final h = showLoadingToastOv(ov, t('pdf_busy'));
                try {
                  final bytes = await build();
                  final dir = await getTemporaryDirectory();
                  final f = File('${dir.path}/$name');
                  await f.writeAsBytes(bytes, flush: true);
                  h.close();
                  await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
                } catch (_) {
                  h.close();
                  toastRetryOv(ov, t('pdf_err'), run, retryLabel: t('retry'));
                }
              }

              await run();
            }),
            const SizedBox(width: Sp.x12),
            _shareAction(a, CupertinoIcons.folder, t('save_to_files'), () async {
              Navigator.pop(c);
              Future<void> run() async {
                final h = showLoadingToastOv(ov, t('pdf_busy'));
                try {
                  final bytes = await build();
                  final ok = await ReportPdf.save(bytes, name);
                  h.close();
                  if (ok) {
                    toastOv(ov, t('pdf_saved'),
                        icon: CupertinoIcons.checkmark_circle_fill);
                  } else {
                    toastRetryOv(ov, t('pdf_err'), run, retryLabel: t('retry'));
                  }
                } catch (_) {
                  h.close();
                  toastRetryOv(ov, t('pdf_err'), run, retryLabel: t('retry'));
                }
              }

              await run();
            }),
          ],
        ),
        primaryBtn(a, t('cancel'), () => Navigator.pop(c), primary: false),
      ],
    ),
    compact: true,
  );
}

Widget _shareAction(AppScope a, IconData icon, String label, Future<void> Function() f) =>
    Expanded(
      child: GestureDetector(
        onTap: () => f(),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: Sp.x14),
          decoration: BoxDecoration(
            color: a.pal.inp,
            borderRadius: BorderRadius.circular(Rd.xl),
            border: Border.all(color: a.pal.line),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 26, color: a.acc[0]),
              const SizedBox(height: 7),
              Text(label,
                  style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w700, color: a.pal.text)),
            ],
          ),
        ),
      ),
    );
