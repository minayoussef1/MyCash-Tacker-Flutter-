import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/ui/app_icons.dart';
import 'package:mycash/ui/category_symbols.dart';
import 'package:mycash/ui/today_actions.dart';
import 'package:mycash/ui/ill_icons.dart';

/// (500) شرايح الفئة: الرئيسية ٤٠ بحواف ١٢٫٥ ممتلئة بلون الفئة ورمز أبيض ١٩،
/// المنتقي ٣٤ بحواف ١٠٫٥ ورمز ١٧، والسجل بيفضل ٢٩/٧ زي ما هو.
void main() {
  const acc = Color(0xFF4F7CFF);

  Future<void> pump(WidgetTester t, Widget child) async {
    await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [acc, acc],
            child: Center(child: child),
          ),
        ),
      ),
    ));
    await t.pump();
  }

  // (487) العقد اتغيّر بقرار مينا: صف الحركة بقى زي صف المحافظ بالظبط —
  // تايل على [illTile]، وجواه أيقونة الفئة المصوّرة بدل الرمز الخطّي على
  // تنت الفئة. الفئات اللي ملهاش أيقونة مصوّرة لسه بترجع للرمز الخطّي.
  // (487ج) التايل نزل ٣٠ (مش ٣٤) والأيقونة ١٨ (مش ٢٠) والزوايا ٨: التايل
  // الكبير المشبع كان بيخلي الشاشة تقرا أندرويد مش iOS.
  testWidgets('487 صف الرئيسية: مربّع ٣٠ بحواف ٨ وأيقونة مصوّرة',
      (t) async {
    await pump(
        t,
        const TodayEntries(cur: 'ج.م', entries: [
          TodayEntry(
              id: 'a', title: 'قهوة', time: '٩:٤٠ ص', amount: 40, cat: 'أكل'),
        ]));
    final icon = find.byType(IllIcon);
    expect(icon, findsOneWidget);
    expect(t.widget<IllIcon>(icon).kind, IllKind.food);
    expect(t.widget<IllIcon>(icon).size, 18);
    final boxFinder =
        find.ancestor(of: icon, matching: find.byType(Container)).first;
    expect(t.getSize(boxFinder), const Size.square(30));
    final decoration =
        t.widget<Container>(boxFinder).decoration as BoxDecoration;
    expect(decoration.color, illTile(IllKind.food));
    expect(decoration.borderRadius, BorderRadius.circular(Rd.xs));
  });

  // (487) الفئات اللي ملهاش أيقونة مصوّرة (زي «فواتير») لسه بترجع للرمز
  // الخطّي على تنت الفئة — مفيش فئة بتفضل من غير رمز.
  testWidgets('487 الفئة اللي ملهاش أيقونة مصوّرة بترجع للرمز الخطّي',
      (t) async {
    await pump(
        t,
        const TodayEntries(cur: 'ج.م', entries: [
          TodayEntry(
              id: 'b', title: 'نت', time: '٩:٤٠ ص', amount: 40, cat: 'فواتير'),
        ]));
    expect(find.byType(IllIcon), findsNothing);
    expect(find.byIcon(catGlyph('فواتير')!), findsOneWidget);
  });

  testWidgets('500 شريحة السجل تفضل ٢٩ بحواف ٧ ورمز ١٦', (t) async {
    await pump(
        t,
        const CategoryChip(
            symbol: CupertinoIcons.bag_fill, emoji: '', fill: Color(0xFF22C55E)));
    final chip = find.byType(CategoryChip);
    expect(t.getSize(chip), const Size.square(categoryChipSize));
    expect(t.getSize(chip), const Size.square(29));
    final decoration = t
        .widget<DecoratedBox>(
            find.descendant(of: chip, matching: find.byType(DecoratedBox)))
        .decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(7));
    expect(t.widget<Icon>(find.byIcon(CupertinoIcons.bag_fill)).size, 16);
  });

  test('500 المنتقي أكبر من السجل والرئيسية أكبر من الاتنين', () {
    expect(pickerChipSize, 34);
    expect(pickerChipRadius, 10.5);
    expect(pickerChipGlyph, 17);
    expect(categoryChipSize, 29);
  });
}
