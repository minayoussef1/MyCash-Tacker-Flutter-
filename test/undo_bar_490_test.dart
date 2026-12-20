// (490) شريط التراجع: الخط الأصفر اللي كان تحت النصين مصدره ستايل خطأ
// الفريمورك (أحمر ٤٨ monospace + underline أصفر double) اللي بيورثه أي نص
// بره Material. الجذر بقى يعرّف ستايل كامل، والشريط نفسه بيقول decoration:
// none صراحة. والملف ده بيقيس الاتنين + شكل الشريط الجديد.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/kit.dart';
import 'package:mycash/ui/status_bar.dart';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: const {'tourDone': true},
    );

/// نفس ستايل خطأ الفريمورك اللي النص بره Material بيورثه.
const _errorStyle = TextStyle(
  color: Color(0xD0FF0000),
  fontFamily: 'monospace',
  fontSize: 48,
  fontWeight: FontWeight.w900,
  decoration: TextDecoration.underline,
  decorationColor: Color(0xFFFFFF00),
  decorationStyle: TextDecorationStyle.double,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  test('490 جذر الشجرة بيعرّف الستايل كامل، مش merge بلون بس', () {
    final s = File('lib/main.dart').readAsStringSync();
    expect(s.contains('DefaultTextStyle.merge('), isFalse,
        reason: 'merge بلون بس بيسيب decoration اللي فوقه');
    final i = s.indexOf('DefaultTextStyle(');
    expect(i, greaterThan(-1));
    final block = s.substring(i, i + 700);
    expect(block.contains('decoration: TextDecoration.none'), isTrue);
    expect(block.contains('fontFamily: family'), isTrue);
  });

  testWidgets('490 الشريط: ٤٤، من غير ظل، والنص مش وارث أي تحديد',
      (t) async {
    undoEntry.value = const UndoEntry(UndoKind.tx, null, 0, 'undo_tx');
    addTearDown(() => undoEntry.value = null);
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    final d = _data();
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            // الستايل اللي كان بيتسرّب: تحته خط أصفر مزدوج
            child: DefaultTextStyle(style: _errorStyle, child: child!),
          ),
        ),
        home: StatusOverlays(child: Container(color: const Color(0xFFF2F2F7))),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));

    final label = find.text(const Tr('ar').t('undo_tx'));
    final action = find.text(const Tr('ar').t('undo_action'));
    expect(label, findsOneWidget);
    expect(action, findsOneWidget);

    // النص الفعلي اللي بيترسم: من غير أي تحديد، رغم إن اللي فوقه فيه تحديد
    for (final f in [label, action]) {
      final p = t.renderObject<RenderParagraph>(f);
      expect(p.text.style?.decoration, TextDecoration.none,
          reason: 'النص ورث خط التحديد');
    }
    // (490) «تراجع» نص بلون الأكسنت من غير كبسولة جوّه، والنص التاني بلون
    // p.text (مش أبيض ثابت): المادة هي اللي بتحدد اللون في الفاتح والغامق.
    final actionText = t.widget<Text>(action);
    // (490) «تراجع» أخضر في الفاتح وأزرق في الغامق
    expect(actionText.style?.color, hexColor(kAccents['green']![0]));
    expect(t.widget<Text>(label).style?.color, Colors.white);

    // الكبسولة: ٤٤، من غير ظل
    final box = t.widget<Container>(find.descendant(
        of: find.byType(ClipRRect), matching: find.byType(Container)));
    final dec = box.decoration as BoxDecoration;
    expect(dec.boxShadow ?? const <BoxShadow>[], isEmpty,
        reason: 'آبل بتستخدم بلور مش ظل');
    final rect = t.getRect(find.byType(ClipRRect));
    expect(rect.height, closeTo(44, .5));

    // ١٦ من الجناب، و١٦ فوق الدوك
    final ctx = t.element(find.byType(StatusOverlays));
    final gap = dockBottomPad(ctx) + 16;
    expect(rect.left, greaterThanOrEqualTo(16 - .5));
    expect(rect.right, lessThanOrEqualTo(393 - 16 + .5));
    expect(rect.bottom, closeTo(852 - gap, 1.0),
        reason: 'الشريط لازم يقف ١٦ فوق الدوك');
  });
}
