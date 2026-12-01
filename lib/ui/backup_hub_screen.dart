import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_scope.dart';
import 'backup_screen.dart';
import 'drive_backup_screen.dart';
import 'ios_list.dart';
import 'widgets.dart';

/// شاشة النسخ الاحتياطي الرئيسية: مدخلين بس، درايف وجهاز.
class BackupHubScreen extends ConsumerWidget {
  const BackupHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final ar = a.tr.isAr;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              IosSubHeader(title: a.tr.t('bk_title')),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.cloud_fill,
                  color: const Color(0xFF5AC8FA),
                  label: ar ? 'نسخ واسترجاع من جوجل درايف' : 'Back up or restore from Google Drive',
                  onTap: () => openDriveBackup(context),
                ),
              ]),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.device_phone_portrait,
                  color: const Color(0xFF5856D6),
                  label: ar ? 'نسخ واسترجاع من الجهاز' : 'Back up or restore from device',
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const BackupScreen())),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
