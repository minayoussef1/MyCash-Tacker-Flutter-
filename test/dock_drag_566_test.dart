// (566) ضغطة مطولة على الدوك + سحب الكبسولة.
// القواعد: ٣٥٠ms قبل ما الكبسولة تتعلّق؛ قبلها مفيش أي حركة للكبسولة؛ حركة
// أكبر من ٨px قبل المطولة بتلغيها (فالضغط العادي ما بيفتحهاش)؛ الأيقونات
// بتفضل ثابتة أثناء السحب؛ السيب على تاب يفعّله، والسيب في النص بيرجّعها.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

Widget _dock({required ValueChanged<int> onTap, int index = 0}) => MaterialApp(
      builder: (_, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: AppScope(
          pal: Pal.light,
          acc: const [Color(0xFF306B60), Color(0xFF25574E)],
          tr: Tr('ar'),
          perf: Perf.high,
          child: child!,
        ),
      ),
      home: Scaffold(
        bottomNavigationBar: AppDock(index: index, onTap: onTap),
      ),
    );

Finder get _bar => find.byKey(const ValueKey('dock-bar'));
Finder get _capsule => find.byKey(const ValueKey('dock-capsule'));

/// مركز التاب رقم [i] — في RTL التاب ٠ على اليمين.
Offset _slot(WidgetTester t, int i) {
  final r = t.getRect(_bar);
  final w = r.width / 4;
  return Offset(r.left + w * (3 - i) + w / 2, r.center.dy);
}

void main() {
  tearDown(() {
    blurScale = 1.0;
    liquidGlass = true;
  });

  testWidgets('566 ضغطة قصيرة: الكبسولة ما بتتحركش قبل السيب، والتاب يتفعّل',
      (t) async {
    var tapped = -1;
    await t.pumpWidget(_dock(onTap: (i) => tapped = i));
    await t.pumpAndSettle();
    final rest = t.getRect(_capsule).left;

    final g = await t.startGesture(_slot(t, 3));
    await t.pump(const Duration(milliseconds: 150));
    expect(t.getRect(_capsule).left, closeTo(rest, .5),
        reason: 'مفيش زقّ فوري للكبسولة (كان قرار ٥٣١ واتغيّر)');
    await g.up();
    await t.pump(const Duration(milliseconds: 700));
    expect(tapped, 3);
  });

  testWidgets('566 مطولة على التاب المختار: مفيش تغيير، والكبسولة ترجع مكانها',
      (t) async {
    var tapped = -1;
    await t.pumpWidget(_dock(onTap: (i) => tapped = i));
    await t.pumpAndSettle();
    final rest = t.getRect(_capsule).left;

    // إمساك على التاب المختار نفسه (الرئيسية) وسيب من غير حركة.
    final g = await t.startGesture(_slot(t, 0));
    await t.pump(const Duration(milliseconds: 450)); // المطولة اشتغلت
    expect(t.getRect(_capsule).left, closeTo(rest, .5),
        reason: 'الإمساك لوحده ما بيحركش الكبسولة');
    await g.up();
    await t.pump(const Duration(milliseconds: 700));
    expect(tapped, -1, reason: 'سيب على التاب المختار: مفيش تغيير');
    expect(t.getRect(_capsule).left, closeTo(rest, 1.5),
        reason: 'رجعت بسبرينج لمكانها');
  });

  testWidgets('566 مطولة على تاب تاني: السيب عليه بيفعّله', (t) async {
    var tapped = -1;
    await t.pumpWidget(_dock(onTap: (i) => tapped = i));
    await t.pumpAndSettle();
    final g = await t.startGesture(_slot(t, 3));
    await t.pump(const Duration(milliseconds: 450));
    await g.up();
    await t.pump(const Duration(milliseconds: 700));
    expect(tapped, 3, reason: 'الإمساك على تاب والسيب عليه = تنقّل');
  });

  testWidgets('566 مطولة + سحب: الكبسولة تتبع الصباع وتتمطّ، والأيقونات ثابتة',
      (t) async {
    var tapped = -1;
    await t.pumpWidget(_dock(onTap: (i) => tapped = i));
    await t.pumpAndSettle();

    final restCap = t.getRect(_capsule);
    final restW = restCap.width;
    final icon0 = t.getRect(find.byKey(const ValueKey('dock-icon-0')));
    final icon3 = t.getRect(find.byKey(const ValueKey('dock-icon-3')));

    final g = await t.startGesture(_slot(t, 0));
    await t.pump(const Duration(milliseconds: 450));
    // سحب على مراحل لحد تاب الضبط (٣).
    final from = _slot(t, 0);
    final to = _slot(t, 3);
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await t.pump(const Duration(milliseconds: 16));
    }

    // الأيقونات ثابتة بالبكسل.
    expect(t.getRect(find.byKey(const ValueKey('dock-icon-0'))), icon0,
        reason: 'أيقونة الرئيسية ما اتحركتش');
    expect(t.getRect(find.byKey(const ValueKey('dock-icon-3'))), icon3,
        reason: 'أيقونة الضبط ما اتحركتش');
    // الكبسولة اتحركت ناحية الضبط (شمال في RTL) واتمطّت.
    expect(t.getRect(_capsule).left, lessThan(restCap.left - 40),
        reason: 'الكبسولة بتتبع الصباع');
    expect(t.getRect(_capsule).width, greaterThan(restW),
        reason: 'بتتمطّ وهي ماسكة');

    await g.up();
    await t.pump(const Duration(milliseconds: 800));
    expect(tapped, 3, reason: 'السيب على تاب يفعّله');
  });

  testWidgets('566 حركة قبل الـ٣٥٠ms بتلغي المطولة', (t) async {
    var tapped = -1;
    await t.pumpWidget(_dock(onTap: (i) => tapped = i));
    await t.pumpAndSettle();
    final rest = t.getRect(_capsule).left;

    final g = await t.startGesture(_slot(t, 0));
    await t.pump(const Duration(milliseconds: 100));
    await g.moveBy(const Offset(-30, 0));
    await t.pump(const Duration(milliseconds: 500)); // المؤقّت كان اتلغى
    expect(t.getRect(_capsule).left, closeTo(rest, .5),
        reason: 'مفيش إمساك: الحركة قبل المطولة ألغتها');

    await g.up();
    await t.pump(const Duration(milliseconds: 700));
    // ضغطة عادية: التفعيل على التاب اللي تحت الصباع عند السيب (الرئيسية).
    expect(tapped, -1, reason: 'الصباع رجع على نفس التاب المختار');
  });

  test('566 الضغطة المطولة ٣٥٠ms (حرس على المصدر)', () {
    final src = File('lib/ui/dock.dart').readAsStringSync();
    expect(src.contains('_kHold = Duration(milliseconds: 350)'), isTrue);
    expect(src.contains('_hold?.cancel()'), isTrue,
        reason: 'المؤقّت لازم يتلغي على الرفع/الإلغاء');
    expect(src.contains('if (_pointer != null) return;'), isTrue,
        reason: 'صباع تاني أثناء السحب يتجاهل');
  });
}
