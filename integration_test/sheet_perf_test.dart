import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/cat_picker.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/sheet_blur.dart';
import 'package:mycash/ui/stack_menu.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('profile category sheet and its backdrop', (tester) async {
    // Synthetic data only. Same background and real picker/route in both modes.
    final data = AppData(
      rest: const {'tourDone': true},
      settings: const Settings(lang: 'ar', done: true),
      wallets: const [Wallet(id: 'bench-cash', name: 'كاش', open: 1000)],
      tx: [
        Tx(
            id: 'bench-salary',
            type: 'income',
            cat: 'مرتب',
            amt: 500,
            note: '',
            date: '2026-12-01',
            t: 600,
            w: 'bench-cash'),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((_) => AppNotifier(data))],
      child: MaterialApp(
        builder: (_, child) => AppScope(
          pal: Pal.light,
          tr: const Tr('ar'),
          perf: Perf.high,
          acc: const [Color(0xFF4F7CFF), Colors.indigo],
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: ValueListenableBuilder<int>(
              valueListenable: sheetDepth,
              builder: (_, depth, contents) => AnimatedScale(
                scale: depth > 0 ? kSheetDepthScale : 1,
                duration: kSheetMotion,
                curve: Curves.easeOut,
                child: contents,
              ),
              child: RepaintBoundary(key: sheetCaptureKey, child: child!),
            ),
          ),
        ),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: HomeScreen(onGo: (_) {}),
            floatingActionButton: Builder(
                builder: (context) => FloatingActionButton(
                      key: const ValueKey('perf-open'),
                      onPressed: () => showAppSheet(
                          context,
                          CatPickerSheet(
                            current: 'مرتب',
                            income: true,
                            onPick: (_) => Navigator.of(context).pop(),
                          )),
                      child: const Icon(Icons.category),
                    )),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    const warmup = 3;
    const measured = 15;
    final enteredMs = <double>[];
    final open = find.byKey(const ValueKey('perf-open'));
    final sheet = find.byType(SheetBlurLayer);
    Future<void> iteration({required bool record}) async {
      final timer = Stopwatch()..start();
      await tester.tap(open);
      for (;;) {
        await tester.pump();
        if (sheet.evaluate().isNotEmpty) {
          final layer = tester.widget<SheetBlurLayer>(sheet);
          if (kSheetLiveBlur
              ? layer.animation.value > 0
              : layer.snapshot?.image != null) {
            break;
          }
        }
        expect(timer.elapsed, lessThan(const Duration(seconds: 3)),
            reason:
                'The requested backdrop must render, not silently fall back');
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
      if (record) enteredMs.add(timer.elapsedMicroseconds / 1000);
      await tester.pumpAndSettle();
      expect(find.byType(CatPickerSheet), findsOneWidget);
      final surface = find
          .ancestor(
              of: find.byType(CatPickerSheet),
              matching: find.byType(GlassSheetSurface))
          .first;
      final initial = tester.getRect(surface);
      final handle = Offset(initial.center.dx, initial.top + 10);
      final drag = await tester.startGesture(handle);
      for (var step = 0; step < 12; step++) {
        await drag.moveBy(Offset(0, -initial.height * .70 / 12));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getSize(surface).height, greaterThan(initial.height));
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(sheetDepth.value, 0);
    }

    for (var i = 0; i < warmup; i++) {
      await iteration(record: false);
    }
    await binding.watchPerformance(() async {
      for (var i = 0; i < measured; i++) {
        await iteration(record: true);
      }
    }, reportKey: 'sheet_frame_timings');
    binding.reportData!.addAll({
      'mode': kSheetLiveBlur ? 'live' : 'snapshot',
      'warmup_cycles': warmup,
      'measured_cycles': measured,
      'tap_to_backdrop_observed_ms': enteredMs,
      'device_pixel_ratio': tester.view.devicePixelRatio,
      'display_refresh_hz': tester.view.display.refreshRate,
    });
  });
}
