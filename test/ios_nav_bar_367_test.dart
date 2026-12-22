import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_nav_bar.dart';
import 'package:mycash/ui/settings_screen.dart';

/// (370) قصّ شريط البار من فوق: الجولدن بيتشهد على المحتوى بس، مش على شكل
/// البار. السبب إن البار على الجهاز سطح شبه شفاف فوق بلور، والهارنس مش
/// بيرندر الـBackdropFilter خالص — فجولدن للبار بيحفظ شكل مش هو اللي بيتبعت.
/// الشريط اللي بيتقص = الحافة العلوية (٥٩) + الصف الصغير (٤٤) + العنوان
/// الكبير (٥٢) = ١٥٥. (529n) العنوان الكبير بقى بيلف سطرين زي آبل، وعنوان
/// «التنبيهات والبيانات» في هارنس التِست (خط النظام، مش كايرو) بياخد سطرين،
/// فالارتفاع بقى ١٩٦.
class _BarFree extends StatelessWidget {
  final Widget child;
  static const double band = 59 + 44 + 93;
  const _BarFree({required this.child});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    // Align بيفكّ القيود الجامدة بتاعة الراوت، وإلا الـSizedBox بيتمدد للشاشة.
    return Align(
      alignment: Alignment.topCenter,
      child: RepaintBoundary(
        key: const ValueKey('bar-free'),
        child: SizedBox(
          height: h - band,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: h,
              maxHeight: h,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// (367) ناف بار iOS: عنوان كبير واقف، صف صغير مثبّت مع الطي، والمحتوى
/// بيمر تحت البار.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpScreen(WidgetTester t, {double height = 1556}) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = Size(786, height);
    t.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    final d = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: {'tourDone': true},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF306B60), Color(0xFF25574E)],
            child: w!,
          ),
        ),
        home: const _BarFree(child: NotifDataScreen()),
      ),
    ));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
  }

  double opacityOf(WidgetTester t, String key) => t
      .widget<Opacity>(find
          .ancestor(of: find.byKey(ValueKey(key)), matching: find.byType(Opacity))
          .first)
      .opacity;

  testWidgets('367 واقف: العنوان الكبير ظاهر والصغير مخفي', (t) async {
    await pumpScreen(t);
    expect(find.byType(IosNavBar), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-large-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-compact-title')), findsOneWidget);
    expect(opacityOf(t, 'nav-large-title'), 1.0);
    expect(opacityOf(t, 'nav-compact-title'), 0.0);
  });

  testWidgets('367 مع السكرول: الكبير بيختفي والصغير بيظهر', (t) async {
    await pumpScreen(t, height: 900);
    // الشريط اللي فوق مقصوص، فالسحب لازم يقع جوه الجزء الظاهر (٤٥٠ - ١٥٥).
    await t.dragFrom(const Offset(196, 150), const Offset(0, -260));
    await t.pump();
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.pumpAndSettle();
    expect(opacityOf(t, 'nav-large-title'), lessThan(.05));
    expect(opacityOf(t, 'nav-compact-title'), greaterThan(.95));
  });

  testWidgets('367 ارتفاع البار: 44 فوق الـsafe area بالظبط', (t) async {
    await pumpScreen(t);
    final top = t.view.viewPadding.top / t.view.devicePixelRatio;
    final hdr = t
        .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
        .delegate;
    print('NAVBAR safeTop=$top min=${hdr.minExtent} max=${hdr.maxExtent} '
        'compactBar=44 largeTitle=${IosNavBar.largeTitleHeight}');
    expect(hdr.minExtent, closeTo(top + 44, .01));
    // (529n) العنوان الكبير بيلف سطرين لما يحتاج، فالارتفاع 52 (سطر) أو
    // 93 (سطرين) — بيتقاس بالخط الفعلي وقت الرسم، مش رقم ثابت.
    final big = hdr.maxExtent - hdr.minExtent;
    expect(big == 52 || big == 93, isTrue,
        reason: 'العنوان الكبير لازم يكون سطر (52) أو سطرين (93)، طلع $big');
  });

  // (402) جولدن واحد بس. كان فيه اتنين، «واقف» و«مع السكرول»، وطلعوا متطابقين
  // بايت ببايت على كل ارتفاع: المنطقة اللي بيتصورها الجولدن هي المحتوى تحت
  // البار (البار نفسه مقصوص عمدًا لأنه مش بيترندر في الهارنس)، والمحتوى
  // ما بيتغيّرش لما البار يطوي. فالتاني كان ديكور بيدّعي إنه بيحرس حاجة.
  // اللي بيحرس الطيّ فعلًا هو تست الأوباسيتي فوق (nav-large-title /
  // nav-compact-title)، وده اللي بيتشغّل على ارتفاع ٩٠٠.
  testWidgets('367 golden: المحتوى تحت البار (من غير شريط البار)', (t) async {
    await pumpScreen(t);
    await expectLater(find.byKey(const ValueKey('bar-free')),
        matchesGoldenFile('goldens/notif_367_rest.png'));
  });
}
