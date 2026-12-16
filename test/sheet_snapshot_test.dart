import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/sheet_blur.dart';
import 'package:mycash/ui/stack_menu.dart';

void main() {
  testWidgets('snapshot uses real DPR and captures nonempty blurred pixels',
      (tester) async {
    tester.view.devicePixelRatio = 2.5;
    tester.view.physicalSize = const Size(250, 200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
      key: sheetCaptureKey,
      child: const Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: ColoredBox(color: Color(0xFFFF0000))),
            Expanded(child: ColoredBox(color: Color(0xFF0000FF))),
          ]),
    ));
    final snapshot = SheetSnapshot();
    addTearDown(snapshot.dispose);
    await tester.runAsync(() async {
      await snapshot.grab(2);
      final image = snapshot.image!;
      expect((image.width, image.height), (250, 200));
      final data =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final middle = (100 * 250 + 124) * 4;
      expect(data.getUint8(3), 255, reason: 'Top left is opaque');
      expect(data.getUint8(middle + 3), 255);
      expect(data.getUint8(middle), inInclusiveRange(20, 235));
      expect(data.getUint8(middle + 2), inInclusiveRange(20, 235));
      snapshot.dispose();
      expect(image.debugDisposed, isTrue);
      expect(snapshot.image, isNull);
    });
  });

  testWidgets('closing during capture does not keep a pending image',
      (tester) async {
    await tester.pumpWidget(RepaintBoundary(
      key: sheetCaptureKey,
      child: const ColoredBox(color: Colors.red),
    ));
    await tester.runAsync(() async {
      final snapshot = SheetSnapshot();
      final capture = snapshot.grab(2);
      snapshot.dispose();
      await capture;
      expect(snapshot.image, isNull);
    });
  });

  // (359) الشيت مبقى بيعمل بلور للصفحة اللي وراه (iOS 26 بيعتّم بس)، فالراوت
  // مبقاش بيركّب SheetBlurLayer أصلاً — التيست بيتأكد من ده ومن التعتيم.
  testWidgets('359 the route dims without a backdrop blur layer',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => AppScope(
        pal: Pal.light,
        tr: const Tr('en'),
        perf: Perf.high,
        acc: const [Colors.blue, Colors.indigo],
        child: RepaintBoundary(key: sheetCaptureKey, child: child!),
      ),
      home: Scaffold(body: Builder(builder: (context) {
        return TextButton(
          onPressed: () => showAppSheet(context, const SizedBox.shrink()),
          child: const Text('Open'),
        );
      })),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(SheetBlurLayer), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
  });
}
