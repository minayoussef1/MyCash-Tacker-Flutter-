import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/cats.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/cats_screen.dart';
import 'package:mycash/ui/ios_list.dart';

/// (501) شاشة إدارة الفئات مجمّعة: عنوان «تصنيفاتك»، «تصنيف جديد» آخر صف
/// جوه القسم، و«تعديل» في الشريط بيفتح وضع تعديل كامل (حذف + ترتيب + «تم»).
void main() {
  const acc = Color(0xFF4F7CFF);

  AppData data() => AppData(
        settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
        tx: const [],
        wallets: const [],
        rest: {
          'cats': [
            {'name': 'قهوة', 'icon': '☕', 'type': 'expense'},
            {'name': 'سفر', 'icon': '✈️', 'type': 'expense'},
          ],
        },
      );

  Widget host(AppData d) => ProviderScope(
        overrides: [appProvider.overrideWith((_) => AppNotifier(d))],
        child: MaterialApp(
          locale: const Locale('ar'),
          builder: (c, w) => Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: const [acc, acc],
              child: w!,
            ),
          ),
          home: const CatsScreen(),
        ),
      );

  setUp(() => applyUserCats(null));
  tearDown(() => applyUserCats(null));

  testWidgets('501 القسم بعنوانه وصف الإضافة جواه', (t) async {
    final d = data();
    applyUserCats(d.rest['cats']);
    await t.pumpWidget(host(d));
    await t.pump(const Duration(milliseconds: 200));

    // عنوان القسم فوق القايمة.
    expect(find.text('تصنيفاتك'), findsOneWidget);
    // «تصنيف جديد» بقى في نفس مجموعة الفئات مش مجموعة لوحده.
    final add = find.text('تصنيف جديد');
    final coffee = find.text('قهوة');
    expect(add, findsOneWidget);
    expect(coffee, findsOneWidget);
    final addGroup = find.ancestor(of: add, matching: find.byType(IosGroup));
    final catGroup = find.ancestor(of: coffee, matching: find.byType(IosGroup));
    expect(addGroup, findsOneWidget);
    expect(catGroup, findsOneWidget);
    expect(addGroup.evaluate().single.widget, catGroup.evaluate().single.widget);
    // زرار التعديل في الشريط.
    expect(find.text('تعديل'), findsOneWidget);
  });

  testWidgets('501 وضع التعديل: حذف وسحب و«تم»، وصف الإضافة بيختفي',
      (t) async {
    final d = data();
    applyUserCats(d.rest['cats']);
    await t.pumpWidget(host(d));
    await t.pump(const Duration(milliseconds: 200));

    expect(find.byIcon(CupertinoIcons.minus_circle_fill), findsNothing);
    await t.tap(find.text('تعديل'));
    await t.pump(const Duration(milliseconds: 300));

    expect(find.byIcon(CupertinoIcons.minus_circle_fill), findsNWidgets(2));
    expect(find.byIcon(CupertinoIcons.bars), findsNWidgets(2));
    expect(find.text('تصنيف جديد'), findsNothing);
    expect(find.text('تعديل'), findsNothing);
    expect(find.text('تم'), findsOneWidget);

    await t.tap(find.text('تم'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(CupertinoIcons.minus_circle_fill), findsNothing);
    expect(find.text('تصنيف جديد'), findsOneWidget);
    expect(find.text('تعديل'), findsOneWidget);
  });

  test('501 الترتيب الجديد بيتحفظ في نفس المكان اللي الفئات بتتحفظ فيه',
      () {
    final c = ProviderContainer(
        overrides: [appProvider.overrideWith((_) => AppNotifier(data()))]);
    addTearDown(c.dispose);
    const a = CatDef(name: 'قهوة', icon: '☕');
    const b = CatDef(name: 'سفر', icon: '✈️');
    c.read(appProvider.notifier).reorderCats([b, a]);
    final saved = (c.read(appProvider).rest['cats'] as List)
        .map((e) => (e as Map)['name'])
        .toList();
    expect(saved, ['سفر', 'قهوة']);
  });
}
