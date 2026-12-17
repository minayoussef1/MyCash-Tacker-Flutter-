import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/accounts_data.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'stack_menu.dart' show showAppSheet;

/// (379) اختيار البلد — نفس الشيت اللي كان جوه الترحيب، بقى باب واحد
/// بيتنادى من الترحيب ومن الإعدادات. البلد بيحفظ كوده ويظبط العملة عليه.
Future<void> openCountrySheet(
    BuildContext context, WidgetRef ref, String current) async {
  final a = AppScope.of(context);
  final t = a.tr.t;
  String? picked;
  await showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('country'),
              style: TextStyle(
                  fontSize: Fs.title,
                  fontWeight: FontWeight.w800,
                  color: a.pal.text)),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final c in kAccCountries)
                  GestureDetector(
                    onTap: () {
                      picked = c.code;
                      Navigator.pop(context);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: Sp.x6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: Sp.x14, vertical: 13),
                      decoration: BoxDecoration(
                        color: c.code == current
                            ? a.acc[0].withValues(alpha: .14)
                            : a.pal.inp,
                        borderRadius: BorderRadius.circular(Rd.l),
                        border: Border.all(
                            color: c.code == current
                                ? a.acc[0]
                                : a.pal.line),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${c.flag}  ${c.name(a.tr.isAr)} · ${c.cur}',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: a.pal.text)),
                          ),
                          if (c.code == current)
                            Icon(CupertinoIcons.checkmark_alt,
                                size: 18, color: a.acc[0]),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  if (picked == null) return;
  final n = ref.read(appProvider.notifier);
  n.setRest('country', picked);
  n.setCur(accCountry(picked!).cur);
}
