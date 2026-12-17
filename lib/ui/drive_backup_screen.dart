import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/models/models.dart';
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
import 'backup_screen.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'kit.dart';
import 'widgets.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';

Future<void> openDriveBackup(BuildContext c, {bool autoBackup = false, DriveFile? restore}) =>
    Navigator.of(c, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => DriveBackupScreen(autoBackup: autoBackup, autoRestore: restore)));

class DriveBackupScreen extends ConsumerStatefulWidget {
  final bool autoBackup;
  final DriveFile? autoRestore;
  const DriveBackupScreen({super.key, this.autoBackup = false, this.autoRestore});

  @override
  ConsumerState<DriveBackupScreen> createState() => _DriveBackupScreenState();
}

class _DriveBackupScreenState extends ConsumerState<DriveBackupScreen> {
  String? _email;
  List<DriveFile> _files = [];
  bool _hasPass = false;
  bool _busy = false;
  bool _notExempt = false;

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
    final e = await DriveSync.silent();
    if (!mounted) return;
    setState(() => _email = e);
    if (e != null) await _reload();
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
        _toast(
            AppScope.of(context).tr.t('dbk_that_backup_is_not'));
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

  void _toast(String m) =>
      toast(context, m);

  Future<void> _reload() async {
    try {
      final l = await DriveSync.list();
      if (mounted) setState(() => _files = l);
    } catch (_) {
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_could_not_read_backups'));
    }
  }

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final e = await DriveSync.signInWithRetry();
      if (!mounted) return;
      setState(() => _email = e);
      if (e != null) await _reload();
      if (e != null && DriveSync.lastSignInRetried && mounted) {
        _toast(AppScope.of(context).tr.t('dbk_succeeded_on_the_second'));
      }
    } on DriveAuthError catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      await _showAuthError(err);
    } catch (err) {
      if (mounted) {
        _toast(AppScope.of(context).tr.t('dbk_sign_in_failed_check') +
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
              if (mounted) _toast(AppScope.of(context).tr.t('dbk_details_copied'));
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
                _s('$_kBackupPassMin حروف على الأقل — ويُفضّل خلط حروف وأرقام',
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
                    'كلمة السر قصيرة — لازم $_kBackupPassMin حروف على الأقل',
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
                      if (mounted) _toast(AppScope.of(context).tr.t('dbk_copied'));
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
                        color: v ? const Color(0xFF34C759) : a.pal.mut),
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
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_backup_saved_to_drive'));
    } catch (_) {
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_backup_upload_failed'));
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
        if (mounted) _toast(AppScope.of(context).tr.t('dbk_wrong_password_or_damaged'));
        return;
      }
      final data = await Backup.parseFull(plain);
      if (data == null) {
        if (mounted) _toast(AppScope.of(context).tr.t('dbk_invalid_backup'));
        return;
      }
      if (!mounted) return;
      setState(() => _busy = false);
      await confirmAndRestore(context, ref, data,
          backupDate: DateTime.tryParse(f.modified));
    } catch (_) {
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_download_failed'));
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
          _toast(AppScope.of(context).tr.t('dbk_wrong_password_nothing_deleted'));
        }
        return;
      }
      await DriveSync.remove(f.id);
      await _reload();
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_backup_deleted_from_drive'));
    } catch (_) {
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_delete_failed'));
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
        child: GestureDetector(
          onTap: _busy ? null : f,
          child: Opacity(
            opacity: _busy ? 0.5 : 1,
            child: Container(
              height: 52,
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

  String _day(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? iso : '${isoDay(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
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

  Widget _settingRow(AppScope a, String label, String value, VoidCallback? onTap) {
    final p = a.pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x14),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: Fs.p15_5, fontWeight: FontWeight.w600, color: p.text)),
            ),
            Text(value, style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              Icon(chevIconOf(context, start: false), size: 15, color: p.mut),
            ],
          ],
        ),
      ),
    );
  }

  /// سطر توضيحي هادي تحت صف في كارت الإعدادات.
  Widget _underRow(AppScope a, String text) {
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x10),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child:
            Text(text, style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.5)),
      ),
    );
  }

  /// صف مفتاح "النسخ على بيانات الموبايل" - نفس ستايل صفوف الكارت.
  Widget _cellRow(AppScope a, AppData d) {
    final p = a.pal;
    final on = d.rest['driveCell'] == '1';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x8),
      child: Row(
        children: [
          Expanded(
            child: Text(AppScope.of(context).tr.t('dbk_back_up_over_mobile'),
                style: TextStyle(
                    fontSize: Fs.p15_5, fontWeight: FontWeight.w600, color: p.text)),
          ),
          // (221) نفس مفتاح التطبيق: بيتحول زجاج مع «الزجاج السائل».
          IosSwitch(
            value: on,
            onChanged: _busy ? null : (v) => _setCell(v),
          ),
        ],
      ),
    );
  }

  /// تقليب المفتاح: خزّن الاختيار وأعد تسجيل مهمة الخلفية بالقيد الجديد.
  Future<void> _setCell(bool v) async {
    await DriveAuto.setCellAllowed(
        ref.read(appProvider.notifier), ref.read(appProvider), v);
    if (mounted) {
      _toast(v
          ? AppScope.of(context).tr.t('dbk_automatic_backups_will_use')
          : AppScope.of(context).tr.t('dbk_automatic_backups_will_use_2'));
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

  Future<void> _setFreq(String f) async {
    final n = ref.read(appProvider.notifier);
    if (f == 'off') {
      await DriveAuto.clearPass();
      n.setRest('driveAuto', 'off');
      await DriveAuto.syncSchedule(ref.read(appProvider));
      await _checkBattery();
      await _refreshPassFlag();
      if (mounted) _toast(AppScope.of(context).tr.t('dbk_automatic_backup_is_off'));
      return;
    }
    var pass = await DriveAuto.savedPass();
    if (pass == null || pass.length < _kBackupPassMin) {
      final p = await _askPass(
        confirm: true,
        note: AppScope.of(context).tr.t('dbk_this_password_is_stored'),
      );
      if (p == null || !mounted) return;
      // (370) نفس البوابة قبل ما تتحفظ وتشتغل لوحدها.
      if (!await _confirmSavedOnce(p)) return;
      if (!mounted) return;
      final ok = await DriveAuto.savePass(p);
      if (!ok) {
        if (mounted) {
          _toast(AppScope.of(context).tr.t('dbk_could_not_save_the'));
        }
        return;
      }
      pass = p;
    }
    n.setRest('driveAuto', f);
    await DriveAuto.syncSchedule(ref.read(appProvider));
    await _checkBattery();
    await _refreshPassFlag();
    if (mounted) _toast(AppScope.of(context).tr.t('dbk_automatic_backup_is_on'));
    setState(() => _busy = true);
    try {
      final err = await DriveAuto.run(ref.read(appProvider), n, force: true);
      await _reload();
      if (mounted && err == 'fail') {
        _toast(AppScope.of(context).tr.t('dbk_the_first_automatic_backup'));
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
    final lastAuto = DateTime.tryParse('${d.rest['lastAutoBk'] ?? ''}')?.toLocal();
    final newest = _files.isEmpty ? null : _files.first;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: AppScope.of(context).tr.t('dbk_google_drive_backup'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            ValueListenableBuilder<int>(
              valueListenable: driveUploads,
              builder: (context, n, _) => _CloudBadge(
                uploading: n > 0,
                uploadingText:
                    AppScope.of(context).tr.t('dbk_uploading_backup_to_drive'),
              ),
            ),
            if (_email != null) ...[
              const SizedBox(height: 4),
              Center(
                child: Text(
                    newest == null
                        ? AppScope.of(context).tr.t('dbk_no_backup_saved_yet')
                        : AppScope.of(context).tr.t('dbk_your_backup_is_saved'),
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(
                    newest == null
                        ? AppScope.of(context).tr.t('dbk_make_a_backup_so')
                        : '${AppScope.of(context).tr.t('dbk_last_backup')}: ${d2a(_day(newest.modified))} · ${d2a('${(newest.size / 1024).ceil()} KB')}',
                    style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
              ),
              const SizedBox(height: 6),
            ],
            if (_email == null)
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                        AppScope.of(context).tr.t('dbk_sign_in_with_google'),
                        style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
                    const SizedBox(height: 14),
                    _btn(a, AppScope.of(context).tr.t('dbk_sign_in_with_google_2'), _signIn,
                        primary: true),
                  ],
                ),
              )
            else ...[
              IosCard(
                child: Column(
                  children: [
                    _settingRow(a, AppScope.of(context).tr.t('dbk_cloud_backup'),
                        AppScope.of(context).tr.t('dbk_on_google'), null),
                    _underRow(a, AppScope.of(context).tr.t('dbk_a_copy_of_your')),
                    Divider(height: 1, color: p.line),
                    _settingRow(a, AppScope.of(context).tr.t('dbk_account'), _email ?? '', null),
                    Divider(height: 1, color: p.line),
                    _settingRow(a, AppScope.of(context).tr.t('dbk_automatic_backup_2'),
                        _freqLabel(freq), _pickFreq),
                    _underRow(a, AppScope.of(context).tr.t('dbk_takes_a_backup_on')),
                    Divider(height: 1, color: p.line),
                    _cellRow(a, d),
                    _underRow(a, AppScope.of(context).tr.t('dbk_off_means_automatic_backups')),
                  ],
                ),
              ),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(AppScope.of(context).tr.t('dbk_encryption'),
                              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                        ),
                        Text(AppScope.of(context).tr.t('dbk_with_a_password_you'),
                            style: TextStyle(
                                fontWeight: FontWeight.w700, color: p.text)),
                      ],
                    ),
                    if (lastAuto != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(AppScope.of(context).tr.t('dbk_last_automatic'),
                                style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                          ),
                          Text(_day(lastAuto.toIso8601String()),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: p.text)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                        AppScope.of(context).tr.t('dbk_the_backup_is_encrypted_2'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                    const SizedBox(height: 6),
                    Text(
                        AppScope.of(context).tr.t('dbk_the_backup_lives_in_2'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                    if (_hasPass) ...[
                      const SizedBox(height: 6),
                      Text(
                          AppScope.of(context).tr.t('dbk_the_new_backup_will'),
                          style: TextStyle(
                              fontSize: Fs.small, color: p.mut, height: 1.6)),
                    ],
                    const SizedBox(height: 6),
                    Text(
                        AppScope.of(context).tr.t('dbk_forgot_it_the_forgot'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                    const SizedBox(height: 12),
                    _btn(a, AppScope.of(context).tr.t('dbk_back_up_now'), _backup, primary: true),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(bottom: Sp.x10),
                        child: Center(child: CupertinoActivityIndicator()),
                      ),
                  ],
                ),
              ),
              if (_notExempt &&
                  !_batDismissed &&
                  DriveAuto.freq(d) != 'off')
                _batteryCard(a),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x4, Sp.x4, Sp.x8),
                child: Text(AppScope.of(context).tr.t('dbk_copies_on_drive'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              ),
              if (_files.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Sp.x8),
                  child: Text(AppScope.of(context).tr.t('dbk_no_backups_on_drive'),
                      textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
                ),
              if (_files.isNotEmpty)
                IosGroup(
                  rows: [
                    for (final f in _files)
                      IosRow(
                        icon: CupertinoIcons.cloud_fill,
                        color: a.acc[0],
                        label: _day(f.modified),
                        value: d2a('${(f.size / 1024).ceil()} KB'),
                        onTap: _busy ? null : () => _fileActions(f),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              if (freq != 'off')
                Center(
                  child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
                    onPressed: _busy ? null : () => _setFreq('off'),
                    child: Text(
                        AppScope.of(context).tr.t('dbk_turn_automatic_backups_off'),
                        style: TextStyle(color: Sem.exp, fontSize: Fs.body)),
                  ),
                ),
              Center(
                child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
                  onPressed: _busy ? null : _signOut,
                  child: Text(AppScope.of(context).tr.t('dbk_sign_out'),
                      style: TextStyle(color: Sem.exp, fontSize: Fs.body)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


/// أيقونة السحابة اللي فوق في شاشة درايف (شكل iCloud).
/// وقت السكون ثابتة تماماً وهادیة، وأول ما يبدأ رفع فعلي (يدوي أو تلقائي) بيظهر
/// قوس رفيع بيلف حواليها والهالة بتقوى شويّة بهدوء. مفيش تنطيط ومفيش حاجة
/// Material: كلها رسم على canvas + أيقونات Cupertino، فبتشتغل بنفس الشكل على iOS.
class _CloudBadge extends StatefulWidget {
  final bool uploading;
  final String uploadingText;
  const _CloudBadge({required this.uploading, required this.uploadingText});

  @override
  State<_CloudBadge> createState() => _CloudBadgeState();
}

class _CloudBadgeState extends State<_CloudBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (widget.uploading) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant _CloudBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.uploading && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.uploading && _c.isAnimating) {
      _c.stop();
      _c.value = 0; // يرجع لوضعه الهادي على طول
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final c0 = a.acc[0];
    final c1 = a.acc[1];
    final up = widget.uploading;
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x12),
      child: Column(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                // نبضة خفيفة جداً في الهالة وقت الرفع بس.
                final pulse = up ? 0.5 + 0.5 * (1 - (2 * t - 1).abs()) : 0.0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            c0.withValues(alpha: up ? 0.10 + 0.08 * pulse : 0.10),
                            c1.withValues(alpha: up ? 0.06 + 0.06 * pulse : 0.06),
                          ],
                        ),
                        border: Border.all(
                          color: c0.withValues(alpha: up ? 0.14 + 0.12 * pulse : 0.14),
                        ),
                      ),
                    ),
                    if (up)
                      Positioned.fill(
                        child: CustomPaint(painter: _CloudArcPainter(t, c0, c1)),
                      ),
                    Icon(
                      up ? CupertinoIcons.cloud_upload_fill : CupertinoIcons.cloud_fill,
                      size: 44,
                      color: c0,
                    ),
                  ],
                );
              },
            ),
          ),
          if (up) ...[
            const SizedBox(height: 6),
            Text(widget.uploadingText,
                style: TextStyle(
                    fontSize: Fs.p12_5, fontWeight: FontWeight.w600, color: p.mut)),
          ],
        ],
      ),
    );
  }
}

/// القوس الرفيع اللي بيلف حوالين السحابة وقت الرفع.
class _CloudArcPainter extends CustomPainter {
  final double t;
  final Color a, b;
  _CloudArcPainter(this.t, this.a, this.b);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.shortestSide / 2 - 1,
    );
    // حلقة ثابتة خفيفة تحت القوس
    canvas.drawArc(
      r,
      0,
      6.283185307,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = a.withValues(alpha: 0.10),
    );
    // القوس المتحرك
    canvas.drawArc(
      r,
      -1.570796327 + t * 6.283185307,
      1.65,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [a.withValues(alpha: 0.0), a, b],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(covariant _CloudArcPainter old) =>
      old.t != t || old.a != a || old.b != b;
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
  if (p.contains(RegExp(r'[0-9٠-٩]'))) kinds++;
  if (p.contains(RegExp(r'[ء-ي]'))) kinds++;
  if (p.contains(RegExp(r'[^\sa-zA-Z0-9٠-٩ء-ي]'))) kinds++;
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
