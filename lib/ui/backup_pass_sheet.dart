import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart';
import 'stack_menu.dart';

/// (560) النسخة التلقائية مالهاش معنى من غير كلمة سر، فالسؤال بيجي مرة واحدة
/// وقت التفعيل وخلاص: يا يولّدها التطبيق (الافتراضي، ضغطة واحدة)، يا يكتب
/// واحدة من عنده. اللي بيولّدها بتتعرض مرة واحدة في [confirmSavedOnce] وخلاص.
Future<String?> showBackupPassChoice(BuildContext c) => showAppSheet<String>(
      c,
      const BackupPassChoice(),
      compact: true,
      fitContent: true,
    );

/// كلمة سر قوية ٢٠ حرف من غير الحروف المتلخبطة (0/O، 1/l/I) عشان تتنقل بإيد.
String genBackupPass() {
  const abc = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  return List.generate(20, (_) => abc[r.nextInt(abc.length)]).join();
}

/// شيت الاختيار: «ولّدها لي» الأول (الإجراء الأساسي، لون الأكسنت)،
/// «اكتب كلمة سر» تحته، و«إلغاء» في مجموعة لوحدها.
class BackupPassChoice extends StatelessWidget {
  const BackupPassChoice({super.key});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;

    Widget row(String label,
        {required String value,
        bool accent = false,
        bool bold = false}) {
      return Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: () => Navigator.of(context).pop(value),
        child: PressHighlight(
          onTap: () => Navigator.of(context).pop(value),
          child: SizedBox(
            height: 50,
            child: Center(
              child: Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                      fontSize: Fs.bodyL,
                      color: accent ? a.acc[0] : p.text)),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      scopesRoute: true,
      namesRoute: true,
      label: t('dbk_backup_password'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x8, 0, Sp.x8, Sp.x8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x12),
              child: Text(t('dbk_pass_choice_msg'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: Fs.sub, height: 1.5, color: p.mut)),
            ),
            IosGroup(dividerIndent: 0, marginBottom: Sp.x8, rows: [
              row(t('dbk_pass_generate'), value: 'gen', accent: true),
              row(t('dbk_pass_write'), value: 'write'),
            ]),
            IosGroup(dividerIndent: 0, marginBottom: 0, rows: [
              row(t('cancel'), value: '', bold: true),
            ]),
          ],
        ),
      ),
    );
  }
}
