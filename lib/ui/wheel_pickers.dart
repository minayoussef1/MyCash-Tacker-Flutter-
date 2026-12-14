import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';

/// بيكرز عجلات iOS (مرحلة 167): بديل showDatePicker/showTimePicker بتاع
/// أندرويد في كل مكان. نفس أشكال المخرجات بالظبط: التاريخ DateTime? والوقت
/// TimeOfDay?. التأكيد بزرار "تمام"، والقفل أو السحب لتحت = إلغاء (null).
/// ترتيب أعمدة العجلة وصيغة ص/م بتتبع لغة التطبيق تلقائيًا (MaterialApp
/// عامل locale: Locale(s.lang))، فالعربي RTL بيطلع صح.

/// اختيار تاريخ بعجلة iOS. first/last حدود اختيارية (زي firstDate/lastDate).
Future<DateTime?> pickDateWheel(BuildContext context,
    {required DateTime initial, DateTime? first, DateTime? last}) async {
  var sel = initial;
  final ok = await _wheelSheet(
    context,
    CupertinoDatePicker(
      mode: CupertinoDatePickerMode.date,
      initialDateTime: initial,
      minimumDate: first,
      maximumDate: last,
      onDateTimeChanged: (d) => sel = d,
    ),
  );
  return ok ? sel : null;
}

/// اختيار وقت بعجلة iOS. بيرجع TimeOfDay زي showTimePicker بالظبط.
Future<TimeOfDay?> pickTimeWheel(BuildContext context,
    {required TimeOfDay initial}) async {
  final now = DateTime.now();
  var sel =
      DateTime(now.year, now.month, now.day, initial.hour, initial.minute);
  final ok = await _wheelSheet(
    context,
    CupertinoDatePicker(
      mode: CupertinoDatePickerMode.time,
      initialDateTime: sel,
      onDateTimeChanged: (d) => sel = d,
    ),
  );
  return ok ? TimeOfDay(hour: sel.hour, minute: sel.minute) : null;
}

/// شيت سفلي فيه العجلة + صف إلغاء/تمام. بيرجع true بس لما المستخدم يدوس تمام.
/// showAppSheet مرجعته void (showModalBottomSheet<void> في stack_menu.dart:29)،
/// فالنتيجة بتوصل بكولباك onResult مش بقيمة الـ pop — والسحب لتحت بيسيبها false.
Future<bool> _wheelSheet(BuildContext context, Widget wheel) async {
  var ok = false;
  await showAppSheet(
    context,
    _WheelBody(wheel: wheel, onResult: (v) => ok = v),
    compact: true,
  );
  return ok;
}

class _WheelBody extends StatelessWidget {
  final Widget wheel;
  final ValueChanged<bool> onResult;
  const _WheelBody({required this.wheel, required this.onResult});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                onResult(false);
                Navigator.pop(context);
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: Sp.x6, vertical: Sp.x6),
                child: Text(t('cancel'),
                    style: TextStyle(color: p.mut, fontSize: Fs.bodyL)),
              ),
            ),
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                onResult(true);
                Navigator.pop(context);
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: Sp.x6, vertical: Sp.x6),
                child: Text(t('ok'),
                    style: TextStyle(
                        color: a.acc[0],
                        fontSize: Fs.bodyL,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        SizedBox(height: 216, child: wheel),
        const SizedBox(height: 8),
      ],
    );
  }
}
