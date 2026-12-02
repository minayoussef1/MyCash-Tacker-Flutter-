import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/state/app_state.dart';
import '../core/storage/backup.dart';
import '../core/storage/drive_auto.dart';
import '../core/storage/drive_sync.dart';
import 'stack_menu.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'backup_screen.dart';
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
  bool _notExempt = false;

  /// تنبيه البطارية اترفض في الجلسة دي - مش هنرجّعه تاني فيها.
  static bool _batDismissed = false;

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
    await _checkBattery();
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

  /// بيسأل عن كلمة سر النسخة. confirm=true بيطلبها مرتين.
  /// [note] نص زيادة تحت العنوان (مثلاً سبب الطلب في حالة الحذف).
  Future<String?> _askPass({required bool confirm, String? note}) async {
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
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(note,
                    style: TextStyle(color: a.pal.mut, fontSize: 12.5, height: 1.5)),
              ),
            if (confirm)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                    _s('لو نسيتها مفيش طريقة ترجع بيها النسخة.',
                        'If you forget it, the backup cannot be recovered.'),
                    style: TextStyle(color: a.pal.mut, fontSize: 12.5)),
              ),
            _PassField(
              controller: c1,
              hint: _s('كلمة السر', 'Password'),
              textColor: a.pal.text,
              iconColor: a.pal.mut,
              autofocus: true,
            ),
            if (confirm) ...[
              const SizedBox(height: 8),
              _PassField(
                controller: c2,
                hint: _s('أعد كتابتها', 'Repeat it'),
                textColor: a.pal.text,
                iconColor: a.pal.mut,
              ),
            ],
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
    var pass = await DriveAuto.savedPass();
    if (pass == null || pass.length < 6) {
      pass = await _askPass(confirm: true);
    }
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
  Future<void> _delete(DriveFile f) async {
    final pass = await _askPass(
      confirm: false,
      note: _s(
          'عشان نمسح النسخة دي، اكتب كلمة السر بتاعتها. لو الكلمة غلط مش هيتحذف أي حاجة.',
          'To delete this backup, enter its password. A wrong password deletes nothing.'),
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
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: a.pal.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(CupertinoIcons.battery_25, size: 20, color: Sem.exp),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _s(
                      'النسخ في الخلفية ممكن يتأخر بسبب توفير البطارية. اسمح للتطبيق يشتغل في الخلفية عشان النسخة تيجي في معادها. في بعض الأجهزة (شاومي/هواوي/أوبو) محتاج كمان تفعّل «التشغيل التلقائي» من إعدادات التطبيق.',
                      'Background backups may be delayed by battery saving. Allow the app to run in the background so backups arrive on time. On some phones (Xiaomi/Huawei/OPPO) you also need to enable "Auto-launch" in the app settings.'),
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: p.text),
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
                              fontSize: 13, fontWeight: FontWeight.w700, color: a.acc[0])),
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
                              fontSize: 13, fontWeight: FontWeight.w700, color: a.acc[0])),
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
              padding: const EdgeInsets.all(6),
              child: Icon(CupertinoIcons.xmark, size: 16, color: p.mut),
            ),
          ),
        ],
      ),
    );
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: p.text)),
            ),
            Text(value, style: TextStyle(fontSize: 14, color: p.mut)),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              Icon(CupertinoIcons.chevron_forward, size: 15, color: p.mut),
            ],
          ],
        ),
      ),
    );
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
                    fontSize: 17,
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
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: cur == e.key
                      ? AppScope.of(context).acc[0].withValues(alpha: .14)
                      : AppScope.of(context).pal.inp,
                  borderRadius: BorderRadius.circular(14),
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
      if (mounted) _toast(_s('النسخ التلقائي اتقفل', 'Automatic backup is off'));
      return;
    }
    var pass = await DriveAuto.savedPass();
    if (pass == null || pass.length < 6) {
      final p = await _askPass(
        confirm: true,
        note: _s(
            'كلمة السر دي هتتحفظ مشفّرة على الجهاز (Android Keystore) عشان النسخة تشتغل لوحدها.',
            'This password is stored encrypted on the device (Android Keystore) so backups can run on their own.'),
      );
      if (p == null || !mounted) return;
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
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              IosSubHeader(title: _s('نسخة على جوجل درايف', 'Google Drive backup')),
              ValueListenableBuilder<int>(
                valueListenable: driveUploads,
                builder: (context, n, _) => _CloudBadge(
                  uploading: n > 0,
                  uploadingText:
                      _s('بيترفع نسخة على درايف...', 'Uploading backup to Drive...'),
                ),
              ),
              if (_email == null)
                IosCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                          _s('سجّل دخول بجوجل عشان ترفع نسخة مشفّرة بكلمة سر في مساحة مخفية خاصة بالتطبيق. التطبيق مبيشوفش أي ملف تاني في درايف.',
                              'Sign in with Google to upload a password-encrypted backup to a hidden app-only area. The app cannot see any other Drive file.'),
                          style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
                      const SizedBox(height: 14),
                      _btn(a, _s('تسجيل الدخول بجوجل', 'Sign in with Google'), _signIn,
                          primary: true),
                    ],
                  ),
                )
              else ...[
                IosCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(_s('آخر نسخة', 'Last backup'),
                                style: TextStyle(fontSize: 13, color: p.mut)),
                          ),
                          Text(
                              newest == null
                                  ? _s('مفيش نسخة', 'None yet')
                                  : '${_day(newest.modified)} · ${(newest.size / 1024).ceil()} KB',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: p.text)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(_s('التشفير', 'Encryption'),
                                style: TextStyle(fontSize: 13, color: p.mut)),
                          ),
                          Text(_s('AES-256 بكلمة سر', 'AES-256, password'),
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
                                  style: TextStyle(fontSize: 13, color: p.mut)),
                            ),
                            Text(_day(lastAuto.toIso8601String()),
                                style: TextStyle(
                                    fontWeight: FontWeight.w700, color: p.text)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                          _s('النسخة بتتشفّر على جهازك قبل ما تترفع، وجودل مش بيشوف المحتوى.',
                              'The backup is encrypted on your device before upload; Google cannot read it.'),
                          style: TextStyle(fontSize: 12, color: p.mut, height: 1.6)),
                      const SizedBox(height: 12),
                      _btn(a, _s('ارفع نسخة دلوقتي', 'Back up now'), _backup, primary: true),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Center(child: CupertinoActivityIndicator()),
                        ),
                    ],
                  ),
                ),
                IosCard(
                  child: Column(
                    children: [
                      _settingRow(a, _s('النسخ التلقائي', 'Automatic backup'),
                          _freqLabel(freq), _pickFreq),
                      Divider(height: 1, color: p.line),
                      _settingRow(a, _s('الحساب', 'Account'), _email ?? '', null),
                    ],
                  ),
                ),
                if (_notExempt &&
                    !_batDismissed &&
                    DriveAuto.freq(d) != 'off')
                  _batteryCard(a),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Text(_s('النسخ على درايف', 'Copies on Drive'),
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
                ),
                if (_files.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(_s('مفيش نسخ على درايف', 'No backups on Drive'),
                        textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
                  ),
                for (final f in _files)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: iosSurfaceOf(p),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${_day(f.modified)} • ${(f.size / 1024).ceil()} KB',
                              style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                        ),
                        IconButton(
                          tooltip: _s('حذف', 'Delete'),
                          icon: Icon(CupertinoIcons.trash, size: 20, color: Sem.exp),
                          onPressed: _busy ? null : () => _delete(f),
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
      padding: const EdgeInsets.only(bottom: 12),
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
                    fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut)),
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

/// حقل كلمة سر بشكل iOS: زرار عين على الشمال يبيّن/يخفي اللي بتكتبه.
/// شغّال بنفس الشكل على أندرويد وعلى iOS.
class _PassField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final Color textColor;
  final Color iconColor;
  final bool autofocus;
  const _PassField({
    required this.controller,
    required this.hint,
    required this.textColor,
    required this.iconColor,
    this.autofocus = false,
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
      autocorrect: false,
      enableSuggestions: false,
      style: TextStyle(color: widget.textColor),
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixIcon: IconButton(
          tooltip: '',
          icon: Icon(
            _show ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
            size: 20,
            color: widget.iconColor,
          ),
          onPressed: () => setState(() => _show = !_show),
        ),
      ),
    );
  }
}
