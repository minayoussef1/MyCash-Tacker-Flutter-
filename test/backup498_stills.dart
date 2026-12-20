// (498) ستِلات شاشة النسخ الاحتياطي بعد إعادة البناء بأسلوب iCloud Backup.
//   flutter test test/backup498_stills.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/drive_sync.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/drive_backup_screen.dart';
import 'shot.dart';

/// آخر نسخة «النهاردة ٥:٠٦ م» عشان السطر يبان زي ما آبل بتكتبه.
String _yesterday1704() {
  final n = DateTime.now().subtract(const Duration(days: 1));
  return DateTime(n.year, n.month, n.day, 17, 4).toIso8601String();
}

String _today1706() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, 17, 6).toIso8601String();
}

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
      rest: {
        'tourDone': true,
        'driveAuto': 'daily',
        'driveCell': '1',
        'lastAutoBk': _today1706(),
      },
    );

List<DriveFile> _files() => const [
      DriveFile('f1', 'mycash-auto-1.enc.json', '2026-12-17T17:06:00', 50176),
      DriveFile('f2', 'mycash-auto-2.enc.json', '2026-12-16T17:04:00', 49152),
    ];

Widget _app(AppData d, Pal pal) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MediaQuery(
        data: const MediaQueryData(
          size: Size(393, 852),
          padding: EdgeInsets.only(top: 59, bottom: 34),
          devicePixelRatio: 1.0,
        ),
        child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        debugShowCheckedModeBanner: false,
        color: pal.page,
        // أزرار Cupertino بتاخد خطها من CupertinoTheme مش من MaterialApp؛
        // في التِست لازم نوجّهه للخط المحمّل وإلا الحروف تطلع مربعات.
        builder: (c, w) => CupertinoTheme(
          data: const CupertinoThemeData(
            textTheme: CupertinoTextThemeData(textStyle: TextStyle(fontFamily: 'PingAR')),
          ),
          child: Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: pal,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: ColoredBox(
              color: pal.page,
              child: DefaultTextStyle.merge(
                style: TextStyle(
                    fontFamily: 'PingAR',
                    color: pal.text,
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
          ),
        ),
        home: DriveBackupScreen(
          debugEmail: 'mena.maximos2025@gmail.com',
          debugFiles: [
            DriveFile('f1', 'mycash-auto-1.enc.json', _today1706(), 50176),
            DriveFile('f2', 'mycash-auto-2.enc.json', _yesterday1704(), 49152),
          ],
        ),
      ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
    final ic = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/CupertinoIcons.ttf').readAsBytesSync())));
    await ic.load();
    final mi = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
    await mi.load();
  });

  Future<void> shoot(WidgetTester t, GlobalKey key, String file) async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('BK498|$file|${b.size.width}x${b.size.height}');
  }

  for (final entry in [('light', Pal.light), ('dark', Pal.dark)]) {
    testWidgets('498 شاشة النسخ ${entry.$1}', (t) async {
      digitStyle = 'arabic';
      t.view.physicalSize = const Size(393, 852);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'), (call) async => null);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
          key: key, child: Container(color: entry.$2.page, child: _app(_data(), entry.$2))));
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      await shoot(t, key, 'backup_498_${entry.$1}.png');
      // اسكرول لآخر الشاشة: يثبت إن مفيش نص مقصوص من تحت.
      await t.dragFrom(const Offset(196, 700), const Offset(0, -420));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      await shoot(t, key, 'backup_498_${entry.$1}_bottom.png');
    });
  }
}
