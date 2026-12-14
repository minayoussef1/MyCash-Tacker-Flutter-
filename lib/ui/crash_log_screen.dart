import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../core/log/crash_log.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';
import 'kit.dart';

/// آخر الأخطاء اللي حصلت على الجهاز ده. السجل محلي بالكامل: مفيش أي حاجة
/// بتتبعت لوحدها، وفيه زرار مشاركة لو المستخدم عايز يبعته بنفسه.
class CrashLogScreen extends ConsumerStatefulWidget {
  const CrashLogScreen({super.key});

  @override
  ConsumerState<CrashLogScreen> createState() => _CrashLogScreenState();
}

class _CrashLogScreenState extends ConsumerState<CrashLogScreen> {
  List<CrashEntry>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await CrashLog.read();
    if (mounted) setState(() => _items = r);
  }

  Future<void> _share() async {
    final f = await CrashLog.shareFile();
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path)],
      subject: 'MyCash errors',
    ));
  }

  Future<void> _clear() async {
    await CrashLog.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final items = _items;

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
            children: [
              IosSubHeader(title: t('log_title')),
              IosCard(
                child: Text(t('log_note'),
                    style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
              ),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.share,
                  color: const Color(0xFF0A84FF),
                  label: t('log_share'),
                  onTap: _share,
                ),
                IosRow(
                  icon: CupertinoIcons.trash,
                  color: const Color(0xFFFF3B30),
                  label: t('log_clear'),
                  onTap: _clear,
                ),
              ]),
              if (items == null)
                Padding(
                  padding: const EdgeInsets.only(top: Sp.x20),
                  child: Column(
                    children: [
                      const Center(child: CupertinoActivityIndicator()),
                      const SizedBox(height: Sp.x8),
                      // (311) P3-05: السبينر لوحده مايقولش حاجة
                      Text(t('log_loading'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ],
                  ),
                )
              else if (items.isEmpty)
                IosCard(
                  child: Column(
                    children: [
                      Icon(CupertinoIcons.checkmark_shield,
                          size: 26, color: const Color(0xFF34C759)),
                      const SizedBox(height: 8),
                      Text(t('log_empty'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: Fs.sub, color: p.mut, height: 1.6)),
                    ],
                  ),
                )
              else ...[
                const SizedBox(height: 4),
                IosSubHeader(title: t('log_last')),
                for (final e in items) _EntryCard(entry: e),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatefulWidget {
  final CrashEntry entry;
  const _EntryCard({required this.entry});

  @override
  State<_EntryCard> createState() => _EntryCardState();
}

class _EntryCardState extends State<_EntryCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final e = widget.entry;
    return IosCard(
      onTap: () => setState(() => _open = !_open),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                  _open
                      ? CupertinoIcons.chevron_down
                      // (320) السهم قاعد على حرف البداية، فبيشاور عليه
                      : chevIconOf(context, start: true),
                  size: 14,
                  color: p.mut),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    '${d2a(e.at.day)}/${d2a(e.at.month)} ${d2a(e.at.hour)}:${d2a(e.at.minute.toString().padLeft(2, '0'))}',
                    style: TextStyle(
                        fontSize: Fs.small,
                        fontWeight: FontWeight.w700,
                        color: p.mut)),
              ),
              if (e.kind.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: Sp.x2),
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(e.kind,
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: p.mut)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(e.head,
              style: TextStyle(
                  fontSize: Fs.sub, height: 1.5, color: p.text)),
          if (e.device.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(e.device,
                style: TextStyle(fontSize: 11.5, color: p.mut)),
          ],
          if (_open) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Sp.x10),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.s),
              ),
              child: Text(e.stack,
                  style: TextStyle(
                      fontSize: Fs.cap, height: 1.45, color: p.mut)),
            ),
          ],
        ],
      ),
    );
  }
}
