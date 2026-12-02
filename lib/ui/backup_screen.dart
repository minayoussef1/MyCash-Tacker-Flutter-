import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/storage/backup.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'backup_hub_screen.dart';
import 'kit.dart';
import 'stack_menu.dart';
import 'ios_list.dart';
import 'widgets.dart';

void openBackup(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const BackupHubScreen()));

void openTransfer(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const TransferScreen()));

/// تأكيد الاستبدال ثم الاسترجاع (مع نسخة أمان قبلها)
Future<bool> confirmAndRestore(BuildContext context, WidgetRef ref, AppData incoming,
    {DateTime? backupDate}) async {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final cur = ref.read(appProvider);
  final hasLocal = cur.tx.isNotEmpty;
  final head = backupDate == null
      ? t('bk_confirm_nodt').replaceFirst('{b}', '${incoming.tx.length}')
      : t('bk_confirm_dt')
          .replaceFirst('{dt}', isoDay(backupDate.toLocal()))
          .replaceFirst('{b}', '${incoming.tx.length}');
  final tail = hasLocal
      ? t('bk_confirm_warn').replaceFirst('{a}', '${cur.tx.length}')
      : t('bk_confirm_empty');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: a.pal.panel,
      title: Row(
        children: [
          if (hasLocal) ...[
            const Icon(CupertinoIcons.exclamationmark_triangle_fill,
                size: 20, color: Sem.exp),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(t('bk_restore_title'),
                style: TextStyle(color: a.pal.text, fontSize: 17)),
          ),
        ],
      ),
      content: Text('$head $tail', style: TextStyle(color: a.pal.text, height: 1.6)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('bk_restore_btn'),
                style: TextStyle(
                    color: hasLocal ? Sem.exp : a.acc[0], fontWeight: FontWeight.w700))),
      ],
    ),
  );
  if (ok != true) return false;
  await Backup.savePrev(cur);
  ref.read(appProvider.notifier).restoreData(incoming);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('bk_done'))));
  }
  return true;
}

Widget _screenHeader(BuildContext context, AppScope a, String title) =>
    IosSubHeader(title: title);

Widget _bigBtn(AppScope a, String label, VoidCallback f, {bool primary = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: f,
        child: Container(
          height: 52,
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
                  fontSize: 15.5,
                  color: primary ? Colors.white : a.pal.text)),
        ),
      ),
    );

Widget _group(AppScope a, String title, List<Widget> kids) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: a.pal.mut)),
          ),
          IosCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
          ),
        ],
      ),
    );

/// النسخ الاحتياطي: حفظ في ملف + استرجاع من ملف + نسخ تلقائي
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

  Future<void> _saveFile() async {
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    final name = 'mycash-backup-${isoDay(DateTime.now())}.json';
    try {
      final bytes = Uint8List.fromList(utf8.encode(await Backup.exportFull(d)));
      final p = await FilePicker.platform.saveFile(
        dialogTitle: t('bk_file_save'),
        fileName: name,
        bytes: bytes,
      );
      if (p == null) return; // اتلغى
      ref.read(appProvider.notifier).setRest('lastBackup', isoDay(DateTime.now()));
      _toast(t('bk_file_saved'));
    } catch (_) {
      _toast(t('bk_file_err'));
    }
  }

  Future<void> _pickFile() async {
    final t = AppScope.of(context).tr.t;
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
      if (r == null || r.files.isEmpty) return;
      final f = r.files.first;
      List<int>? bytes = f.bytes;
      if (bytes == null && f.path != null) bytes = await File(f.path!).readAsBytes();
      if (bytes == null) {
        _toast(t('bk_read_err'));
        return;
      }
      final data = await Backup.parseFull(utf8.decode(bytes, allowMalformed: true));
      if (data == null) {
        _toast(t('bk_read_err'));
        return;
      }
      if (!mounted) return;
      await confirmAndRestore(context, ref, data);
      await _refresh();
    } catch (_) {
      if (mounted) _toast(t('bk_file_err'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final ar = a.tr.isAr;
    final d = ref.watch(appProvider);
    final autoOn = d.rest['autoBak'] == true;
    final last = d.rest['lastBackup'] is String ? d.rest['lastBackup'] as String : null;
    final lastDt = last == null ? null : DateTime.tryParse(last);
    final stale = lastDt == null || DateTime.now().difference(lastDt).inDays > 14;

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _screenHeader(context, a, ar ? 'نسخ واسترجاع من الجهاز' : 'Back up or restore from device'),
              _iosHdr(a, t('bk_section_data')),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('bk_summary')
                          .replaceFirst('{t}', '${d.tx.length}')
                          .replaceFirst('{w}', '${d.wallets.length}'),
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: p.text),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      last == null ? t('bk_never') : t('bk_last').replaceFirst('{d}', last),
                      style: TextStyle(fontSize: 13, color: stale ? Sem.exp : p.mut, fontWeight: FontWeight.w600),
                    ),
                    if (stale && d.tx.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(t('bk_stale'), style: TextStyle(fontSize: 12, color: p.mut)),
                      ),
                  ],
                ),
              ),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.square_arrow_up,
                  color: const Color(0xFF007AFF),
                  label: t('bk_file_save'),
                  onTap: _saveFile,
                ),
                IosRow(
                  icon: CupertinoIcons.square_arrow_down,
                  color: const Color(0xFF34C759),
                  label: t('bk_file_pick'),
                  onTap: _pickFile,
                ),
                if (_hasPrev)
                  IosRow(
                    icon: CupertinoIcons.arrow_uturn_left,
                    color: const Color(0xFFFF9500),
                    label: t('bk_undo').replaceFirst('↩️ ', ''),
                    onTap: () async {
                      final x = await Backup.readPrev();
                      if (x == null) return;
                      ref.read(appProvider.notifier).restoreData(x);
                      if (mounted) _toast(t('bk_undo_done'));
                    },
                  ),
              ]),
              _iosFoot(a, t('bk_file_hint')),
              _iosHdr(a, t('bk_section_auto')),
              IosGroup(rows: [
                _SwitchRow(
                  title: t('bk_auto'),
                  sub: t('bk_auto_sub'),
                  value: autoOn,
                  onChanged: (v) => ref.read(appProvider.notifier).setRest('autoBak', v),
                ),
                IosRow(
                  icon: CupertinoIcons.clock,
                  color: const Color(0xFF5856D6),
                  label: t('bk_now'),
                  onTap: () async {
                    final ok = await Backup.saveAuto(ref.read(appProvider));
                    await _refresh();
                    if (ok) _toast(t('bk_saved'));
                  },
                ),
              ]),
              if (_autos.isEmpty)
                _iosFoot(a, t('bk_none'))
              else
                IosGroup(rows: [
                  for (final b in _autos)
                    IosRow(
                      icon: CupertinoIcons.doc_text,
                      color: const Color(0xFF8E8E93),
                      label: '${b.$1.substring(3, b.$1.length - 5)} • ${(b.$2 / 1024).ceil()} KB',
                      value: t('bk_restore_item'),
                      onTap: () async {
                        final x = await Backup.readAuto(b.$1);
                        if (x == null) {
                          _toast(t('bk_invalid'));
                          return;
                        }
                        if (!mounted) return;
                        await confirmAndRestore(context, ref, x);
                        await _refresh();
                      },
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _iosHdr(AppScope a, String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: a.pal.mut)),
    );

Widget _iosFoot(AppScope a, String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Text(text, style: TextStyle(fontSize: 12.5, height: 1.6, color: a.pal.mut)),
    );

/// صف iOS فيه عنوان وسطر صغير تحته وسويتش في الآخر
class _SwitchRow extends StatelessWidget {
  final String title, sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({required this.title, required this.sub, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFF34C759), borderRadius: BorderRadius.circular(7)),
            child: const Icon(CupertinoIcons.arrow_2_circlepath, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
                Text(sub, style: TextStyle(fontSize: 12.5, color: p.mut)),
              ],
            ),
          ),
          IosSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// التحويل بين الأجهزة: نسخ/لصق نص + CSV (زي القديم)
class TransferScreen extends ConsumerWidget {
  const TransferScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    void toast(String m) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              _screenHeader(context, a, t('set_transfer')),
              _group(a, t('bk_section_data'), [
                _bigBtn(a, t('bk_copy'), () async {
                  await Clipboard.setData(ClipboardData(text: Backup.exportJson(d)));
                  toast(t('bk_copied'));
                }, primary: true),
                _bigBtn(a, t('bk_restore_text'), () {
                  showAppSheet(
                    context,
                    _PasteSheet(onRestore: (x) {
                      Navigator.pop(context);
                      confirmAndRestore(context, ref, x);
                    }),
                  );
                }),
                _bigBtn(a, t('bk_csv'), () async {
                  await Clipboard.setData(ClipboardData(text: Backup.exportCsv(d, a.tr)));
                  toast(t('bk_csv_copied'));
                }),
                Text(t('bk_howto'), style: TextStyle(fontSize: 12, color: p.mut, height: 1.7)),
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
        btn(t('bk_restore_btn'), () async {
          if (_c.text.trim().isEmpty) {
            sm.showSnackBar(SnackBar(content: Text(t('bk_empty_paste'))));
            return;
          }
          final d = await Backup.parseFull(_c.text);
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
