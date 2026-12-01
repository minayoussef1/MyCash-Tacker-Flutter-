import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/backup.dart';
import '../core/storage/drive_sync.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'backup_screen.dart';
import 'env_diag_card.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'widgets.dart';

void openDriveBackup(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const DriveBackupScreen()));

class DriveBackupScreen extends ConsumerStatefulWidget {
  const DriveBackupScreen({super.key});

  @override
  ConsumerState<DriveBackupScreen> createState() => _DriveBackupScreenState();
}

class _DriveBackupScreenState extends ConsumerState<DriveBackupScreen> {
  String? _email;
  List<DriveFile> _files = [];
  bool _busy = false;
  bool _diagBusy = false;
  String _diag1 = '';
  String _diag2 = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final e = await DriveSync.silent();
    if (!mounted) return;
    setState(() => _email = e);
    if (e != null) await _reload();
  }

  String _s(String ar, String en) => AppScope.of(context).tr.isAr ? ar : en;

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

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
            'خطأ داخلي مؤقت من خدمات جوجل. جرّب "حاول تاني"، ولو فضل شيل صلاحية التطبيق من حساب جوجل (myaccount.google.com/permissions) وجرّب تاني.',
            'Temporary internal error from Google Play services. Tap Try again; if it persists, remove the app from your Google account permissions and retry.');
      case 10:
        return _s('إعداد الـ OAuth مش مطابق للتطبيق: نوع الـ client، اسم الحزمة، أو بصمة SHA-1.',
            'OAuth client mismatch: client type, package name, or SHA-1.');
      case 12500:
        return _s('جوجل رفضت الطلب. راجع إعداد الـ OAuth.',
            'Google rejected the request. Check the OAuth setup.');
      case 12501:
        return _s('تسجيل الدخول اتلغى.', 'Sign-in was cancelled.');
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
    final retry = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: a.pal.panel,
        title: Text(_s('فشل تسجيل الدخول', 'Sign-in failed'),
            style: TextStyle(color: a.pal.text, fontSize: 17)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(detail, style: TextStyle(color: a.pal.text, fontSize: 12, height: 1.6)),
              if (hint.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(hint, style: TextStyle(color: a.pal.mut, fontSize: 12.5, height: 1.6)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: detail));
              if (ctx.mounted) Navigator.pop(ctx, false);
              if (mounted) _toast(_s('التفاصيل اتنسخت', 'Details copied'));
            },
            child: Text(_s('نسخ', 'Copy')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_s('حاول تاني', 'Try again')),
          ),
          TextButton(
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

  /// تشخيص 1: دخول بالهوية بس، من غير أي صلاحيات.
  Future<void> _diagIdentity() async {
    setState(() {
      _diagBusy = true;
      _diag1 = _s('بيحاول...', 'Trying...');
      _diag2 = '';
    });
    try {
      final e = await DriveSync.signInIdentityOnly();
      if (!mounted) return;
      setState(() => _diag1 =
          e == null ? _s('1) اتلغى', '1) cancelled') : _s('1) نجح: ', '1) ok: ') + e);
    } on DriveAuthError catch (err) {
      if (!mounted) return;
      setState(() => _diag1 = _s('1) فشل: ', '1) failed: ') + err.toString());
    } catch (err) {
      if (!mounted) return;
      setState(() => _diag1 = _s('1) فشل: ', '1) failed: ') + '$err');
    } finally {
      if (mounted) setState(() => _diagBusy = false);
    }
  }

  /// تشخيص 2: طلب صلاحية الدرايف على نفس الحساب.
  Future<void> _diagScope() async {
    setState(() {
      _diagBusy = true;
      _diag2 = _s('بيطلب الصلاحية...', 'Requesting the scope...');
    });
    try {
      final ok = await DriveSync.requestDriveScopeAfterIdentity();
      if (!mounted) return;
      setState(() => _diag2 = ok
          ? _s('2) الصلاحية اتاخدت', '2) scope granted')
          : _s('2) الصلاحية مرفوضة', '2) scope denied'));
    } on DriveAuthError catch (err) {
      if (!mounted) return;
      setState(() => _diag2 = _s('2) فشل: ', '2) failed: ') + err.toString());
    } catch (err) {
      if (!mounted) return;
      setState(() => _diag2 = _s('2) فشل: ', '2) failed: ') + '$err');
    } finally {
      if (mounted) setState(() => _diagBusy = false);
    }
  }

  /// بيسأل عن كلمة سر النسخة. confirm=true بيطلبها مرتين.
  Future<String?> _askPass({required bool confirm}) async {
    final a = AppScope.of(context);
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: a.pal.panel,
        title: Text(_s('كلمة سر النسخة', 'Backup password'),
            style: TextStyle(color: a.pal.text, fontSize: 17)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (confirm)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                    _s('لو نسيتها مفيش طريقة ترجع بيها النسخة.',
                        'If you forget it, the backup cannot be recovered.'),
                    style: TextStyle(color: a.pal.mut, fontSize: 12.5)),
              ),
            TextField(
              controller: c1,
              obscureText: true,
              style: TextStyle(color: a.pal.text),
              decoration: InputDecoration(hintText: _s('كلمة السر', 'Password')),
            ),
            if (confirm)
              TextField(
                controller: c2,
                obscureText: true,
                style: TextStyle(color: a.pal.text),
                decoration: InputDecoration(hintText: _s('أعد كتابتها', 'Repeat it')),
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(a.tr.t('cancel'))),
          TextButton(
            onPressed: () {
              final p = c1.text;
              if (p.length < 6 || (confirm && p != c2.text)) return;
              Navigator.pop(ctx, p);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
    c1.dispose();
    c2.dispose();
    return r;
  }

  Future<void> _backup() async {
    final pass = await _askPass(confirm: true);
    if (pass == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final d = ref.read(appProvider);
      final plain = await Backup.exportFull(d);
      final enc = await DriveSync.encryptText(plain, pass);
      final name = 'mycash-${DateTime.now().toUtc().millisecondsSinceEpoch}.enc.json';
      await DriveSync.upload(name, enc);
      ref.read(appProvider.notifier).setRest('lastBackup', isoDay(DateTime.now()));
      await _reload();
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
      await confirmAndRestore(context, ref, data);
    } catch (_) {
      if (mounted) _toast(_s('فشل تحميل النسخة', 'Download failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _btn(AppScope a, String label, VoidCallback? f, {bool primary = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: _busy ? null : f,
          child: Opacity(
            opacity: _busy ? 0.5 : 1,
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
        ),
      );

  String _day(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? iso : '${isoDay(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              IosSubHeader(title: _s('نسخة على جوجل درايف', 'Google Drive backup')),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_email == null) ...[
                      Text(
                          _s('سجّل دخول بجوجل عشان ترفع نسخة مشفّرة بكلمة سر في مساحة مخفية خاصة بالتطبيق. التطبيق مبيشوفش أي ملف تاني في درايف.',
                              'Sign in with Google to upload a password-encrypted backup to a hidden app-only area. The app cannot see any other Drive file.'),
                          style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
                      const SizedBox(height: 14),
                      _btn(a, _s('تسجيل الدخول بجوجل', 'Sign in with Google'), _signIn, primary: true),
                    ] else ...[
                      Text(_email!,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.text)),
                      const SizedBox(height: 12),
                      _btn(a, _s('ارفع نسخة دلوقتي', 'Back up now'), _backup, primary: true),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Center(child: CupertinoActivityIndicator()),
                        ),
                      if (_files.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(_s('مفيش نسخ على درايف', 'No backups on Drive'),
                              textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
                        ),
                      for (final f in _files)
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
                                child: Text('${_day(f.modified)} • ${(f.size / 1024).ceil()} KB',
                                    style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                              ),
                              TextButton(
                                onPressed: _busy ? null : () => _restore(f),
                                child: Text(_s('استرجاع', 'Restore')),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 6),
                      _btn(a, _s('تسجيل الخروج', 'Sign out'), _signOut),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              IosSubHeader(title: _s('تشخيص تسجيل الدخول', 'Sign-in diagnosis')),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                        _s('الخطوة 1 بتدخل من غير أي صلاحيات. لو نجحت، يبقى اسم الحزمة والبصمة سليمين والمشكلة في خطوة الصلاحية مش في التطبيق.',
                            'Step 1 signs in with no scopes. If it works, the package and SHA-1 are fine and the problem is the scope step, not the app.'),
                        style: TextStyle(fontSize: 12, color: p.mut, height: 1.6)),
                    const SizedBox(height: 12),
                    _btn(a, _s('1) دخول بدون صلاحيات', '1) Sign in with no scopes'),
                        _diagBusy ? null : () => _diagIdentity()),
                    if (_diag1.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      SelectableText(_diag1,
                          style: TextStyle(fontSize: 12, color: p.text, height: 1.5)),
                    ],
                    const SizedBox(height: 10),
                    _btn(a, _s('2) طلب صلاحية الدرايف', '2) Request the Drive scope'),
                        _diagBusy ? null : () => _diagScope()),
                    if (_diag2.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      SelectableText(_diag2,
                          style: TextStyle(fontSize: 12, color: p.text, height: 1.5)),
                    ],
                    if (_diag1.isNotEmpty || _diag2.isNotEmpty)
                      TextButton(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: '$_diag1\n$_diag2'));
                          if (mounted) _toast(_s('النتيجة اتنسخت', 'Result copied'));
                        },
                        child: Text(_s('نسخ النتيجة', 'Copy result')),
                      ),
                  ],
                ),
              ),
              const EnvDiagCard(),
            ],
          ),
        ),
      ),
    );
  }
}
