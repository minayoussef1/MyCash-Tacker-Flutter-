// (498) عقد شاشة النسخ الاحتياطي بعد إعادة البناء على قالب iCloud Backup.
//   flutter test test/backup498_test.dart
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/drive_auto.dart';
import 'package:mycash/core/storage/drive_sync.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/drive_backup_screen.dart';
import 'package:mycash/ui/ios_list.dart';

AppData _data({String auto = 'daily', String cell = '1'}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
      rest: {'tourDone': true, 'driveAuto': auto, 'driveCell': cell},
    );

Widget _app(AppData d) => ProviderScope(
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
          builder: (c, w) => Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: accentPair(d.settings),
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                    fontFamily: 'PingAR',
                    color: Color(0xFF000000),
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
          initialRoute: '/backup',
          onGenerateRoute: (st) => MaterialPageRoute<void>(
            builder: (_) => st.name == '/'
                ? const Scaffold()
                : DriveBackupScreen(
            debugEmail: 'mena.maximos2025@gmail.com',
            debugFiles: [
              DriveFile('f1', 'a.enc.json', DateTime.now().toIso8601String(), 50176),
              DriveFile('f2', 'b.enc.json',
                  DateTime.now().subtract(const Duration(days: 1)).toIso8601String(), 49152),
            ],
          ),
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
  });

  setUp(() => digitStyle = 'arabic');

  testWidgets('498 العنوان الكبير في سطر والشيفرون في سطر فوقه', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 400));
    // العنوان الكبير «النسخ الاحتياطي» جوه المحتوى، والشيفرون فوقه بسطر.
    final title = t.getRect(find.byKey(const ValueKey('nav-large-title')));
    final back = t.getRect(find.byType(IosBackButton));
    expect(title.top, greaterThanOrEqualTo(59.0)); // تحت الـstatus bar
    expect(back.bottom, lessThanOrEqualTo(title.top)); // مش على نفس السطر
  });

  testWidgets('498 بلوك الحالة: سحابة ٤٤، آخر نسخة، وفعل أزرق في النص', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 400));
    final cloud = t.widget<Icon>(find.byIcon(CupertinoIcons.cloud));
    expect(cloud.size, 44);
    expect(find.text(const Tr('ar').t('dbk_last_backup')), findsOneWidget);
    // السطر التحتاني فيه الحجم بالوحدة العربية، مش «KB 49».
    expect(find.textContaining('ك.ب'), findsWidgets);
    expect(find.textContaining('KB'), findsNothing);
    expect(find.text(const Tr('ar').t('dbk_back_up_now')), findsOneWidget);
    // مكان النسخة والحساب قيمهم عربية/بريد من غير شيفرون.
    expect(find.text('جوجل درايف'), findsWidgets);
    expect(find.text('mena.maximos2025@gmail.com'), findsOneWidget);
  });

  testWidgets('498 صفوف النسخ السابقة سطرين: اسم النسخة فوق والحجم تحته', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('نسخة '), findsAtLeastNWidgets(2));
    expect(find.textContaining('ك.ب · جوجل درايف'), findsNWidgets(2));
    // مفيش سطر واحد فيه تاريخ وحجم مفصولين بنقطة.
    expect(find.textContaining('· جوجل درايف · '), findsNothing);
  });

  testWidgets('498 المفاتيح مربوطة بنفس مفتاح المحرّك', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    // النسخ التلقائي مقفول وبيانات الموبايل مقفولة.
    final d = _data(auto: 'off', cell: '0');
    await t.pumpWidget(_app(d));
    await t.pump(const Duration(milliseconds: 400));
    expect(DriveAuto.freq(d), 'off');
    expect(DriveAuto.cellOk(d), isFalse);
    final sw = t.widgetList<IosSwitch>(find.byType(IosSwitch)).toList();
    // أول مفتاح = النسخ السحابي (من freq)، تالت مفتاح = بيانات الموبايل (من cellOk).
    expect(sw.length, 2);
    expect(sw[0].value, isFalse);
    expect(sw[1].value, isFalse);
  });
}
