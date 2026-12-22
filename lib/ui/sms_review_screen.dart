import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/sms/sms_bridge.dart';
import '../core/sms/sms_inbox.dart';
import '../core/sms/sms_review.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'sms_sheets.dart';
import 'ios_nav_bar.dart';
import 'widgets.dart';

/// (527) مراجعة أول تشغيل: بنبص على رسايل البنك القديمة، ونجمّعها لمصادر،
/// والمستخدم هو اللي يقرر يضيف إيه.
///
/// المسح مبيتعملش أوتوماتيك من أي مكان تاني — مرة واحدة، بموافقة، ومن هنا
/// أو من زرار «ابص على رسايلي القديمة» في شاشة رسايل البنك.
class SmsReviewScreen extends ConsumerStatefulWidget {
  const SmsReviewScreen({super.key, this.autoStart = false, this.injected});

  /// true = المستخدم داس «ابدأ» قبل كده، فبنبدأ المسح على طول.
  final bool autoStart;

  /// (527) نتايج جاهزة للعرض بس — بتتستخدم في الستيلز والاختبارات.
  /// null = السلوك الحقيقي: بنمسح من الجانب الأندرويدي زي ما هو.
  final List<SmsReviewRow>? injected;

  @override
  ConsumerState<SmsReviewScreen> createState() => _SmsReviewScreenState();
}

enum _Step { intro, scanning, results, empty, denied }

class _SmsReviewScreenState extends ConsumerState<SmsReviewScreen> {
  _Step _step = _Step.intro;
  List<SmsReviewRow> _rows = const [];

  /// المرسل اللي المستخدم سايبه مشغّل (افتراضي: الكل).
  final Set<String> _off = {};

  @override
  void initState() {
    super.initState();
    final inj = widget.injected;
    if (inj != null) {
      _rows = inj;
      _step = inj.isEmpty ? _Step.empty : _Step.results;
      return;
    }
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  Future<void> _run() async {
    final ok = await SmsBridge.available();
    if (!mounted) return;
    if (!ok) {
      final req = await SmsBridge.request();
      if (!mounted) return;
      final now = await SmsBridge.available();
      if (!mounted) return;
      if (!now) {
        setState(() => _step = _Step.denied);
        return;
      }
      if (!req) {
        // طلب الإذن اتبعت — بنكمل ونشوف النتيجة من available().
      }
    }
    setState(() => _step = _Step.scanning);
    final d = ref.read(appProvider);
    final rows = await SmsReview.scan(d);
    if (!mounted) return;
    ref.read(appProvider.notifier).setRest('smsScanAt',
        DateTime.now().millisecondsSinceEpoch);
    setState(() {
      _rows = rows;
      _step = rows.isEmpty ? _Step.empty : _Step.results;
    });
  }

  void _addSelected() {
    final d = ref.read(appProvider);
    final n = ref.read(appProvider.notifier);
    final picked = [for (final r in _rows) if (!_off.contains(r.key)) r];
    final srcs = [for (final s in SmsInbox.sources(d)) s.toJson()];
    final dismissed = [for (final e in SmsReview.dismissed(d)) e];
    final anchors = <String, dynamic>{};
    final cur = d.rest['balAnchor'];
    if (cur is Map) anchors.addAll(Map<String, dynamic>.from(cur));
    var added = 0;

    for (final r in picked) {
      final exists = srcs.any((s) =>
          '${s['name']}'.toUpperCase() == r.sender.toUpperCase());
      if (!exists) srcs.add({'name': r.sender, 'type': r.type});
      // محفظة مربوطة بالمصدر، ورصيد البداية هو آخر رصيد اتقرا (لو فيه).
      final id = 'w${DateTime.now().millisecondsSinceEpoch}$added';
      final bal = r.balance;
      n.addWallet(Wallet(
        id: id,
        name: r.name,
        ico: r.type == 'wallet' ? '📱' : '🏦',
        open: bal ?? 0,
        extra: const {},
      ));
      n.setWalletSource(id, r.sender);
      if (bal != null && r.balanceAt != null) {
        anchors[id] = {
          'amt': bal,
          'ts': r.balanceAt!.millisecondsSinceEpoch,
          'id': 'review527',
        };
      }
      added++;
    }
    // الباقي (اللي المستخدم شاله) مش هيتقري تاني.
    for (final r in _rows) {
      if (_off.contains(r.key) && !dismissed.contains(r.key)) {
        dismissed.add(r.key);
      }
    }
    n.setRest('smsSenders', srcs);
    n.setRest('smsDismissed', dismissed);
    if (anchors.isNotEmpty) n.setRest('balAnchor', anchors);
    n.setRest('smsOn', true);
    if (mounted) Navigator.of(context).pop(added);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('sms_review_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            if (_step == _Step.intro) ..._intro(a, t, p),
            if (_step == _Step.scanning) _scanning(a, t, p),
            if (_step == _Step.empty) _empty(a, t, p),
            if (_step == _Step.denied) _denied(a, t, p),
            if (_step == _Step.results) ..._results(a, t, p),
          ],
        ),
      ),
    );
  }

  List<Widget> _intro(AppScope a, String Function(String) t, Pal p) => [
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('sms_review_head'),
                  style: TextStyle(
                      fontSize: Fs.p18,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              const SizedBox(height: 6),
              Text(t('sms_review_body'),
                  style:
                      TextStyle(fontSize: Fs.sub, color: p.mut, height: 1.6)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PressDim(
          onTap: _run,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Text(t('sms_review_start'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ),
      ];

  Widget _scanning(AppScope a, String Function(String) t, Pal p) => IosCard(
        child: Row(children: [
          const CupertinoActivityIndicator(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(t('sms_review_scanning'),
                style: TextStyle(fontSize: Fs.sub, color: p.mut)),
          ),
        ]),
      );

  Widget _empty(AppScope a, String Function(String) t, Pal p) => IosCard(
        child: Column(children: [
          Icon(CupertinoIcons.tray, size: 26, color: p.mut),
          const SizedBox(height: 8),
          Text(t('sms_review_empty'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Fs.sub, color: p.mut, height: 1.6)),
        ]),
      );

  Widget _denied(AppScope a, String Function(String) t, Pal p) => IosCard(
        child: Column(children: [
          Icon(CupertinoIcons.lock, size: 26, color: p.mut),
          const SizedBox(height: 8),
          Text(t('sms_review_denied'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Fs.sub, color: p.mut, height: 1.6)),
        ]),
      );

  List<Widget> _results(AppScope a, String Function(String) t, Pal p) {
    final cur = ref.watch(appProvider).settings.cur;
    final on = _rows.length - _off.length;
    return [
      // (529i) عنوان المجموعة نص عادي فوق الكارت، مش كارت أبيض — زي
      // الـgrouped list عند آبل: الهيدر بيعرّف المجموعة، والشرح تحتها في فوتر.
      // (HIG / Lists and tables: «the grouped style uses headers, footers, and
      // additional space to separate groups of data.»)
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x6),
        child: Text(t('sms_review_found').replaceFirst('{n}', d2a(_rows.length)),
            style: TextStyle(fontSize: Fs.small, color: p.mut)),
      ),
      for (final r in _rows)
        Padding(
          padding: const EdgeInsets.only(bottom: Sp.x8),
          child: IosCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(r.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: p.text)),
                        ),
                        if (!r.known) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: Sp.x6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2B01E).withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(Rd.xs),
                            ),
                            child: Text(t('sms_review_unsure'),
                                style: const TextStyle(
                                    fontSize: Fs.cap,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFB07A00))),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 2),
                      // (528) التاريخ اللي يهم هو تاريخ الرصيد، مش تاريخ آخر
                      // رسالة — فمش بيتكرر في سطر العدد.
                      Text(
                        t('sms_review_count').replaceFirst('{n}', d2a(r.count)),
                        style: TextStyle(fontSize: Fs.small, color: p.mut),
                      ),
                      if (r.balance != null) ...[
                        const SizedBox(height: Sp.x2),
                        // (527) أي رصيد بيتعرض جنبه مصدره وتاريخه.
                        Text(
                          t('sms_review_bal')
                              .replaceFirst('{a}', amtText(r.balance!, cur))
                              .replaceFirst('{d}', smsStamp(r.balanceAt!)),
                          style: TextStyle(
                              fontSize: Fs.small,
                              fontWeight: FontWeight.w600,
                              color: p.text),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IosSwitch(
                  label: r.name,
                  value: !_off.contains(r.key),
                  onChanged: (v) => setState(() {
                    if (v) {
                      _off.remove(r.key);
                    } else {
                      _off.add(r.key);
                    }
                  }),
                ),
              ],
            ),
          ),
        ),
      // (529i) الشرح بقى فوتر تحت المجموعة، مش في الهيدر.
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x6, Sp.x16, 0),
        child: Text(t('sms_review_hint'),
            style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.5)),
      ),
      const SizedBox(height: 14),
      PressDim(
        onTap: on == 0 ? null : _addSelected,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on == 0 ? p.inp : a.acc[0],
            borderRadius: BorderRadius.circular(Rd.l),
          ),
          child: Text(t('sms_review_add').replaceFirst('{n}', d2a(on)),
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: on == 0 ? p.mut : Colors.white)),
        ),
      ),
    ];
  }
}
