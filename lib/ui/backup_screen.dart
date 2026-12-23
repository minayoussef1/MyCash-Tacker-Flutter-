import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/strings.dart';
import '../core/models/models.dart';
import '../core/storage/profiles.dart';
import '../core/state/app_state.dart';
import '../core/storage/backup.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/backup_stamp.dart';
import '../core/util/format.dart';
import '../core/export/report_pdf.dart';
import '../core/theme/fonts.dart';
import 'backup_hub_screen.dart';
import 'drive_backup_screen.dart';
import 'ios_feedback.dart';
import 'stack_menu.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

void openBackup(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const BackupHubScreen()));


/// تأكيد الاستبدال ثم الاسترجاع (مع نسخة أمان قبلها)
Future<bool> confirmAndRestore(BuildContext context, WidgetRef ref, AppData incoming,
    {DateTime? backupDate, bool older = false}) async {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final cur = ref.read(appProvider);
  final hasLocal = cur.tx.isNotEmpty;
  final head = backupDate == null
      ? t('bk_confirm_nodt').replaceFirst('{b}', d2a(incoming.tx.length))
      : t('bk_confirm_dt')
          .replaceFirst('{dt}', isoDay(backupDate.toLocal()))
          .replaceFirst('{b}', d2a(incoming.tx.length));
  final tail = hasLocal
      ? t('bk_confirm_warn').replaceFirst('{a}', d2a(cur.tx.length))
      : t('bk_confirm_empty');
  // (275) المعاينة: مش أرقام عمليات وبس — كل حاجة بتتغيّر بتتعرض في كلامه،
  // قبل ما يضغط استرجاع. سطر لكل حاجة مختلف بس.
  final lines = _restoreDiff(cur, incoming, t,
      profiles: ref.read(profilesProvider).list.length);
  final ok = await showIosAlert<bool>(
    context,
    title: Row(
      children: [
        if (hasLocal) ...[
          const Icon(CupertinoIcons.exclamationmark_triangle_fill,
              size: 20, color: Sem.exp),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(t('bk_restore_title'),
              style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        ),
      ],
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$head $tail', style: TextStyle(color: a.pal.text, height: 1.6)),
        const SizedBox(height: 8),
        Text(
          t('imp_counts')
              .replaceFirst('{t}', d2a(incoming.tx.length))
              .replaceFirst('{c}', d2a({for (final x in incoming.tx) x.cat}.length))
              .replaceFirst('{w}', d2a(incoming.wallets.length)),
          style: TextStyle(
              fontSize: Fs.sub, fontWeight: FontWeight.w700, color: a.pal.text),
        ),
        if (older) ...[
          const SizedBox(height: 4),
          Text(t('imp_older'),
              style: TextStyle(fontSize: Fs.p12_5, color: a.pal.mut, height: 1.5)),
        ],
        if (lines.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(t('bk_preview_head'),
              style: TextStyle(
                  fontSize: Fs.sub, fontWeight: FontWeight.w800, color: a.pal.text)),
          const SizedBox(height: 4),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(top: Sp.x2),
              child: Text('• $l',
                  style: TextStyle(fontSize: Fs.sub, height: 1.5, color: a.pal.mut)),
            ),
        ],
      ],
    ),
    actions: [
      IosAlertAction(t('cancel'), null),
      IosAlertAction(t('bk_restore_btn'), true, destructive: hasLocal, bold: !hasLocal),
    ],
  );
  if (ok != true) return false;
  await Backup.savePrev(cur);
  ref.read(appProvider.notifier).restoreData(incoming);
  if (context.mounted) {
  }
  return true;
}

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

  /// (417) فشل في مسار النسخ الاحتياطي: تنبيه واحد بدل رسالة بتختفي.
  void _fail(String m) {
    if (!mounted) return;
    showFailureAlert(context,
        title: m, message: m, actionLabel: AppScope.of(context).tr.t('ok'), onAction: () {});
  }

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
      ref.read(appProvider.notifier).setRest('lastBackup', backupStampNow());
      // (410) نجاح من غير رسالة.
    } catch (_) {
      // (276) فشل الحفظ بقى له «جرّب تاني» بدل رسالة تختفي
      if (!mounted) return;
      showFailureAlert(context,
          title: t('bk_file_err'),
          message: t('bk_file_err'),
          actionLabel: t('retry'),
          cancelLabel: t('cancel'),
          onAction: _saveFile);
    }
  }

  Future<void> _pickFile() async {
    final t = AppScope.of(context).tr.t;
    try {
      // (284) الملف ما بيتحمّلش في الذاكرة وقت الاختيار: اختيار فيديو بالغلط
      // كان بياخد كل الرام ويقفل التطبيق. الحجم بيتشاف الأول، والقراءة بتحصل
      // من المسار بعد كده.
      final r = await FilePicker.platform.pickFiles(
          type: FileType.any, withData: false);
      if (r == null || r.files.isEmpty) return;
      final f = r.files.first;
      const cap = 10 * 1024 * 1024;
      if (f.size > cap) {
        _fail(t('imp_too_big'));
        return;
      }
      List<int>? bytes;
      if (f.path != null) {
        final file = File(f.path!);
        if (await file.length() > cap) {
          _fail(t('imp_too_big'));
          return;
        }
        bytes = await file.readAsBytes();
      } else {
        bytes = f.bytes;
      }
      if (bytes == null) {
        _fail(t('bk_read_err'));
        return;
      }
      final text = utf8.decode(bytes, allowMalformed: true);
      // (280) القراءة بتفرّق بين: فاضي / نوع غلط / تالف. كل واحدة ليها رسالة،
      // ومفيش حالة واحدة عامة، ومفيش أي لمس للبيانات الموجودة قبل التأكيد.
      final res = Backup.readText(text);
      if (!res.ok) {
        _fail(switch (res.kind) {
          ImportKind.empty => t('imp_empty'),
          ImportKind.wrongType => t('imp_wrong_type'),
          ImportKind.corrupt => t('imp_corrupt'),
          ImportKind.ok => t('bk_read_err'),
        });
        return;
      }
      // ملف فيه مرفقات (صور/صوت) بيتقرا بالطريقة الكاملة، والباقي عادي.
      final full = text.contains('"files"') ? await Backup.parseFull(text) : null;
      final data = full ?? res.data!;
      if (!mounted) return;
      await confirmAndRestore(context, ref, data, older: res.older);
      await _refresh();
    } catch (_) {
      if (mounted) {
        showFailureAlert(context,
            title: t('bk_file_err'),
            message: t('bk_file_err'),
            actionLabel: t('retry'),
            cancelLabel: t('cancel'),
            onAction: _pickFile);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final autoOn = d.rest['autoBak'] == true;
    final linked = d.rest['driveLinked'] is bool
        ? d.rest['driveLinked'] as bool
        : null;
    final last = d.rest['lastBackup'] is String ? d.rest['lastBackup'] as String : null;
    // (529n) التحذير بقاله فترة اتشال مع كارت الملخص: سطر آخر نسخة تحت صف
    // الدريو بيعرض التاريخ، والحالة «مفيش نسخة» بقت سطر لوحدها.

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('bk_page_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            // (529n) ترتيب مينا: النسخ الاحتياطي (Drive + الجهاز)، بعدين
            // التصدير، بعدين التلقائي. الدريو بقى أول صف في المجموعة بدل
            // شاشة لوحدها، وتحته سطر آخر نسخة.
            IosGroupHeader(title: t('bk_section_backup'), tight: true),
            IosGroup(rows: [
              // (529n) الحالة من علم الاتصال الحقيقي (`driveLinked`): true =
              // متوصل، false = اتلغى، null = مش عارفين — وفي الحالة دي مش
              // بنقول أي حالة، بنسيب سطر آخر نسخة لو موجود.
              _DriveRow(
                title: t('bk_drive_row'),
                sub: linked == true
                    ? (last == null
                        ? t('bk_no_backup_yet')
                        : t('bk_last').replaceFirst('{d}',
                            backupWhenLabel(last, t, a.tr.lang)))
                    : (linked == false ? t('bk_drive_off') : ''),
                subColor: linked == false ? Sem.exp : p.mut,
                onTap: () => openDriveBackup(context),
              ),
              IosRow(
                icon: CupertinoIcons.square_arrow_up,
                color: Sys.blueLight,
                label: t('bk_file_save'),
                onTap: _saveFile,
              ),
              IosRow(
                icon: CupertinoIcons.square_arrow_down,
                color: Sys.incomeLight,
                label: t('bk_file_pick'),
                onTap: _pickFile,
              ),
              if (_hasPrev)
                IosRow(
                  icon: CupertinoIcons.arrow_uturn_left,
                  color: Sys.warningLight,
                  label: t('bk_undo'),
                  onTap: () async {
                    final x = await Backup.readPrev();
                    if (x == null) return;
                    ref.read(appProvider.notifier).restoreData(x);
                    // (410) نجاح من غير رسالة.
                  },
                ),
            ]),
            _iosFoot(a, t('bk_file_hint')),
            IosGroupHeader(title: t('bk_section_export'), tight: true),
            IosGroup(rows: [
              IosRow(
                icon: CupertinoIcons.arrow_up_doc,
                color: Sys.warningLight,
                label: t('bk_xlsx'),
                onTap: () => showShareSheet(context,
                    name: 'mycash-${isoDay(DateTime.now())}.xlsx',
                    kind: t('share_xls_kind'),
                    build: () async => Backup.exportXlsx(d, a.tr)),
              ),
              IosRow(
                icon: CupertinoIcons.doc_richtext,
                color: Sys.blueDark,
                label: t('bk_pdf'),
                onTap: () => showShareSheet(context,
                    name: 'mycash-${isoDay(DateTime.now())}.pdf',
                    build: () => ReportPdf.month(d, a.tr, font: kPdfFontFamily)),
              ),
              IosRow(
                icon: CupertinoIcons.doc_on_doc,
                color: Sys.indigoLight,
                label: t('bk_copy'),
                onTap: () async {
                  await Clipboard.setData(
                      ClipboardData(text: Backup.exportJson(d)));
                  // (410) نجاح من غير رسالة.
                },
              ),
            ]),
            _iosFoot(a, t('bk_export_hint')),
            IosGroup(header: t('bk_section_auto'), rows: [
              _SwitchRow(
                title: t('bk_auto'),
                sub: t('bk_auto_sub').replaceFirst('{n}', fmtNum(3)),
                value: autoOn,
                onChanged: (v) => ref.read(appProvider.notifier).setRest('autoBak', v),
              ),
              IosRow(
                icon: CupertinoIcons.clock,
                color: Sys.indigoLight,
                label: t('bk_now'),
                onTap: () async {
                  await Backup.saveAuto(ref.read(appProvider));
                  await _refresh();
                  // (410) نجاح من غير رسالة.
                },
              ),
            ]),
            if (_autos.isEmpty)
              _iosFoot(a, t('bk_none'))
            else
              IosGroup(header: t('bk_section_prev'), rows: [
                for (final b in _autos)
                  IosRow(
                    icon: CupertinoIcons.doc_text,
                    color: a.acc[0],
                    label: d2a('${b.$1.substring(3, b.$1.length - 5)} • ${(b.$2 / 1024).ceil()} KB'),
                    value: t('bk_restore_item'),
                    onTap: () async {
                      final x = await Backup.readAuto(b.$1);
                      if (x == null) {
                        _fail(t('bk_invalid'));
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
    );
  }
}

Widget _iosFoot(AppScope a, String text) => Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x16),
      child: Text(text, style: TextStyle(fontSize: Fs.p12_5, height: 1.6, color: a.pal.mut)),
    );

/// (529n) صف الدريو: عنوان وسطر تحته (آخر نسخة أو «مش متوصل») وسهم.
class _DriveRow extends StatelessWidget {
  final String title;
  final String sub;
  final Color subColor;
  final VoidCallback onTap;
  const _DriveRow(
      {required this.title,
      required this.sub,
      required this.subColor,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return PressDim(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
            Sp.x12, Sp.x10, Sp.x14, Sp.x10),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Sys.blueLight, borderRadius: BorderRadius.circular(Rd.xs)),
            child: const Icon(CupertinoIcons.cloud_fill,
                size: 18, color: Colors.white),
          ),
          const SizedBox(width: Sp.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w600,
                        color: p.text)),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.small, color: subColor)),
              ],
            ),
          ),
          Icon(CupertinoIcons.chevron_back,
              size: 18, color: p.mut.withValues(alpha: .45)),
        ]),
      ),
    );
  }
}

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
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
      child: Row(
        children: [
          Container(
            width: Ic.tile,
            height: Ic.tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Sys.incomeLight, borderRadius: BorderRadius.circular(Rd.xs)),
            child: const Icon(CupertinoIcons.arrow_2_circlepath, size: Ic.glyph, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
                Text(sub, style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
              ],
            ),
          ),
          IosSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
/// (275) فرق الاسترجاع بكلام المستخدم: كل سطر «اللي عنده → اللي جاي»،
/// والسطور اللي مش هتتغيّر مش بتظهر خالص.
List<String> _restoreDiff(
    AppData cur, AppData inc, String Function(String) t,
    {required int profiles}) {
  final out = <String>[];
  int len(dynamic v) => v is List ? v.length : (v is Map ? v.length : 0);
  int cats(AppData d) => {for (final x in d.tx) x.cat}.length;

  void line(String label, num a, num b) {
    if (a != b) out.add('$label${t('sep_colon')}${d2a(a)} → ${d2a(b)}');
  }

  line(t('bk_diff_tx'), cur.tx.length, inc.tx.length);
  line(t('bk_diff_wal'), cur.wallets.length, inc.wallets.length);
  line(t('bk_diff_cat'), cats(cur), cats(inc));
  line(t('bk_diff_plan'), len(cur.rest['bills']) + len(cur.rest['budgets']),
      len(inc.rest['bills']) + len(inc.rest['budgets']));
  line(t('bk_diff_rec'), len(cur.rest['rec']), len(inc.rest['rec']));
  line(t('bk_diff_sub'), len(cur.rest['subs']), len(inc.rest['subs']));
  line(t('bk_diff_gam'), len(cur.rest['gams']), len(inc.rest['gams']));
  line(t('bk_diff_goal'), len(cur.rest['goals']), len(inc.rest['goals']));

  if (cur.settings.cur != inc.settings.cur) {
    final a = cur.settings.cur.isEmpty ? '-' : cur.settings.cur;
    final b = inc.settings.cur.isEmpty ? '-' : inc.settings.cur;
    out.add('${t('bk_diff_cur')}: $a → $b');
  }
  if (cur.settings.lang != inc.settings.lang) {
    out.add('${t('bk_diff_lang')}: ${_langName(cur.settings.lang)} → '
        '${_langName(inc.settings.lang)}');
  }
  // عدد الحسابات: مش جاي في الملف، بيتقارن باللي على الجهاز
  if (profiles > 1) out.add('${t('bk_diff_prof')}: ${d2a(profiles)}');
  return out;
}

String _langName(String c) => switch (c) {
      'ar' => Tr.langs.firstWhere((l) => l.$1 == 'ar').$2,
      'en' => 'English',
      'fr' => 'Français',
      'de' => 'Deutsch',
      'it' => 'Italiano',
      'zh' => '中文',
      'ja' => '日本語',
      _ => c,
    };
