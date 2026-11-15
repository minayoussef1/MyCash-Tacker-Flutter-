import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/storage/backup.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'stack_menu.dart';
import 'widgets.dart';

void openBackup(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const BackupScreen()));

/// النسخ الاحتياطي: نسخ/استرجاع JSON (بيشتغل مع نسخة التطبيق القديم)، CSV، ونسخ تلقائي.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  List<(String, int)> _autos = [];
  bool _hasPrev = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final l = await Backup.listAuto();
    final p = await Backup.readPrev();
    if (!mounted) return;
    setState(() {
      _autos = l;
      _hasPrev = p != null;
    });
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _btn(AppScope a, String label, VoidCallback f, {bool primary = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: primary ? LinearGradient(colors: a.acc) : null,
              color: primary ? null : a.pal.inp,
              borderRadius: BorderRadius.circular(16),
              border: primary ? null : Border.all(color: a.pal.line),
            ),
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: primary ? Colors.white : a.pal.text)),
          ),
        ),
      );

  /// تأكيد الاستبدال ثم الاسترجاع (مع نسخة أمان قبلها)
  Future<void> _confirmRestore(AppData incoming) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final cur = ref.read(appProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: a.pal.panel,
        content: Text(
          t('bk_confirm')
              .replaceFirst('{a}', '${cur.tx.length}')
              .replaceFirst('{b}', '${incoming.tx.length}'),
          style: TextStyle(color: a.pal.text, height: 1.6),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('bk_restore_btn'), style: const TextStyle(color: Sem.exp))),
        ],
      ),
    );
    if (ok != true) return;
    await Backup.savePrev(cur);
    ref.read(appProvider.notifier).restoreData(incoming);
    await _refresh();
    if (mounted) _toast(t('bk_done'));
  }

  Future<void> _undo() async {
    final a = AppScope.of(context);
    final p = await Backup.readPrev();
    if (p == null) return;
    ref.read(appProvider.notifier).restoreData(p);
    if (mounted) _toast(a.tr.t('bk_undo_done'));
  }

  void _pasteSheet() {
    showAppSheet(
      context,
      _PasteSheet(onRestore: (d) {
        Navigator.pop(context);
        _confirmRestore(d);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final autoOn = d.rest['autoBak'] == true;

    Widget group(String title, List<Widget> kids) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                child: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              ),
              GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids)),
            ],
          ),
        );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.text, size: 20),
                  ),
                  Expanded(
                    child: Text(t('set_backup'),
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              group(t('bk_section_data'), [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    t('bk_summary')
                        .replaceFirst('{t}', '${d.tx.length}')
                        .replaceFirst('{w}', '${d.wallets.length}'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
                  ),
                ),
                _btn(a, t('bk_copy'), () async {
                  await Clipboard.setData(ClipboardData(text: Backup.exportJson(d)));
                  _toast(t('bk_copied'));
                }, primary: true),
                _btn(a, t('bk_restore_text'), _pasteSheet),
                _btn(a, t('bk_csv'), () async {
                  await Clipboard.setData(ClipboardData(text: Backup.exportCsv(d, a.tr)));
                  _toast(t('bk_csv_copied'));
                }),
                if (_hasPrev) _btn(a, t('bk_undo'), _undo),
                Text(t('bk_howto'), style: TextStyle(fontSize: 12, color: p.mut, height: 1.6)),
              ]),
              group(t('bk_section_auto'), [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('bk_auto'),
                              style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          Text(t('bk_auto_sub'), style: TextStyle(fontSize: 12, color: p.mut)),
                        ],
                      ),
                    ),
                    Switch(
                      value: autoOn,
                      activeColor: a.acc[0],
                      onChanged: (v) => ref.read(appProvider.notifier).setRest('autoBak', v),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _btn(a, t('bk_now'), () async {
                  final ok = await Backup.saveAuto(ref.read(appProvider));
                  await _refresh();
                  if (ok) _toast(t('bk_saved'));
                }),
                if (_autos.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(t('bk_none'),
                        textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
                  ),
                for (final b in _autos)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.inp,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.line),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                              '${b.$1.substring(3, b.$1.length - 5)} • ${(b.$2 / 1024).ceil()} KB',
                              style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                        ),
                        TextButton(
                          onPressed: () async {
                            final x = await Backup.readAuto(b.$1);
                            if (x == null) {
                              _toast(t('bk_invalid'));
                              return;
                            }
                            await _confirmRestore(x);
                          },
                          child: Text(t('bk_restore_item')),
                        ),
                      ],
                    ),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasteSheet extends StatefulWidget {
  final ValueChanged<AppData> onRestore;
  const _PasteSheet({required this.onRestore});

  @override
  State<_PasteSheet> createState() => _PasteSheetState();
}

class _PasteSheetState extends State<_PasteSheet> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final sm = ScaffoldMessenger.of(context);
    Widget btn(String l, VoidCallback f, {bool primary = false}) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: primary ? LinearGradient(colors: a.acc) : null,
                color: primary ? null : p.inp,
                borderRadius: BorderRadius.circular(16),
                border: primary ? null : Border.all(color: p.line),
              ),
              child: Text(l,
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: primary ? Colors.white : p.text)),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('bk_restore_text'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _c,
          maxLines: 6,
          minLines: 4,
          style: TextStyle(color: p.text, fontSize: 12),
          decoration: InputDecoration(
            hintText: t('bk_paste_hint'),
            hintStyle: TextStyle(color: p.mut, fontSize: 13),
            filled: true,
            fillColor: p.inp,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.line),
            ),
          ),
        ),
        btn(t('bk_paste_btn'), () async {
          final d = await Clipboard.getData(Clipboard.kTextPlain);
          if (d?.text != null) setState(() => _c.text = d!.text!);
        }),
        btn(t('bk_restore_btn'), () {
          if (_c.text.trim().isEmpty) {
            sm.showSnackBar(SnackBar(content: Text(t('bk_empty_paste'))));
            return;
          }
          final d = Backup.parse(_c.text);
          if (d == null) {
            sm.showSnackBar(SnackBar(content: Text(t('bk_invalid'))));
            return;
          }
          widget.onRestore(d);
        }, primary: true),
      ],
    );
  }
}
