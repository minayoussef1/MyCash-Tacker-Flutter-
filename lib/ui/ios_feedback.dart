import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/export/report_pdf.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/theme/display_prefs.dart';
import 'stack_menu.dart';
import 'ios_list.dart';
import '../core/theme/sys.dart';

/// عناصر واجهة آيفون الموحّدة (178):
/// showBusy/showBusyOv: كبسولة فيها سبينر آيفون رفيع، وتفضل ظاهرة لحد ما
///   تقفلها بـ BusyHandle.close(). (417) كبسولات الرسائل اللي بتختفي اتشالت:
///   النجاح بيمشي ساكت، والفشل أليرت بزر واحد.
/// EmptyState: الشاشة الفاضية الموحّدة (أيقونة كبيرة في دايرة رمادية + سطرين).
/// primaryBtn: الزرار الرئيسي الموحّد (ممتلئ بلون التمييز، ارتفاع ٥٢ وحواف ١٤).
/// showShareSheet: شيت مشاركة آيفون للـ PDF (مشاركة / حفظ في الملفات).

// ---------------------------------------------------------------- Busy HUD

/// مقبض الهود اللي بيتقفل يدوي (للتحميل). close() بتعمل انطفاء ناعم وبعده إزالة.
/// (417) الكبسولة اللي كانت بتطلع رسالة وتختفي اتشالت بالكامل: النجاح بيمشي
/// ساكت، والفشل أليرت بزر. اللي فضل هو سبينر الانتظار (تصدير PDF).
class BusyHandle {
  BusyHandle._();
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

BusyHandle _showBusy(OverlayState ov) {
  final h = BusyHandle._();
  late OverlayEntry e;
  e = OverlayEntry(
    builder: (_) => _BusySpinner(closing: h.closing, onGone: h._remove),
  );
  h._entry = e;
  ov.insert(e);
  return h;
}

/// (495) سبينر مركزي بيقفل بالمقبض. مفيش نص ولا كبسولة.
BusyHandle showBusy(BuildContext c) =>
    showBusyOv(Overlay.of(c, rootOverlay: true));

BusyHandle showBusyOv(OverlayState ov) => _showBusy(ov);

/// (495) التحميل بقى سبينر مركزي زي UIActivityIndicator: من غير كبسولة، من
/// غير نص، ومن غير أي سطح عائم فوق الصفحة. الحاجز شفاف وبياخد اللمس لحد ما
/// الشغل يخلص.
class _BusySpinner extends StatelessWidget {
  final ValueNotifier<bool> closing;
  final VoidCallback onGone;
  const _BusySpinner({required this.closing, required this.onGone});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Colors.transparent),
        Center(
          child: Semantics(
            liveRegion: true,
            label: AppScope.of(context).tr.t('pdf_busy'),
            child: CupertinoActivityIndicator(
                radius: 14, color: dark ? Colors.white : Sys.grayLight),
          ),
        ),
      ],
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
              const SizedBox(height: Sp.x12),
              // (529) الحالة الفاضية في آبل فعلها زرار نصي بلون التمييز، مش
              // زرار أزرق ممتلئ — الممتلئ في آبل للـalerts والديلوجات.
              PressDim(
                onTap: onBtn,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
                  child: Text(btnLabel!,
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w600,
                          color: a.acc[0])),
                ),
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
      child: PressDim(
        onTap: f,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? a.acc[0] : a.pal.inp,
            borderRadius: BorderRadius.circular(Rd.l),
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
                final h = showBusyOv(ov);
                try {
                  final bytes = await build();
                  final dir = await getTemporaryDirectory();
                  final f = File('${dir.path}/$name');
                  await f.writeAsBytes(bytes, flush: true);
                  h.close();
                  await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
                } catch (_) {
                  h.close();
                  showFailureAlert(c,
                      title: t('pdf_err'),
                      message: t('pdf_err'),
                      actionLabel: t('retry'),
                      cancelLabel: t('cancel'),
                      onAction: run);
                }
              }

              await run();
            }),
            const SizedBox(width: Sp.x12),
            _shareAction(a, CupertinoIcons.folder, t('save_to_files'), () async {
              Navigator.pop(c);
              Future<void> run() async {
                final h = showBusyOv(ov);
                try {
                  final bytes = await build();
                  final ok = await ReportPdf.save(bytes, name);
                  h.close();
                  if (ok) {
                  } else {
                    showFailureAlert(c,
                      title: t('pdf_err'),
                      message: t('pdf_err'),
                      actionLabel: t('retry'),
                      cancelLabel: t('cancel'),
                      onAction: run);
                  }
                } catch (_) {
                  h.close();
                  showFailureAlert(c,
                      title: t('pdf_err'),
                      message: t('pdf_err'),
                      actionLabel: t('retry'),
                      cancelLabel: t('cancel'),
                      onAction: run);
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
