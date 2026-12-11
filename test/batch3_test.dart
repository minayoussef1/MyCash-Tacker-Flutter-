import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/profiles.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/settings_screen.dart';
import 'package:mycash/ui/shell.dart';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: const {'tourDone': true},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  testWidgets('all four tabs stay mounted, so switching keeps their state',
      (tester) async {
    tester.view.physicalSize = const Size(393, 800);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(_data())),
        profilesProvider
            .overrideWith((ref) => ProfilesNotifier(ref, Profiles.defaults)),
      ],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.resolve('glass', Brightness.dark),
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar', done: true)),
            child: w!,
          ),
        ),
        home: const Shell(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    // التابات الأربعة موجودين في الشجرة من أول فتح، مش بيتبنوا مع التبديل
    expect(find.byType(HomeScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(ReportsScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(LogScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(SettingsScreen, skipOffstage: false), findsOneWidget);

    // التاب المخفي مش بيترسم
    expect(find.byType(LogScreen), findsNothing);
  });
}
