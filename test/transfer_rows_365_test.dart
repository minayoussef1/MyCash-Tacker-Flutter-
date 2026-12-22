import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/app_icons.dart';
import 'package:mycash/ui/backup_screen.dart';
import 'package:mycash/ui/ios_list.dart';

/// (365) شاشة النقل بين الأجهزة: صفوف iOS مجمّعة، مش أزرار عريضة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('365 النقل صفوف مجمّعة بأسهم مش شريط أزرق', (t) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 1600);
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
        home: const TransferScreen(),
      ),
    ));
    await t.pump(const Duration(milliseconds: 400));

    final tr = const Tr('ar');
    // تلات صفوف جوه جروب واحد
    expect(find.byType(IosGroup), findsOneWidget);
    expect(find.byType(IosRow), findsNWidgets(3));
    for (final k in ['bk_copy', 'bk_restore_text', 'bk_xlsx']) {
      expect(find.text(tr.t(k)), findsOneWidget, reason: k);
    }
    // كل صف ليه سهم، ومفيش زر عريض بارتفاع ٥٢
    expect(find.byType(MockChevron), findsNWidgets(3));
    final wide = t
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.constraints?.maxHeight == 52)
        .length;
    expect(wide, 0, reason: 'مفيش بلوك بارتفاع 52');
  });
}
