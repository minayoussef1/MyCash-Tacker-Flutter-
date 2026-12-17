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
            _s('النسخة دي مش موجودة على درايف دلوقتي', 'That backup is not on Drive right now'));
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
      if (mounted) _toast(_s('تعذّر قراءة النسخ من درايف', 'Could not read backups from Drive'));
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
        _toast(_s('نجح بعد محاولة تانية (كان خطأ 8 مؤقت)',
            'Succeeded on the second attempt (transient 8)'));
      }
    } on DriveAuthError catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      await _showAuthError(err);
    } catch (err) {
      if (mounted) {
        _toast(_s('فشل تسجيل الدخول. تأكد من إعداد OAuth والـ SHA-1', 'Sign-in failed. Check OAuth client and SHA-1') +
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
        return _s(
            'خطأ داخلي مؤقت من خدمات جوجل. جرّب "حاول تاني"، ولو فضل شيل صلاحية التطبيق من حساب جوجل (myaccount.google.com/permissions) وجرّب تاني',
            'Temporary internal error from Google Play services. Tap Try again; if it persists, remove the app from your Google account permissions and retry');
      case 10:
        return _s('إعداد الـ OAuth مش مطابق للتطبيق: نوع الـ client، اسم الحزمة، أو بصمة SHA-1',
            'OAuth client mismatch: client type, package name, or SHA-1');
      case 12500:
        return _s('جوجل رفضت الطلب. راجع إعداد الـ OAuth',
            'Google rejected the request. Check the OAuth setup');
      case 12501:
        return _s('تسجيل الدخول اتلغى', 'Sign-in was cancelled');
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
        title: Text(_s('فشل تسجيل الدخول', 'Sign-in failed'),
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
              if (mounted) _toast(_s('التفاصيل اتنسخت', 'Details copied'));
            },
            child: Text(_s('نسخ', 'Copy')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_s('حاول تاني', 'Try again')),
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
        title: Text(_s('كلمة سر النسخة', 'Backup password'),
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
                    _s('لو نسيتها مفيش طريقة ترجع بيها النسخة',
                        'If you forget it, the backup cannot be recovered'),
                    style: TextStyle(color: a.pal.mut, fontSize: Fs.p12_5)),
              ),
            _PassField(
              controller: c1,
              hint: _s('كلمة السر', 'Password'),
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
                      child: Text('${_s('تلميحك', 'Your hint')}: $hint',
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
                                    ? _s('ضعيف', 'Weak')
                                    : v == 2
                                        ? _s('متوسط', 'Medium')
                                        : _s('قوي', 'Strong'),
                                style: TextStyle(fontSize: Fs.small, color: a.pal.mut)),
                          ],
                        ),
                      ),
              ),
            if (confirm) ...[
              const SizedBox(height: 8),
              _PassField(
                controller: c2,
                hint: _s('أعد كتابتها', 'Repeat it'),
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
                  hintText: _s('تلميح اختياري — بيتحفظ على جهازك بس',
                      'Optional hint - stored on this device only'),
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
                child: Text(_s('نسيت الباسورد؟', 'Forgot password?'),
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
                err.value = _s(
                    'الكلمتين مش متطابقين — صحّح خانة التأكيد',
                    'The two passwords do not match - fix the repeat field');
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
        title: Text(_s('كلمة السر دي هتظهر مرة واحدة', 'This password is shown once'),
            style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Text(
                _s('النسخة بتتحفظ على جوجل درايف وبتفضل موجودة لو الموبايل ضاع أو اتغيّر. كلمة السر هي الحاجة الوحيدة اللي مابتفضلش: لو ضاعت، مفيش حد يقدر يفتح النسخة — لا إحنا ولا جوجل',
                    'The backup lives in Google Drive and survives a lost or replaced phone. The password is the one thing that does not: if it is lost, nobody can open the backup - not us, not Google'),
                style: TextStyle(color: a.pal.mut, fontSize: Fs.sub, height: 1.6)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x8),
              decoration: BoxDecoration(
                color: a.pal.inp,
                borderRadius: BorderRadius.circular(Rd.s),
                border: Border.all(color: a.pal.line),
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
                      if (mounted) _toast(_s('اتنسخت', 'Copied'));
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
                        _s('حفظتها برّه الموبايل (ورقة أو مدير كلمات سر)',
                            'I saved it outside the phone (paper or a password manager)'),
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
              child: Text(_s('تمام، اعمل النسخة', 'Done, make the backup')),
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
        title: Text(_s('نسيت الباسورد؟', 'Forgot the password?'),
            style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Text(
          _s('النسخة متشفّرة بكلمة السر دي، وكلمة السر بتعيش على جهازك بس. لو ضاعت مفيش أي طريقة تفتح بيها النسخ القديمة تاني — لاحنا ولا أي حد.\n\nاللي تقدر تعمله: اعمل نسخة جديدة بكلمة سر جديدة. النسخ القديمة هتفضل في القايمة، بس مش هتتفتح',
              'The backup is encrypted with that password, and the password lives only on this device. If it is lost, there is no way to open the old backups again - not by us, not by anyone.\n\nWhat you can do: make a new backup with a new password. The old files will stay in the list, but they will not open'),
          style: TextStyle(color: a.pal.mut, fontSize: Fs.p13_5, height: 1.6),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_s('رجوع', 'Back')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_s('نسخة جديدة بكلمة جديدة', 'New backup, new password')),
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
      if (mounted) _toast(_s('اتحفظت النسخة على درايف', 'Backup saved to Drive'));
    } catch (_) {
      if (mounted) _toast(_s('فشل رفع النسخة', 'Backup upload failed'));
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
        if (mounted) _toast(_s('كلمة السر غلط أو الملف تالف', 'Wrong password or damaged file'));
        return;
      }
      final data = await Backup.parseFull(plain);
      if (data == null) {
        if (mounted) _toast(_s('النسخة مش صالحة', 'Invalid backup'));
        return;
      }
      if (!mounted) return;
      setState(() => _busy = false);
      await confirmAndRestore(context, ref, data,
          backupDate: DateTime.tryParse(f.modified));
    } catch (_) {
      if (mounted) _toast(_s('فشل تحميل النسخة', 'Download failed'));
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
    final restoreL = _s('استرجاع النسخة دي', 'Restore this backup');
    final deleteL = _s('حذف النسخة دي', 'Delete this backup');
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
      note: _s(
          'عشان نمسح النسخة دي، اكتب كلمة السر بتاعتها. لو الكلمة غلط مش هيتحذف أي حاجة',
          'To delete this backup, enter its password. A wrong password deletes nothing'),
    );
    if (pass == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final env = await DriveSync.download(f.id);
      final plain = await DriveSync.decryptText(env, pass);
      if (plain == null) {
        if (mounted) {
          _toast(_s('كلمة السر غلط — مفيش حذف', 'Wrong password - nothing deleted'));
        }
        return;
      }
      await DriveSync.remove(f.id);
      await _reload();
      if (mounted) _toast(_s('النسخة اتمسحت من درايف', 'Backup deleted from Drive'));
    } catch (_) {
      if (mounted) _toast(_s('فشل الحذف', 'Delete failed'));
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
        border: Border.all(color: p.line),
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
                  _s(
                      'النسخ في الخلفية ممكن يتأخر بسبب توفير البطارية. اسمح للتطبيق يشتغل في الخلفية عشان النسخة تيجي في معادها. في بعض الأجهزة (شاومي/هواوي/أوبو) محتاج كمان تفعّل «التشغيل التلقائي» من إعدادات التطبيق',
                      'Background backups may be delayed by battery saving. Allow the app to run in the background so backups arrive on time. On some phones (Xiaomi/Huawei/OPPO) you also need to enable "Auto-launch" in the app settings'),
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
                      child: Text(_s('اسمح بالخلفية', 'Allow background'),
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
                      child: Text(_s('إعدادات التطبيق', 'App settings'),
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
                border: primary ? null : Border.all(color: a.pal.line),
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
        return _s('كل يوم', 'Daily');
      case 'weekly':
        return _s('كل أسبوع', 'Weekly');
      case 'monthly':
        return _s('كل شهر', 'Monthly');
      default:
        return _s('مقفول', 'Off');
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
            child: Text(_s('النسخ على بيانات الموبايل', 'Back up over mobile data'),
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
          ? _s('النسخ التلقائي هيشتغل على الواي فاي وبيانات الموبايل',
              'Automatic backups will use Wi-Fi and mobile data')
          : _s('النسخ التلقائي هيشتغل على الواي فاي بس',
              'Automatic backups will use Wi-Fi only'));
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
            child: Text(_s('النسخ التلقائي', 'Automatic backup'),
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
      if (mounted) _toast(_s('النسخ التلقائي اتقفل', 'Automatic backup is off'));
      return;
    }
    var pass = await DriveAuto.savedPass();
    if (pass == null || pass.length < _kBackupPassMin) {
      final p = await _askPass(
        confirm: true,
        note: _s(
            'كلمة السر دي هتتحفظ مشفّرة على الجهاز (Android Keystore) عشان النسخة تشتغل لوحدها. النسخة نفسها على درايف وبتعيش بعد الموبايل — كلمة السر هي اللي مابتعيشش معاه',
            'This password is stored encrypted on the device (Android Keystore) so backups can run on their own. The backup itself is in Drive and outlives the phone - the password is what does not'),
      );
      if (p == null || !mounted) return;
      // (370) نفس البوابة قبل ما تتحفظ وتشتغل لوحدها.
      if (!await _confirmSavedOnce(p)) return;
      if (!mounted) return;
      final ok = await DriveAuto.savePass(p);
      if (!ok) {
        if (mounted) {
          _toast(_s('مش قادر أحفظ كلمة السر على الجهاز ده',
              'Could not save the password on this device'));
        }
        return;
      }
      pass = p;
    }
    n.setRest('driveAuto', f);
    await DriveAuto.syncSchedule(ref.read(appProvider));
    await _checkBattery();
    await _refreshPassFlag();
    if (mounted) _toast(_s('النسخ التلقائي اتفعّل', 'Automatic backup is on'));
    setState(() => _busy = true);
    try {
      final err = await DriveAuto.run(ref.read(appProvider), n, force: true);
      await _reload();
      if (mounted && err == 'fail') {
        _toast(_s('النسخة الأولى فشلت، هنجرب تاني بعدين',
            'The first automatic backup failed, will retry later'));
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
          title: _s('نسخة على جوجل درايف', 'Google Drive backup'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            ValueListenableBuilder<int>(
              valueListenable: driveUploads,
              builder: (context, n, _) => _CloudBadge(
                uploading: n > 0,
                uploadingText:
                    _s('بيترفع نسخة على درايف...', 'Uploading backup to Drive...'),
              ),
            ),
            if (_email != null) ...[
              const SizedBox(height: 4),
              Center(
                child: Text(
                    newest == null
                        ? _s('مفيش نسخة محفوظة لسه', 'No backup saved yet')
                        : _s('نسختك محفوظة', 'Your backup is saved'),
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(
                    newest == null
                        ? _s('اعمل نسخة تحمي بياناتك لو الجهاز ضاع أو اتبدّل',
                            'Make a backup so your data survives a lost or new phone')
                        : '${_s('آخر نسخة', 'Last backup')}: ${d2a(_day(newest.modified))} · ${d2a('${(newest.size / 1024).ceil()} KB')}',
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
                        _s('سجّل دخول بجوجل عشان ترفع نسخة مشفّرة بكلمة سر في مساحة مخفية خاصة بالتطبيق. التطبيق مبيشوفش أي ملف تاني في درايف',
                            'Sign in with Google to upload a password-encrypted backup to a hidden app-only area. The app cannot see any other Drive file'),
                        style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
                    const SizedBox(height: 14),
                    _btn(a, _s('تسجيل الدخول بجوجل', 'Sign in with Google'), _signIn,
                        primary: true),
                  ],
                ),
              )
            else ...[
              IosCard(
                child: Column(
                  children: [
                    _settingRow(a, _s('النسخ السحابي', 'Cloud backup'),
                        _s('مفعّل · جوجل', 'On · Google'), null),
                    _underRow(a, _s('نسخة من بياناتك بتتخزّن في مساحة خاصة بالتطبيق على جوجل درايف',
                        'A copy of your data, stored in a private app-only space on Google Drive')),
                    Divider(height: 1, color: p.line),
                    _settingRow(a, _s('الحساب', 'Account'), _email ?? '', null),
                    Divider(height: 1, color: p.line),
                    _settingRow(a, _s('النسخ التلقائي', 'Automatic backup'),
                        _freqLabel(freq), _pickFreq),
                    _underRow(a, _s('بياخد نسخة لوحده بالتكرار اللي تختاره، حتى والتطبيق مقفول',
                        'Takes a backup on the schedule you pick, even while the app is closed')),
                    Divider(height: 1, color: p.line),
                    _cellRow(a, d),
                    _underRow(a, _s('لو مقفولة، النسخ التلقائي على الواي فاي بس',
                        'Off means automatic backups use Wi-Fi only')),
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
                          child: Text(_s('التشفير', 'Encryption'),
                              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                        ),
                        Text(_s('بكلمة سر من اختيارك', 'With a password you choose'),
                            style: TextStyle(
                                fontWeight: FontWeight.w700, color: p.text)),
                      ],
                    ),
                    if (lastAuto != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(_s('آخر نسخة تلقائية', 'Last automatic'),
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
                        _s('النسخة بتتشفّر على جهازك قبل ما تترفع، وجودل مش بيشوف المحتوى',
                            'The backup is encrypted on your device before upload; Google cannot read it'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                    const SizedBox(height: 6),
                    Text(
                        _s('النسخة بتتحفظ على درايف وبتعيش بعد الموبايل. كلمة السر هي الحاجة الوحيدة اللي مابتعيشش: مع النسخ التلقائي البرنامج بيحفظها على الجهاز عشان يشتغل لوحده، ولو الموبايل ضاع أو اتغيّر مش هتكون موجودة — عشان كده لازم تكون محفوظة برّاه',
                            'The backup lives in Drive and outlives the phone. The password is the one thing that does not: with automatic backup on, the app keeps it on this device so it can run on its own, and on a lost or replaced phone it will not be there - so keep a copy outside'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                    if (_hasPass) ...[
                      const SizedBox(height: 6),
                      Text(
                          _s('النسخة الجديدة هتتشفّر بالباسورد المحفوظة على جهازك',
                              'The new backup will be encrypted with the password saved on this device'),
                          style: TextStyle(
                              fontSize: Fs.small, color: p.mut, height: 1.6)),
                    ],
                    const SizedBox(height: 6),
                    Text(
                        _s('لو نسيت الباسورد، دوس "نسيت الباسورد؟" في ديايلوج الباسورد - والنسخ القديمة مش بتتفتح من غيرها',
                            'Forgot it? The "Forgot password?" button in the password dialog explains it - old backups cannot be opened without it'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                    const SizedBox(height: 12),
                    _btn(a, _s('ارفع نسخة دلوقتي', 'Back up now'), _backup, primary: true),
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
                child: Text(_s('النسخ على درايف', 'Copies on Drive'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              ),
              if (_files.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Sp.x8),
                  child: Text(_s('مفيش نسخ على درايف', 'No backups on Drive'),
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
                        _s('قفل النسخ التلقائي', 'Turn automatic backups off'),
                        style: TextStyle(color: Sem.exp, fontSize: Fs.body)),
                  ),
                ),
              Center(
                child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
                  onPressed: _busy ? null : _signOut,
                  child: Text(_s('تسجيل الخروج', 'Sign out'),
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
