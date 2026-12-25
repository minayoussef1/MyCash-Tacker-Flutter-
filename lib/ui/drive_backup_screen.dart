import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/i18n/fill.dart';
import '../core/i18n/names.dart';
import '../core/util/backup_stamp.dart';
import '../core/state/app_state.dart';
import '../core/storage/backup.dart';
import '../core/storage/drive_auto.dart';
import '../core/storage/drive_sync.dart';
import 'stack_menu.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
import 'backup_pass_sheet.dart';
import 'backup_screen.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'kit.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

Future<void> openDriveBackup(BuildContext c, {bool autoBackup = false, DriveFile? restore}) =>
    Navigator.of(c, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => DriveBackupScreen(autoBackup: autoBackup, autoRestore: restore)));

class DriveBackupScreen extends ConsumerStatefulWidget {
  final bool autoBackup;
  final DriveFile? autoRestore;

  /// (498) حقن للتِستات والستِلات بس: الإيميل والملفات بيدخلوا من هنا بدل
  /// جوجل، عشان الشاشة تترندر من غير شبكة. في التطبيق دايمًا null.
  @visibleForTesting
  final String? debugEmail;
  @visibleForTesting
  final List<DriveFile>? debugFiles;

  const DriveBackupScreen(
      {super.key,
      this.autoBackup = false,
      this.autoRestore,
      this.debugEmail,
      this.debugFiles});

  @override
  ConsumerState<DriveBackupScreen> createState() => _DriveBackupScreenState();
}

class _DriveBackupScreenState extends ConsumerState<DriveBackupScreen> {
  String? _email;
  List<DriveFile> _files = [];
  bool _hasPass = false;
  bool _busy = false;
  bool _notExempt = false;

  /// (560) سبب إن المفتاح رجع مقفول: بيظهر سطر واحد تحت المجموعة.
  String? _why;

  /// تنبيه البطارية اترفض في الجلسة دي - مش هنرجّعه تاني فيها.
  static bool _batDismissed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// هل فيه باسورد محفوظة على الجهاز؟ (بتتخزّن لما النسخ التلقائي يتفعّل)
  Future<void> _refreshPassFlag() async {
    final p = await DriveAuto.savedPass();
    if (mounted) {
      setState(() => _hasPass = p != null && p.length >= _kBackupPassMin);
    }
  }

  Future<void> _init() async {
    final e = widget.debugEmail ?? await DriveSync.silent();
    if (!mounted) return;
    setState(() {
      _email = e;
      if (widget.debugFiles != null) _files = widget.debugFiles!;
    });
    if (e != null && widget.debugFiles == null) await _reload();
    await _checkBattery();
    await _refreshPassFlag();
    await _autoFromHub();
  }

  /// طلبات جاية من هب النسخ: نسخة فورية أو فتح استرجاع نسخة معيّنة - نفس تدفّق الشاشة بالظبط
  Future<void> _autoFromHub() async {
    final want = widget.autoRestore;
    if (want != null) {
      DriveFile? f;
      for (final x in _files) {
        if (x.id == want.id) {
          f = x;
          break;
        }
      }
      if (!mounted) return;
      if (f != null) {
        await _restore(f);
      } else {
      }
      return;
    }
    if (widget.autoBackup && _email != null) {
      await _backup();
    }
  }

  /// هل التطبيق مستثنى من توفير البطارية؟ بيتحدّث بهدوء ومن غير ما يبوظ أي حاجة.
  Future<void> _checkBattery() async {
    try {
      if (DriveAuto.freq(ref.read(appProvider)) == 'off') {
        if (mounted && _notExempt) setState(() => _notExempt = false);
        return;
      }
      final st = await Permission.ignoreBatteryOptimizations.status;
      if (mounted) setState(() => _notExempt = !st.isGranted);
    } catch (_) {}
  }

  String _s(String ar, String en) => AppScope.of(context).tr.isAr ? ar : en;

  /// (417) فشل في النسخ على درايف: أليرت بزر واحد. مفيش «إعادة المحاولة»
  /// إلا حيث فيه مسار إعادة محاولة حقيقي من نفس النقطة، وإلا الزر بيكدب.
  void _alert(String m) {
    final pal = AppScope.of(context).pal;
    showIosAlert<void>(
      context,
      title: Text(m, style: TextStyle(color: pal.text)),
      content: const SizedBox.shrink(),
      actions: [IosAlertAction(AppScope.of(context).tr.t('ok'), null, bold: true)],
    );
  }

  Future<void> _reload() async {
    try {
      final l = await DriveSync.list();
      if (mounted) setState(() => _files = l);
    } catch (_) {
      if (mounted) _alert(AppScope.of(context).tr.t('dbk_could_not_read_backups'));
    }
  }

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final e = await DriveSync.signInWithRetry();
      if (!mounted) return;
      setState(() => _email = e);
      // (529n) علم الاتصال الحقيقي: بيتكتب لما التفويض ينجح، وبيتشال لما
      // يتلغى. قبل كده الحالة كانت بتتخمّن من وجود كلمة سر محفوظة.
      if (e != null) {
        ref.read(appProvider.notifier).setRest('driveLinked', true);
        await _reload();
      }
      if (e != null && DriveSync.lastSignInRetried && mounted) {
      }
    } on DriveAuthError catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      await _showAuthError(err);
    } catch (err) {
      if (mounted) {
        _alert(AppScope.of(context).tr.t('dbk_sign_in_failed_check') +
            ' ($err)');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// شرح قصير حسب كود الحالة اللي جوجل رجّعته.
  String _hint(int? status) {
    switch (status) {
      case 8:
        return AppScope.of(context).tr.t('dbk_temporary_internal_error_from');
      case 10:
        return AppScope.of(context).tr.t('dbk_oauth_client_mismatch_client');
      case 12500:
        return AppScope.of(context).tr.t('dbk_google_rejected_the_request');
      case 12501:
        return AppScope.of(context).tr.t('dbk_sign_in_was_cancelled');
      default:
        return '';
    }
  }

  /// بيعرض التفاصيل الكاملة (كود/رسالة/details) وبنسخة للنسخ، مع زرار محاولة تانية.
  Future<void> _showAuthError(DriveAuthError e) async {
    final a = AppScope.of(context);
    final detail = 'code: ${e.code}\n'
        'status: ${e.status ?? '-'}\n'
        'message: ${e.message.isEmpty ? '-' : e.message}\n'
        'details: ${e.details.isEmpty ? '-' : e.details}';
    final hint = _hint(e.status);
    final retry = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(AppScope.of(context).tr.t('dbk_sign_in_failed'),
            style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(detail, style: TextStyle(color: a.pal.text, fontSize: Fs.small, height: 1.6)),
              if (hint.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(hint, style: TextStyle(color: a.pal.mut, fontSize: Fs.p12_5, height: 1.6)),
              ],
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: detail));
              if (ctx.mounted) Navigator.pop(ctx, false);
            },
            child: Text(AppScope.of(context).tr.t('dbk_copy')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppScope.of(context).tr.t('dbk_try_again')),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(a.tr.t('cancel')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (retry == true) await _signIn();
  }

  Future<void> _signOut() async {
    await DriveSync.signOut();
    ref.read(appProvider.notifier).setRest('driveLinked', false);
    if (mounted) setState(() {
      _email = null;
      _files = [];
    });
  }

  /// بيسأل عن كلمة سر النسخة. confirm=true بيطلبها مرتين.
  /// [note] نص زيادة تحت العنوان (مثلاً سبب الطلب في حالة الحذف).
  Future<String?> _askPass({required bool confirm, String? note}) async {
    final a = AppScope.of(context);
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    final f1 = FocusNode();
    final f2 = FocusNode();
    final ch = TextEditingController();
    final err = ValueNotifier<String?>(null);
    final strength = ValueNotifier<int>(0);
    c1.addListener(() => strength.value = _passStrength(c1.text));
    String? hint;
    if (!confirm) {
      final h = (await DriveAuto.savedHint())?.trim() ?? '';
      if (h.isNotEmpty) hint = h;
    }
    final r = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(AppScope.of(context).tr.t('dbk_backup_password'),
            style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Material(
          type: MaterialType.transparency,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(bottom: Sp.x10),
                child: Text(note,
                    style: TextStyle(color: a.pal.mut, fontSize: Fs.p12_5, height: 1.5)),
              ),
            if (confirm)
              Padding(
                padding: const EdgeInsets.only(bottom: Sp.x10),
                child: Text(
                    AppScope.of(context).tr.t('dbk_if_you_forget_it'),
                    style: TextStyle(color: a.pal.mut, fontSize: Fs.p12_5)),
              ),
            _PassField(
              controller: c1,
              hint: AppScope.of(context).tr.t('dbk_password'),
              textColor: a.pal.text,
              iconColor: a.pal.mut,
              autofocus: true,
              focusNode: f1,
            ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: Sp.x8),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.lightbulb, size: 15, color: a.pal.mut),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${AppScope.of(context).tr.t('dbk_your_hint')}: $hint',
                          style: TextStyle(
                              color: a.pal.mut, fontSize: Fs.p12_5, height: 1.4)),
                    ),
                  ],
                ),
              ),
            if (confirm)
              ValueListenableBuilder<int>(
                valueListenable: strength,
                builder: (_, v, __) => v == 0
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: Sp.x8),
                        child: Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: v / 3,
                                  minHeight: 4,
                                  backgroundColor: a.pal.line,
                                  valueColor: AlwaysStoppedAnimation(v == 1
                                      ? Sem.exp
                                      : v == 2
                                          ? Colors.amber.shade700
                                          : Sem.inc),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                                v == 1
                                    ? AppScope.of(context).tr.t('dbk_weak')
                                    : v == 2
                                        ? AppScope.of(context).tr.t('dbk_medium')
                                        : AppScope.of(context).tr.t('dbk_strong'),
                                style: TextStyle(fontSize: Fs.small, color: a.pal.mut)),
                          ],
                        ),
                      ),
              ),
            if (confirm) ...[
              const SizedBox(height: 8),
              _PassField(
                controller: c2,
                hint: AppScope.of(context).tr.t('dbk_repeat_it'),
                textColor: a.pal.text,
                iconColor: a.pal.mut,
                focusNode: f2,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ch,
                maxLength: 60,
                style: TextStyle(color: a.pal.text),
                decoration: InputDecoration(
                  hintText: AppScope.of(context).tr.t('dbk_optional_hint_stored_on'),
                  counterText: '',
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(top: Sp.x8),
              child: Text(
                _s(AppScope.of(context).tr.t('dbk_pass_min').replaceAll('{n}', '$_kBackupPassMin'),
                    'At least $_kBackupPassMin characters - mixing letters and numbers is better'),
                style: TextStyle(color: a.pal.mut, fontSize: Fs.small, height: 1.4),
              ),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: err,
              builder: (_, e, __) => e == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: Sp.x10),
                      child: Row(
                        children: [
                          Icon(CupertinoIcons.exclamationmark_circle_fill,
                              size: 16, color: Sem.exp),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(e,
                                style: TextStyle(
                                    color: Sem.exp, fontSize: Fs.p12_5, height: 1.4)),
                          ),
                        ],
                      ),
                    ),
            ),
            Center(
              child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
                onPressed: () => _forgotInfo(ctx),
                child: Text(AppScope.of(context).tr.t('dbk_forgot_password'),
                    style: TextStyle(fontSize: Fs.sub, color: a.pal.mut)),
              ),
            ),
          ],
          ),
        ),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx), child: Text(a.tr.t('cancel'))),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () async {
              final p = c1.text;
              err.value = null;
              final issue = _backupPassIssue(p, confirm: confirm, again: c2.text);
              if (issue == 'short') {
                err.value = _s(
                    AppScope.of(context).tr.t('dbk_pass_short').replaceAll('{n}', '$_kBackupPassMin'),
                    'Password is too short - at least $_kBackupPassMin characters');
                f1.requestFocus();
                return;
              }
              if (issue == 'mismatch') {
                err.value = AppScope.of(context).tr.t('dbk_the_two_passwords_do');
                f2.requestFocus();
                c2.selection =
                    TextSelection(baseOffset: 0, extentOffset: c2.text.length);
                return;
              }
              if (confirm) {
                final h = ch.text.trim();
                if (h.isEmpty) {
                  await DriveAuto.clearHint();
                } else {
                  await DriveAuto.saveHint(h);
                }
              }
              Navigator.pop(ctx, p);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
    c1.dispose();
    c2.dispose();
    f1.dispose();
    f2.dispose();
    ch.dispose();
    err.dispose();
    strength.dispose();
    return r;
  }

  /// (370) كلمة السر بتظهر مرة واحدة: النسخة بتعيش على درايف بعد الموبايل،
  /// وكلمة السر هي الحاجة الوحيدة اللي مابتعيشش معاه. فقبل أول نسخة بنوريها
  /// له في خانة بنسخ، وبنطلب إقرار إنه حفظها برّه الموبايل. مفيش تخطي
  /// ومفيش قفل الديالوج من برّه — الزرار بيفضل مقفول لحد الإقرار.
  Future<bool> _confirmSavedOnce(String pass) async {
    final a = AppScope.of(context);
    final acked = ValueNotifier<bool>(false);
    final ok = await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(AppScope.of(context).tr.t('dbk_this_password_is_shown'),
            style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Text(
                AppScope.of(context).tr.t('dbk_the_backup_lives_in'),
                style: TextStyle(color: a.pal.mut, fontSize: Fs.sub, height: 1.6)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x8),
              decoration: BoxDecoration(
                color: a.pal.inp,
                borderRadius: BorderRadius.circular(Rd.s),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(pass,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w700,
                            color: a.pal.text)),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: pass));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(Sp.x6),
                      child: Icon(CupertinoIcons.doc_on_doc,
                          size: 20, color: a.acc[0]),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => acked.value = !acked.value,
              child: Row(
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: acked,
                    builder: (c, v, _) => Icon(
                        v
                            ? CupertinoIcons.checkmark_square_fill
                            : CupertinoIcons.square,
                        size: 22,
                        color: v ? Sys.incomeLight : a.pal.mut),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        AppScope.of(context).tr.t('dbk_i_saved_it_outside'),
                        style: TextStyle(fontSize: Fs.sub, color: a.pal.text, height: 1.4)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: acked,
            builder: (c, v, _) => CupertinoDialogAction(
              isDefaultAction: v,
              onPressed: v ? () => Navigator.pop(ctx, true) : null,
              child: Text(AppScope.of(context).tr.t('dbk_done_make_the_backup')),
            ),
          ),
        ],
      ),
    );
    acked.dispose();
    return ok == true;
  }

  /// "نسيت الباسورد؟" - توضيح صادق من غير أي وهم استرجاع + طريق واحد مفيد.
  Future<void> _forgotInfo(BuildContext passCtx) async {
    final a = AppScope.of(context);
    final make = await showCupertinoDialog<bool>(
      context: passCtx,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(AppScope.of(context).tr.t('dbk_forgot_the_password'),
            style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Text(
          AppScope.of(context).tr.t('dbk_the_backup_is_encrypted'),
          style: TextStyle(color: a.pal.mut, fontSize: Fs.p13_5, height: 1.6),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppScope.of(context).tr.t('dbk_back')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppScope.of(context).tr.t('dbk_new_backup_new_password')),
          ),
        ],
      ),
    );
    if (make == true && mounted) {
      Navigator.pop(passCtx);
      await _backup(newPass: true);
    }
  }

  Future<void> _backup({bool newPass = false}) async {
    var pass = newPass ? null : await DriveAuto.savedPass();
    if (pass == null || pass.length < _kBackupPassMin) {
      pass = await _askPass(confirm: true);
      if (pass == null || !mounted) return;
      // (370) أول ما الكلمة تتولد، بتظهر مرة واحدة وقبل أي رفع.
      if (!await _confirmSavedOnce(pass)) return;
      if (!mounted) return;
    }
    if (!mounted) return;
    // طريق "نسيت الباسورد": لو التلقائي شغّال، الباسورد الجديدة تبقى هي المخزّنة،
    // وإلا النسخ الجاية هتتشفّر بالقديمة اللي اتنسيت.
    if (newPass && DriveAuto.freq(ref.read(appProvider)) != 'off') {
      await DriveAuto.savePass(pass);
    }
    setState(() => _busy = true);
    try {
      final d = ref.read(appProvider);
      final plain = await Backup.exportFull(d);
      final enc = await DriveSync.encryptText(plain, pass);
      final name = 'mycash-${DateTime.now().toUtc().millisecondsSinceEpoch}.enc.json';
      await DriveSync.upload(name, enc);
      ref.read(appProvider.notifier).setRest('lastBackup', backupStampNow());
      await _reload();
      await _refreshPassFlag();
    } catch (_) {
      if (mounted) _alert(AppScope.of(context).tr.t('dbk_backup_upload_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore(DriveFile f) async {
    final pass = await _askPass(confirm: false);
    if (pass == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final env = await DriveSync.download(f.id);
      final plain = await DriveSync.decryptText(env, pass);
      if (plain == null) {
        if (mounted) _alert(AppScope.of(context).tr.t('dbk_wrong_password_or_damaged'));
        return;
      }
      final data = await Backup.parseFull(plain);
      if (data == null) {
        if (mounted) _alert(AppScope.of(context).tr.t('dbk_invalid_backup'));
        return;
      }
      if (!mounted) return;
      setState(() => _busy = false);
      await confirmAndRestore(context, ref, data,
          backupDate: DateTime.tryParse(f.modified));
    } catch (_) {
      if (mounted) _alert(AppScope.of(context).tr.t('dbk_download_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// مسح نسخة من درايف: لازم كلمة السر الحقيقية للنسخة دي الأول.
  /// بنحمّل الملف وبنحاول نفكّه؛ لو الكلمة غلط مفيش حذف خالص.
  /// ضغطة على صف نسخة بتفتح شيت بأكشنين واضحين: استرجاع أو حذف.
  /// مفيش إيماءات مخفية - السحب مش موجود وكل أكشن مكتوب باسمه.
  Future<void> _fileActions(DriveFile f) async {
    final a = AppScope.of(context);
    final title = d2a('${_day(f.modified)} • ${(f.size / 1024).ceil()} KB');
    final restoreL = AppScope.of(context).tr.t('dbk_restore_this_backup');
    final deleteL = AppScope.of(context).tr.t('dbk_delete_this_backup');
    final cancelL = a.tr.t('cancel');
    // (225) الزجاج شغال = شيت أكشنز زجاجي بنفس لوح القوايم. مقفول = شيت
    // النظام القديم بالحرف زي ما كان.
    // (233) شيت الأكشنز شيت، فبيتبع kGlassSheets (مقفول = CupertinoActionSheet).
    final String? act = kGlassSheets && glassUiOn(context)
        ? await showGlassActionSheet<String>(context,
            title: title,
            actions: [
              GlassSheetAction(restoreL, 'restore'),
              GlassSheetAction(deleteL, 'delete', red: true),
            ],
            cancelLabel: cancelL)
        : await showCupertinoModalPopup<String>(
            context: context,
            builder: (ctx) => CupertinoActionSheet(
              title: Text(title),
              actions: [
                CupertinoActionSheetAction(
                  onPressed: () => Navigator.pop(ctx, 'restore'),
                  child: Text(restoreL),
                ),
                CupertinoActionSheetAction(
                  isDestructiveAction: true,
                  onPressed: () => Navigator.pop(ctx, 'delete'),
                  child: Text(deleteL),
                ),
              ],
              cancelButton: CupertinoActionSheetAction(
                onPressed: () => Navigator.pop(ctx),
                child: Text(cancelL),
              ),
            ),
          );
    if (!mounted || act == null) return;
    if (act == 'restore') await _restore(f);
    if (act == 'delete') await _delete(f);
  }

  Future<void> _delete(DriveFile f) async {
    final pass = await _askPass(
      confirm: false,
      note: AppScope.of(context).tr.t('dbk_to_delete_this_backup'),
    );
    if (pass == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final env = await DriveSync.download(f.id);
      final plain = await DriveSync.decryptText(env, pass);
      if (plain == null) {
        if (mounted) {
          _alert(AppScope.of(context).tr.t('dbk_wrong_password_nothing_deleted'));
        }
        return;
      }
      await DriveSync.remove(f.id);
      await _reload();
      // (410) نجاح من غير رسالة.
    } catch (_) {
      if (mounted) _alert(AppScope.of(context).tr.t('dbk_delete_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// كارت تحذير البطارية: صف هادي بزرارين وإخفاء لآخر الجلسة.
  /// مبيوقفش أي حاجة وبيختفي تمامًا لما التطبيق يبقى مستثنى.
  Widget _batteryCard(AppScope a) {
    final p = a.pal;
    return Container(
      margin: const EdgeInsets.only(bottom: Sp.x10),
      padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x6, Sp.x12),
      decoration: BoxDecoration(
        color: a.pal.panel,
        borderRadius: BorderRadius.circular(Rd.l),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: Sp.x2),
            child: Icon(CupertinoIcons.battery_25, size: 20, color: Sem.exp),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppScope.of(context).tr.t('dbk_background_backups_may_be'),
                  style: TextStyle(fontSize: Fs.p12_5, height: 1.6, color: p.text),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        try {
                          await Permission.ignoreBatteryOptimizations.request();
                        } catch (_) {}
                        await _checkBattery();
                      },
                      child: Text(AppScope.of(context).tr.t('dbk_allow_background'),
                          style: TextStyle(
                              fontSize: Fs.sub, fontWeight: FontWeight.w700, color: a.acc[0])),
                    ),
                    const SizedBox(width: 18),
                    GestureDetector(
                      onTap: () async {
                        try {
                          await openAppSettings();
                        } catch (_) {}
                        await _checkBattery();
                      },
                      child: Text(AppScope.of(context).tr.t('dbk_app_settings'),
                          style: TextStyle(
                              fontSize: Fs.sub, fontWeight: FontWeight.w700, color: a.acc[0])),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _batDismissed = true;
              _notExempt = false;
            }),
            child: Padding(
              padding: const EdgeInsets.all(Sp.x6),
              child: Icon(CupertinoIcons.xmark, size: 16, color: p.mut),
            ),
          ),
        ],
      ),
    );
  }

  Widget _btn(AppScope a, String label, VoidCallback? f, {bool primary = false}) => Padding(
        padding: const EdgeInsets.only(bottom: Sp.x10),
        child: PressDim(
          onTap: _busy ? null : f,
          child: Opacity(
            opacity: _busy ? 0.5 : 1,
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
        ),
      );

  /// (498) التاريخ في الشاشة كلها بشكل واحد: «١٧ ديسمبر ٢٠٢٦، ٥:٠٦ م» —
  /// نفس أجزاء التطبيق (monthNames + d2a + clockLabel) من [backupFullWhen].
  /// قبل كده كان «2026-12-17 17:06» وده كان بيتقري مقلوب في RTL.
  String _day(String iso) =>
      backupFullWhen(iso, AppScope.of(context).tr.lang);

  /// (498) الحجم: «٤٩ ك.ب» — الرقم بالأرقام بتاعة التطبيق والوحدة عربية.
  String _kb(int bytes) =>
      '${d2a('${(bytes / 1024).ceil()}')} ${AppScope.of(context).tr.t('unit_kb')}';

  /// (498) يوم وشهر من غير وقت ولا سنة — لسطر «نسخة ١٧ ديسمبر» فوق الحجم.
  String _dayOnly(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso;
    final lang = AppScope.of(context).tr.lang;
    return d2a('${d.day} ${monthNames(lang)[d.month - 1]}');
  }

  /// (560) سبب فشل آخر محاولة، بلغة الواجهة.
  String _errWhy(String code) {
    final t = AppScope.of(context).tr.t;
    switch (code) {
      case 'pass':
        return t('dbk_err_pass');
      case 'auth':
        return t('dbk_err_auth');
      case 'offline':
        return t('dbk_err_offline');
      default:
        return t('dbk_err_fail');
    }
  }

  String _freqLabel(String f) {
    switch (f) {
      case 'daily':
        return AppScope.of(context).tr.t('dbk_daily');
      case 'weekly':
        return AppScope.of(context).tr.t('dbk_weekly');
      case 'monthly':
        return AppScope.of(context).tr.t('dbk_monthly');
      default:
        return AppScope.of(context).tr.t('dbk_off');
    }
  }

  /// قايمة التكرار زي واتساب: مقفول / كل يوم / كل أسبوع / كل شهر
  Future<void> _pickFreq() async {
    final cur = DriveAuto.freq(ref.read(appProvider));
    final opts = <String, String>{
      'off': _freqLabel('off'),
      'daily': _freqLabel('daily'),
      'weekly': _freqLabel('weekly'),
      'monthly': _freqLabel('monthly'),
    };
    String? picked;
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(AppScope.of(context).tr.t('dbk_automatic_backup'),
                style: TextStyle(
                    fontSize: Fs.title,
                    fontWeight: FontWeight.w800,
                    color: AppScope.of(context).pal.text)),
          ),
          const SizedBox(height: 12),
          for (final e in opts.entries)
            GestureDetector(
              onTap: () {
                picked = e.key;
                Navigator.pop(context);
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: Sp.x6),
                padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 13),
                decoration: BoxDecoration(
                  color: cur == e.key
                      ? AppScope.of(context).acc[0].withValues(alpha: .14)
                      : AppScope.of(context).pal.inp,
                  borderRadius: BorderRadius.circular(Rd.l),
                  border: Border.all(
                      color: cur == e.key
                          ? AppScope.of(context).acc[0]
                          : AppScope.of(context).pal.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(e.value,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppScope.of(context).pal.text)),
                    ),
                    if (cur == e.key)
                      Icon(CupertinoIcons.checkmark_alt,
                          size: 18, color: AppScope.of(context).acc[0]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    await _setFreq(picked!);
  }

  /// (560) كلمة سر النسخة: يا يولّدها التطبيق (الافتراضي، ضغطة واحدة)،
  /// يا يكتب واحدة. الاتنين بيتعرضوا مرة واحدة قبل الحفظ وخلاص.
  Future<String?> _ensurePass() async {
    final choice = await showBackupPassChoice(context);
    if (!mounted) return null;
    if (choice == null || choice.isEmpty) return null;
    String p;
    if (choice == 'gen') {
      p = genBackupPass();
    } else {
      final typed = await _askPass(
          confirm: true,
          note: AppScope.of(context).tr.t('dbk_this_password_is_stored'));
      if (typed == null || !mounted) return null;
      p = typed;
    }
    // بتتعرض مرة واحدة، ومعاها «انسخها» وتحذير إنها مش هتتعرض تاني.
    if (!await _confirmSavedOnce(p)) return null;
    if (!mounted) return null;
    final ok = await DriveAuto.savePass(p);
    if (!ok) {
      if (mounted) _alert(AppScope.of(context).tr.t('dbk_could_not_save_the'));
      return null;
    }
    await _refreshPassFlag();
    return p;
  }

  /// (560) «غيّر كلمة السر»: النسخ اللي اترفعت قبل كده بتفضل بكلمة السر القديمة.
  Future<void> _changePass() async {
    final typed = await _askPass(
        confirm: true,
        note: AppScope.of(context).tr.t('dbk_this_password_is_stored'));
    if (typed == null || !mounted) return;
    if (!await _confirmSavedOnce(typed)) return;
    if (!mounted) return;
    final ok = await DriveAuto.savePass(typed);
    if (!ok) {
      if (mounted) _alert(AppScope.of(context).tr.t('dbk_could_not_save_the'));
      return;
    }
    await _refreshPassFlag();
  }

  Future<void> _setFreq(String f) async {
    final n = ref.read(appProvider.notifier);
    if (f == 'off') {
      await DriveAuto.clearPass();
      n.setRest('driveAuto', 'off');
      await DriveAuto.syncSchedule(ref.read(appProvider));
      await _checkBattery();
      await _refreshPassFlag();
      return;
    }
    var pass = await DriveAuto.savedPass();
    if (pass == null || pass.length < _kBackupPassMin) {
      final p = await _ensurePass();
      if (p == null) {
        // (560) رجع من غير كلمة سر = مفيش نسخة. المفتاح بيفضل مقفول
        // وبنقول السبب في سطر واحد بدل ما يعدّي في صمت.
        if (mounted) {
          setState(() =>
              _why = AppScope.of(context).tr.t('dbk_auto_off_no_pass'));
        }
        await _refreshPassFlag();
        return;
      }
      pass = p;
    }
    if (mounted) setState(() => _why = null);
    n.setRest('driveAuto', f);
    await DriveAuto.syncSchedule(ref.read(appProvider));
    await _checkBattery();
    await _refreshPassFlag();
    setState(() => _busy = true);
    try {
      final err = await DriveAuto.run(ref.read(appProvider), n, force: true);
      await _reload();
      if (mounted && err == 'fail') {
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final d = ref.watch(appProvider);
    final freq = DriveAuto.freq(d);
    final newest = _files.isEmpty ? null : _files.first;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: AppScope.of(context).tr.t('dbk_backup_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            if (_email == null)
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppScope.of(context).tr.t('dbk_sign_in_with_google'),
                        style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
                    const SizedBox(height: 14),
                    _btn(a, AppScope.of(context).tr.t('dbk_sign_in_with_google_2'), _signIn,
                        primary: true),
                  ],
                ),
              )
            else ...[
              // (498) بلوك الحالة أول حاجة، زي iCloud Backup: أيقونة سحابة
              // رمادية في النص، «آخر نسخة»، تحتها اليوم والوقت والحجم، فاصل،
              // وبعده «اعمل نسخة دلوقتي» نص أزرق في نص البلوك.
              ValueListenableBuilder<int>(
                valueListenable: driveUploads,
                builder: (context, up, _) => _StatusBlock(
                  label: newest == null
                      ? AppScope.of(context).tr.t('dbk_no_backup_saved_yet')
                      : AppScope.of(context).tr.t('dbk_last_backup'),
                  sub: newest == null
                      ? AppScope.of(context).tr.t('dbk_make_a_backup_so')
                      : '${backupWhenLabel(newest.modified, AppScope.of(context).tr.t, a.tr.lang)}'
                          ' · ${_kb(newest.size)}',
                  uploading: up > 0,
                  uploadingText:
                      AppScope.of(context).tr.t('dbk_uploading_backup_to_drive'),
                  action: AppScope.of(context).tr.t('dbk_back_up_now'),
                  busy: _busy,
                  onAction: _busy ? null : _backup,
                ),
              ),
              // (560) فشل آخر محاولة بيتقال في سطر هادي بدل ما اليوم يعدّي
              // في صمت. «لسه مفيش نسخة» جاي من بلوك الحالة فوق.
              if ('${d.rest['lastBkErr'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x8, 0, Sp.x8, Sp.x10),
                  child: Text(
                      fill(AppScope.of(context).tr.t('dbk_last_try_failed'), {
                        'why': _errWhy('${d.rest['lastBkErr']}'),
                      }),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ),
              IosGroup(
                marginBottom: 0,
                dividerIndent: 16,
                rows: [
                  _InfoRow(
                      label: AppScope.of(context).tr.t('dbk_backup_location'),
                      value: AppScope.of(context).tr.t('dbk_google_drive_short')),
                  _InfoRow(
                      label: AppScope.of(context).tr.t('dbk_account'), value: _email ?? ''),
                ],
              ),
              IosGroupHeader(title: AppScope.of(context).tr.t('dbk_automatic_backup_2')),
              IosGroup(
                marginBottom: 0,
                dividerIndent: 16,
                rows: [
                  // (498) المفتاح ده هو نفسه اللي المحرّك بيقراه: freq != 'off'
                  // من DriveAuto.freq، والكتابة بتمر على _setFreq اللي بيحفظ
                  // الباسورد ويسجّل المهمة. الشاشة والمحرّك على مفتاح واحد.
                  _SwitchRow(
                      label: AppScope.of(context).tr.t('dbk_cloud_backup'),
                      // (560) المفتاح ما يبانش شغّال غير لما النسخة تقدر
                      // تشتغل فعلًا: مفيش كلمة سر = مقفول.
                      value: freq != 'off' && _hasPass,
                      onChanged: _busy
                          ? null
                          : (v) => _setFreq(v ? (freq == 'off' ? 'daily' : freq) : 'off')),
                  _NavRow(
                      label: freq == 'off'
                          ? AppScope.of(context).tr.t('dbk_off')
                          : _freqLabel(freq),
                      enabled: freq != 'off',
                      onTap: _busy || freq == 'off' ? null : _pickFreq),
                  if (_hasPass)
                    _NavRow(
                        label: AppScope.of(context).tr.t('dbk_change_pass'),
                        enabled: true,
                        onTap: _busy ? null : _changePass),
                  // (498) مفتاح «بيانات الموبايل» بقى بيقرا ويكتب من نفس
                  // الوصول اللي المحرّك بيستخدمه (DriveAuto.cellOk /
                  // setCellAllowed) بدل ما الشاشة تقرا الخزنة لوحدها.
                  _SwitchRow(
                      label: AppScope.of(context).tr.t('dbk_back_up_over_mobile'),
                      value: DriveAuto.cellOk(d),
                      onChanged: _busy
                          ? null
                          : (v) => DriveAuto.setCellAllowed(
                              ref.read(appProvider.notifier), d, v)),
                ],
              ),
              // (560) مفتاح شغّال من غير كلمة سر = نسخة ما بتشتغلش. بنقولها.
              if (freq != 'off' && !_hasPass)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x8, 0, Sp.x8, Sp.x8),
                  child: Text(AppScope.of(context).tr.t('dbk_no_pass_stored'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ),
              if (_why != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x8, 0, Sp.x8, Sp.x8),
                  child: Text(_why!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ),
              _GroupFooter(AppScope.of(context).tr.t('dbk_when_backups_run')),
              if (_notExempt && !_batDismissed && freq != 'off') _batteryCard(a),
              IosGroupHeader(title: AppScope.of(context).tr.t('dbk_copies_on_drive')),
              if (_files.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Sp.x8),
                  child: Text(AppScope.of(context).tr.t('dbk_no_backups_on_drive'),
                      textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
                )
              else
                IosGroup(
                  rows: [
                    for (final f in _files)
                      _SubRow(
                        title: AppScope.of(context)
                            .tr
                            .t('dbk_copy_named')
                            .replaceFirst('{d}', _dayOnly(f.modified)),
                        sub: '${_kb(f.size)} · '
                            '${AppScope.of(context).tr.t('dbk_google_drive_short')}',
                        onTap: _busy ? null : () => _fileActions(f),
                      ),
                  ],
                ),
              _GroupFooter([
                AppScope.of(context).tr.t('dbk_the_backup_is_encrypted_2'),
                AppScope.of(context).tr.t('dbk_the_backup_lives_in_2'),
                if (_hasPass) AppScope.of(context).tr.t('dbk_the_new_backup_will'),
                if (_hasPass)
                  AppScope.of(context).tr.t('dbk_old_backups_old_pass'),
                AppScope.of(context).tr.t('dbk_forgot_it_the_forgot'),
              ].join('\n\n')),
              const SizedBox(height: 10),
              // (498) نفس نمط نص الشاشة: PressHighlight بدل CupertinoButton،
              // عشان الخط ييجي من ستايل التطبيق مش من CupertinoTheme.
              if (freq != 'off')
                Center(
                  child: PressHighlight(
                    onTap: _busy ? null : () => _setFreq('off'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Sp.x12, horizontal: Sp.x8),
                      child: Text(
                          AppScope.of(context).tr.t('dbk_turn_automatic_backups_off'),
                          style: TextStyle(color: Sem.exp, fontSize: Fs.body)),
                    ),
                  ),
                ),
              Center(
                child: PressHighlight(
                  onTap: _busy ? null : _signOut,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Sp.x12, horizontal: Sp.x8),
                    child: Text(AppScope.of(context).tr.t('dbk_sign_out'),
                        style: TextStyle(color: Sem.exp, fontSize: Fs.body)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


/// بلوك الحالة (498) — قلب شاشة iCloud Backup: سحابة رمادية، «آخر نسخة»،
/// تحتها اليوم والوقت والحجم، فاصل، وبعده الفعل كنص أزرق في نص البلوك.
class _StatusBlock extends StatelessWidget {
  final String label;
  final String sub;
  final bool uploading;
  final String uploadingText;
  final String action;
  final bool busy;
  final VoidCallback? onAction;
  const _StatusBlock({
    required this.label,
    required this.sub,
    required this.uploading,
    required this.uploadingText,
    required this.action,
    required this.busy,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final on = onAction != null && !busy && !uploading;
    return IosGroup(
      rows: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: Sp.x20, bottom: 4),
          child: Column(
            children: [
              Icon(uploading ? CupertinoIcons.cloud_upload : CupertinoIcons.cloud,
                  size: 44, color: p.mut),
              const SizedBox(height: 10),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: Fs.body, color: p.text)),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x20),
                child: Text(
                    uploading ? uploadingText : sub,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.sub, color: p.mut)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        Container(height: .5, color: p.line),
        PressHighlight(
          onTap: on ? onAction : null,
          child: SizedBox(
            height: 46,
            child: Center(
              child: busy
                  ? const CupertinoActivityIndicator(radius: 8)
                  : Text(action,
                      style: TextStyle(
                          fontSize: Fs.title,
                          fontWeight: FontWeight.w600,
                          color: on ? a.acc[0] : p.mut)),
            ),
          ),
        ),
      ],
    );
  }
}

/// صفوف شكل iCloud Backup (498): مفيش أيقونات مربعة، الصف 44، والقيمة على
/// الشمال (آخر الصف في RTL) رمادية.
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsetsDirectional.only(start: 16, end: 16, top: 6, bottom: 6),
      child: Row(children: [
        Text(label, style: TextStyle(fontSize: Fs.body, color: p.text)),
        const SizedBox(width: 12),
        if (value.isNotEmpty)
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: Fs.sub, color: p.mut)),
            ),
          )
        else
          const Spacer(),
      ]),
    );
  }
}

/// صف بيفتح حاجة: سهم في آخر الصف (شمال في RTL) — زي iCloud Backup.
class _NavRow extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  const _NavRow({required this.label, this.onTap, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return PressHighlight(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsetsDirectional.only(start: 16, end: 12, top: 6, bottom: 6),
        child: Row(children: [
          Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: Fs.body,
                    color: enabled ? p.text : p.mut)),
          ),
          if (onTap != null) ...[const SizedBox(width: 6), chev(context, size: 13)],
        ]),
      ),
    );
  }
}

/// صف بسطرين — «نسخة ١٧ ديسمبر ٢٠٢٦» فوق و«٤٩ ك.ب» تحته رمادي أصغر،
/// والسهم على الطرف. ده شكل صف النسخة في iCloud Backup.
class _SubRow extends StatelessWidget {
  final String title;
  final String sub;
  final VoidCallback? onTap;
  const _SubRow({required this.title, required this.sub, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return PressHighlight(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsetsDirectional.only(start: 16, end: 12, top: 8, bottom: 8),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.body, color: p.text)),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.sub, color: p.mut)),
              ],
            ),
          ),
          if (onTap != null) ...[const SizedBox(width: 6), chev(context, size: 13)],
        ]),
      ),
    );
  }
}

/// صف بمفتاح: النص يمين والمفتاح شمال، والصف كله بيرد على الضغط.
class _SwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const _SwitchRow({required this.label, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsetsDirectional.only(start: 16, end: 16, top: 6, bottom: 6),
          child: Row(children: [
            Expanded(
              child: Text(label, style: TextStyle(fontSize: Fs.body, color: p.text)),
            ),
            const SizedBox(width: 10),
            IosSwitch(value: value, onChanged: onChanged, label: label),
          ]),
        ),
      ),
    );
  }
}

/// فوتر مجموعة: 13 رمادي، نفس مسافة iOS (16 من الحرف).
class _GroupFooter extends StatelessWidget {
  final String text;
  const _GroupFooter(this.text);

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 17, end: 17, top: 7, bottom: 18),
      child: Text(text,
          style: TextStyle(fontSize: Fs.sub, color: p.mut, height: 1.45)),
    );
  }
}

/// أقل طول مسموح لكلمة سر النسخة. القاعدة دي هي الوحيدة المفعّلة حاليًا.
const int _kBackupPassMin = 6;

/// شروط كلمة سر النسخة في مكان واحد بس.
/// بيرجع اسم المشكلة ('short' / 'mismatch') أو null لو كل حاجة تمام.
/// لو المستخدم وافق على شرط "حروف وأرقام" لاحقًا، هيتحط هنا كشرط واحد:
///   if (!RegExp(r'^(?=.*?[A-Za-z\u0600-\u06FF])(?=.*?\d)').hasMatch(p)) return 'mix';
/// (النطاق \u0600-\u06FF عشان يقبل الحروف العربية كمان).
String? _backupPassIssue(String p, {bool confirm = false, String again = ''}) {
  if (p.length < _kBackupPassMin) return 'short';
  if (confirm && p != again) return 'mismatch';
  return null;
}

/// مقياس قوة كلمة السر: 0 فاضي (مفيش شريط)، 1 ضعيف، 2 متوسط، 3 قوي.
/// طول + تنوّع الأحرف بس - مفيش قاموس ولا مكتبة، ومبيمنعش أي كلمة.
int _passStrength(String p) {
  if (p.isEmpty) return 0;
  var kinds = 0;
  if (p.contains(RegExp(r'[a-z]'))) kinds++;
  if (p.contains(RegExp(r'[A-Z]'))) kinds++;
  if (p.contains(RegExp('[0-9\u0660-\u0669]'))) kinds++;
  if (p.contains(RegExp('[\u0621-\u064A]'))) kinds++;
  if (p.contains(RegExp('[^\\sa-zA-Z0-9\u0660-\u0669\u0621-\u064A]'))) kinds++;
  var score = 0;
  if (p.length >= _kBackupPassMin) score++;
  if (p.length >= 10) score++;
  if (kinds >= 2) score++;
  if (kinds >= 3) score++;
  if (score <= 1) return 1;
  if (score <= 3) return 2;
  return 3;
}

/// حقل كلمة سر بشكل iOS: زرار عين على الشمال يبيّن/يخفي اللي بتكتبه.
/// شغّال بنفس الشكل على أندرويد وعلى iOS.
class _PassField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final Color textColor;
  final Color iconColor;
  final bool autofocus;
  final FocusNode? focusNode;
  const _PassField({
    required this.controller,
    required this.hint,
    required this.textColor,
    required this.iconColor,
    this.autofocus = false,
    this.focusNode,
  });

  @override
  State<_PassField> createState() => _PassFieldState();
}

class _PassFieldState extends State<_PassField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: !_show,
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      autocorrect: false,
      enableSuggestions: false,
      style: TextStyle(color: widget.textColor),
      decoration: InputDecoration(
        hintText: widget.hint,
        // (322) CupertinoButton بدل IconButton
        suffixIcon: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => setState(() => _show = !_show),
          child: Icon(
            _show ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
            size: 20,
            color: widget.iconColor,
          ),
        ),
      ),
    );
  }
}
