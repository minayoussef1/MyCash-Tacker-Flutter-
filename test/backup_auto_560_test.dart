// (560) النسخة التلقائية: المفتاح ما يبانش شغّال من غير كلمة سر، والسؤال
// بيجي مرة واحدة (توليد افتراضي / كتابة)، والكلمة بتتحفظ في الـKeystore
// وبتتعرض مرة واحدة بس. وفشل أي محاولة بيتسجل بسبب حقيقي.
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/backup.dart';
import 'package:mycash/core/storage/drive_auto.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/backup_pass_sheet.dart';
import 'package:mycash/ui/drive_backup_screen.dart';
import 'package:mycash/ui/ios_list.dart';

const _ch = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
final Map<String, String> _vault = {};

AppData _data({String freq = 'off'}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, accent: 'red'),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 9000)],
      rest: {'tourDone': true, 'driveAuto': freq},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  fontSize: 14,
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: const DriveBackupScreen(debugEmail: 'mina@example.com', debugFiles: []),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _vault.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, (c) async {
      final a = c.arguments is Map ? Map<String, dynamic>.from(c.arguments as Map) : <String, dynamic>{};
      switch (c.method) {
        case 'read':
          return _vault[a['key']];
        case 'write':
          _vault['${a['key']}'] = '${a['value']}';
          return null;
        case 'delete':
          _vault.remove(a['key']);
          return null;
        case 'readAll':
          return Map<String, String>.from(_vault);
        case 'deleteAll':
          _vault.clear();
          return null;
        case 'containsKey':
          return _vault.containsKey(a['key']);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null);
  });

  test('560 الكلمة المولّدة قوية ومش متكررة', () {
    final a = genBackupPass();
    final b = genBackupPass();
    expect(a.length, 20);
    expect(b, isNot(a));
    expect(RegExp(r'^[a-zA-Z2-9]+$').hasMatch(a), isTrue);
    expect(a.contains('0'), isFalse);
    expect(a.contains('O'), isFalse);
  });

  test('560 مفيش كلمة سر: النسخة ما بتشتغلش والسبب بيتسجل', () async {
    final d = _data(freq: 'daily');
    d.rest['driveCell'] = '1';
    final n = AppNotifier(d);
    final err = await DriveAuto.run(d, n, force: true);
    expect(err, 'pass');
    expect('${n.state.rest['lastBkErr']}', 'pass',
        reason: 'الشاشة بتقرا السبب ده وبتقوله');
    expect('${n.state.rest['lastBkErrAt']}', isNot('0'));
  });

  test('560 الكلمة بتتحفظ في الـKeystore وبتتقري منه', () async {
    expect(await DriveAuto.savedPass(), isNull);
    expect(await DriveAuto.savePass('TestPass1234'), isTrue);
    expect(await DriveAuto.savedPass(), 'TestPass1234');
  });

  test('560 الكلمة مش بتدخل النسخة ولا rest', () async {
    await DriveAuto.savePass('Sup3rSecretPass');
    final d = _data(freq: 'daily');
    final out = await Backup.exportFull(d);
    expect(out.contains('Sup3rSecretPass'), isFalse,
        reason: 'كلمة السر مش في ملف النسخة');
    expect(jsonEncode(d.rest).contains('Sup3rSecretPass'), isFalse,
        reason: 'كلمة السر مش في rest');
  });

  testWidgets('560 المفتاح ما يبانش شغّال من غير كلمة سر', (t) async {
    await t.pumpWidget(_app(_data(freq: 'daily')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    final sw = t.widget<IosSwitch>(find.byType(IosSwitch).first);
    expect(sw.value, isFalse, reason: 'freq=daily بس مفيش كلمة سر = مقفول');
    expect(find.text(_tr().t('dbk_no_pass_stored')), findsOneWidget);
  });

  testWidgets('560 فتح المفتاح بيسأل مرة واحدة: «ولّدها لي» الأول وبالأكسنت',
      (t) async {
    await t.pumpWidget(_app(_data()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(find.byType(IosSwitch).first);
    await t.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.text(_tr().t('dbk_pass_generate')), findsOneWidget);
    expect(find.text(_tr().t('dbk_pass_write')), findsOneWidget);
    expect(find.text(_tr().t('cancel')), findsOneWidget);

    // «ولّدها لي» فوق وبلون الأكسنت
    final gen = t.getTopLeft(find.text(_tr().t('dbk_pass_generate')));
    final write = t.getTopLeft(find.text(_tr().t('dbk_pass_write')));
    expect(gen.dy, lessThan(write.dy));
    final genText = t.widget<Text>(find.text(_tr().t('dbk_pass_generate')));
    expect(genText.style?.color, const Color(0xFFFF3B30),
        reason: 'الأكسنت بتاع مينا مش لون ثابت');
  });

  testWidgets('560 الرجوع من غير اختيار: المفتاح يفضل مقفول والسبب مكتوب',
      (t) async {
    await t.pumpWidget(_app(_data()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(find.byType(IosSwitch).first);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(find.text(_tr().t('cancel')));
    await t.pumpAndSettle(const Duration(milliseconds: 100));

    expect(t.widget<IosSwitch>(find.byType(IosSwitch).first).value, isFalse);
    expect(find.text(_tr().t('dbk_auto_off_no_pass')), findsOneWidget);
    expect(await DriveAuto.savedPass(), isNull);
  });

  testWidgets('560 «ولّدها لي»: بتتعرض مرة واحدة وبتتحفظ', (t) async {
    await t.pumpWidget(_app(_data()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(find.byType(IosSwitch).first);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(find.text(_tr().t('dbk_pass_generate')));
    await t.pumpAndSettle(const Duration(milliseconds: 200));

    expect(find.text(_tr().t('dbk_this_password_is_shown')), findsOneWidget,
        reason: 'شاشة العرض مرة واحدة');
    // شاشة «بتتعرض مرة واحدة» فيها الكلمة نفسها
    final shown = t
        .widgetList<SelectableText>(find.byType(SelectableText))
        .map((w) => w.data ?? '')
        .where((s) => s.length == 20)
        .toList();
    expect(shown.length, 1, reason: 'الكلمة المولّدة بتتعرض كاملة مرة واحدة');
    final pass = shown.first;

    // مفيش حفظ قبل التأكيد
    expect(await DriveAuto.savedPass(), isNull);

    // علّم «حفظتها» وكمّل
    await t.tap(find.byIcon(CupertinoIcons.square).first);
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    await t.tap(find.text(_tr().t('dbk_done_make_the_backup')));
    await t.pumpAndSettle(const Duration(milliseconds: 200));

    expect(await DriveAuto.savedPass(), pass);
    expect(find.text(pass), findsNothing,
        reason: 'بعد ما اتأكد، الكلمة مش معروضة تاني');

    // تفريغ مؤقت التذكيرات اللي setRest بيجدوله (٣ ثواني)
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('560 بمجرد وجود كلمة سر، اليومي بيشتغل من غير أي سؤال',
      (t) async {
    await DriveAuto.savePass('TestPass1234');
    await t.pumpWidget(_app(_data(freq: 'daily')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(t.widget<IosSwitch>(find.byType(IosSwitch).first).value, isTrue,
        reason: 'فيه كلمة سر = المفتاح بيبان شغّال');
    expect(find.text(_tr().t('dbk_pass_generate')), findsNothing,
        reason: 'مفيش سؤال بيتفتح لوحده');
  });

  testWidgets('560 فشل آخر محاولة بيتقال بسببه', (t) async {
    final d = _data(freq: 'daily');
    d.rest['lastBkErr'] = 'offline';
    await t.pumpWidget(_app(d));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(
        find.textContaining(_tr().t('dbk_err_offline')), findsOneWidget,
        reason: 'سطر فشل هادي بالسبب');
  });
}

Tr _tr() => const Tr('ar');
