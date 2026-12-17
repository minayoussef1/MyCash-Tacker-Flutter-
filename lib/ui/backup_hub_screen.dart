import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/storage/drive_auto.dart';
import '../core/storage/drive_sync.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'backup_screen.dart';
import 'drive_backup_screen.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'kit.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

/// هب النسخ الاحتياطي: حالة النسخة + مكان النسخ + النسخ السابقة + النسخ التلقائي
class BackupHubScreen extends ConsumerStatefulWidget {
  const BackupHubScreen({super.key});

  @override
  ConsumerState<BackupHubScreen> createState() => _BackupHubScreenState();
}

class _BackupHubScreenState extends ConsumerState<BackupHubScreen> {
  static const _blue = Color(0xFF0A84FF);
  static const _green = Color(0xFF34C759);
  static const _grey = Color(0xFF8E8E93);

  bool _loading = true;
  List<DriveFile> _files = const [];


  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final email = await DriveSync.silent();
    if (!mounted) return;
    if (email == null) {
      setState(() {
        _files = const [];
        _loading = false;
      });
      return;
    }
    try {
      final files = await DriveSync.list();
      if (!mounted) return;
      setState(() {
        _files = files;
        _loading = false;
      });
    } catch (_) {
      // لو مفيش نت أو درايف وقّع: بنعرض "مفيش نسخ" بدل ما نعلّق على التحميل
      if (!mounted) return;
      setState(() {
        _files = const [];
        _loading = false;
      });
    }
  }

  String _day(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${isoDay(d)} $hh:$mm';
  }

  String _freqLabel(String f) => switch (f) {
        'daily' => AppScope.of(context).tr.t('bh_daily'),
        'weekly' => AppScope.of(context).tr.t('bh_weekly'),
        'monthly' => AppScope.of(context).tr.t('bh_monthly'),
        _ => AppScope.of(context).tr.t('bh_off'),
      };

  Widget _sec(BuildContext c, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x18, Sp.x4, Sp.x8),
        child: Text(title,
            style: TextStyle(
                fontSize: Fs.sub, fontWeight: FontWeight.w700, color: AppScope.of(c).pal.mut)),
      );

  /// صف بتايل أيقونة + عنوان + سطر وصفي + سهم أو سويتش
  Widget _tileRow({
    required IconData icon,
    required Color tileColor,
    Color iconColor = Colors.white,
    required String title,
    required String sub,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final p = AppScope.of(context).pal;
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x2, vertical: Sp.x8),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration:
                  BoxDecoration(color: tileColor, borderRadius: BorderRadius.circular(Rd.m)),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: Fs.bodyL, fontWeight: FontWeight.w600, color: p.text)),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: Fs.p12_5, height: 1.35, color: p.mut)),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing,
            ] else if (onTap != null)
              chev(context, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final d = ref.watch(appProvider);
    final newest = _files.isEmpty ? null : _files.first;
    final hasBackup = newest != null;
    final freq = DriveAuto.freq(d);

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: AppScope.of(context).tr.t('bh_backup'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [

            // هيرو الحالة + زرار النسخ الفوري
            IosCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: (hasBackup ? _green : _grey).withValues(alpha: .12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          hasBackup ? CupertinoIcons.checkmark : CupertinoIcons.cloud,
                          size: 30,
                          color: hasBackup ? _green : p.mut,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _loading
                                  ? AppScope.of(context).tr.t('bh_checking_your_latest_backup')
                                  : (hasBackup
                                      ? AppScope.of(context).tr.t('bh_your_backup_is_safe')
                                      : AppScope.of(context).tr.t('bh_no_backup_yet')),
                              style: TextStyle(
                                  fontSize: Fs.title, fontWeight: FontWeight.w700, color: p.text),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _loading
                                  ? ' '
                                  : (hasBackup
                                      ? '${AppScope.of(context).tr.t('bh_latest')} ${d2a(_day(newest.modified))} · ${d2a('${(newest.size / 1024).ceil()} KB')}'
                                      : AppScope.of(context).tr.t('bh_if_your_phone_is')),
                              style: TextStyle(fontSize: Fs.p12_5, height: 1.4, color: p.mut),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PressScale(
                    onTap: () async {
                      await openDriveBackup(context, autoBackup: true);
                      _load();
                    },
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: _blue,
                        borderRadius: BorderRadius.circular(Rd.xl),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(CupertinoIcons.arrow_up, size: 18, color: Colors.white),
                          const SizedBox(width: 8),
                          // (400) النص بيلين: على ٢٠٠٪ + تكبير ١٣٠٪ كان بيزقّ
                          // الزرار ٤٣px برّه.
                          Flexible(
                            child: Text(
                              AppScope.of(context).tr.t('bh_back_up_now'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: Fs.bodyL, fontWeight: FontWeight.w600, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            _sec(context, AppScope.of(context).tr.t('bh_backup_location')),
            IosCard(
              child: Column(
                children: [
                  _tileRow(
                    icon: CupertinoIcons.cloud_fill,
                    tileColor: _blue,
                    title: AppScope.of(context).tr.t('bh_google_drive'),
                    sub: AppScope.of(context).tr.t('bh_a_password_encrypted_backup'),
                    onTap: () async {
                      await openDriveBackup(context);
                      _load();
                    },
                  ),
                  Divider(height: 1, color: p.line),
                  _tileRow(
                    icon: CupertinoIcons.device_phone_portrait,
                    tileColor: _grey,
                    title: AppScope.of(context).tr.t('bh_this_device'),
                    sub: AppScope.of(context).tr.t('bh_a_file_on_your'),
                    onTap: () async {
                      await Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => const BackupScreen()));
                      _load();
                    },
                  ),
                ],
              ),
            ),

            _sec(context, AppScope.of(context).tr.t('bh_previous_backups')),
            IosCard(
              child: _loading
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: Sp.x12),
                      child: Text(AppScope.of(context).tr.t('bh_loading_your_backups'),
                          style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                    )
                  : _files.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: Sp.x12),
                          child: Text(AppScope.of(context).tr.t('bh_no_previous_backups'),
                              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < _files.length && i < 5; i++) ...[
                              if (i > 0) Divider(height: 1, color: p.line),
                              _tileRow(
                                icon: CupertinoIcons.clock_fill,
                                tileColor: _blue.withValues(alpha: .12),
                                iconColor: _blue,
                                title: _day(_files[i].modified),
                                sub: d2a('${(_files[i].size / 1024).ceil()} KB'),
                                onTap: () async {
                                  await openDriveBackup(context, restore: _files[i]);
                                  _load();
                                },
                              ),
                            ],
                          ],
                        ),
            ),

            _sec(context, AppScope.of(context).tr.t('bh_auto_backup')),
            IosCard(
              child: Column(
                children: [
                  _tileRow(
                    icon: CupertinoIcons.repeat,
                    tileColor: _green,
                    title: AppScope.of(context).tr.t('bh_frequency'),
                    sub: AppScope.of(context).tr.t('bh_takes_a_backup_on'),
                    // (391) الـtrailing ليه سقف: على ٢٠٠٪ + تكبير كان بيزقّ
                    // السطر ٤٣px برّه. النص بيقصر بـ«…» بدل ما يكبّر السطر.
                    // (400) السقف نسبة من عرض السطر مش مضروب في حجم النص:
                    // لما كان 96×٢ على ٢٠٠٪ كان بيسحب ١٩٢pt ويزقّ السطر.
                    trailing: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .32),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(_freqLabel(freq),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: Fs.p13_5, color: p.mut)),
                          ),
                          const SizedBox(width: 2),
                          chev(context, size: 18),
                        ],
                      ),
                    ),
                    onTap: () async {
                      await openDriveBackup(context);
                      _load();
                    },
                  ),
                  Divider(height: 1, color: p.line),
                  // (373) الصف والمفتاح عقدة واحدة.
                  MergeSemantics(child: _tileRow(
                    icon: CupertinoIcons.wifi,
                    tileColor: _grey,
                    title: AppScope.of(context).tr.t('bh_back_up_on_mobile'),
                    sub: AppScope.of(context).tr.t('bh_off_means_automatic_backups'),
                    // (221) نفس مفتاح التطبيق: بيتحول زجاج مع «الزجاج السائل».
                    trailing: IosSwitch(
                      label: AppScope.of(context).tr.t('bh_back_up_on_mobile_2'),
                      value: DriveAuto.cellOk(d),
                      onChanged: (v) =>
                          DriveAuto.setCellAllowed(ref.read(appProvider.notifier), d, v),
                    ),
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
