// (529n) العنوان الكبير في البار بيلف على سطرين زي آبل، مش بيتقص بنقط.
// الارتفاع (52 لسطر، 93 لسطرين) بيتقاس قبل الرسم في السلايفر.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_nav_bar.dart';

Future<double> _heightOf(WidgetTester t, String title) async {
  await t.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: AppScope(
        pal: Pal.light,
        tr: const Tr('ar'),
        perf: Perf.high,
        acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar')),
        child: CustomScrollView(slivers: [IosNavBar(title: title)]),
      ),
    ),
  ));
  final d = t
      .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
      .delegate;
  return d.maxExtent - d.minExtent;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('529n عنوان قصير: سطر واحد وارتفاع 52', (t) async {
    t.view.physicalSize = const Size(393, 800) * 3.0;
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    expect(await _heightOf(t, 'النسخ'), closeTo(52, .01));
  });

  testWidgets('529n عنوان طويل: بيلف سطرين والارتفاع بيكبر', (t) async {
    t.view.physicalSize = const Size(393, 800) * 3.0;
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final h = await _heightOf(
        t, 'استيراد البيانات من تطبيق تاني مش من النسخة القديمة');
    expect(h, closeTo(93, .01));
    final txt = t.widget<Text>(find.byKey(const ValueKey('nav-large-title')));
    expect(txt.maxLines, 2);
  });
}
