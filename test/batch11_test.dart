import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/field_dec.dart';

/// (316) زرار المسح ✕ جوه الحقل: بيظهر لما فيه نص بس، وبيفضّي الحقل وبيبلّغ
/// `onChanged` بالقيمة الفاضية عشان أي تحقق يفضل شغال.
AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: const {},
    );

Widget _app(AppData d, Widget child) => ProviderScope(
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
        home: Material(
          color: const Color(0xFFF2F2F7),
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  testWidgets('316 الزرار مش موجود والحقل فاضي', (t) async {
    final c = TextEditingController();
    await t.pumpWidget(_app(
      _data(),
      IosField(controller: c, decoration: const InputDecoration()),
    ));
    await t.pump(const Duration(milliseconds: 30));
    expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsNothing);
  });

  testWidgets('316 الزرار بيظهر مع النص وبيفضّي الحقل', (t) async {
    final c = TextEditingController();
    final calls = <String>[];
    await t.pumpWidget(_app(
      _data(),
      IosField(
        controller: c,
        decoration: const InputDecoration(),
        onChanged: calls.add,
      ),
    ));
    await t.pump(const Duration(milliseconds: 30));
    await t.enterText(find.byType(TextField), 'قهوة');
    await t.pump(const Duration(milliseconds: 30));
    expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsOneWidget);

    await t.tap(find.byIcon(CupertinoIcons.clear_circled_solid));
    await t.pump(const Duration(milliseconds: 30));
    expect(c.text, isEmpty);
    expect(calls.last, '');
    expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsNothing);
  });

  testWidgets('316 showClear:false بيمنع الزرار (حقول المبالغ)', (t) async {
    final c = TextEditingController(text: '١٢٣');
    await t.pumpWidget(_app(
      _data(),
      IosField(
        controller: c,
        decoration: const InputDecoration(suffixText: 'ج.م'),
        showClear: false,
      ),
    ));
    await t.pump(const Duration(milliseconds: 30));
    expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsNothing);
    expect(find.text('ج.م'), findsOneWidget);
  });

  test('316 التسمية جوّه الحقل مش طايرة لفوق', () {
    final a = AppScope(
      pal: Pal.light,
      tr: const Tr('ar'),
      perf: Perf.high,
      acc: const [Color(0xFF007AFF), Color(0xFF0A84FF)],
      child: const SizedBox(),
    );
    final dec = fieldDec(a, 'ملاحظة');
    // (316) التسمية hint مش label: مع labelText كان مادة بيرسمها باهتة جوه
    // الحقل حتى بعد الكتابة.
    expect(dec.labelText, isNull);
    expect(dec.hintText, 'ملاحظة');
    expect(dec.floatingLabelBehavior, isNull);
    // حقل بـhint بس
    final hintOnly = fieldDec(a, '', hint: 'مثال: كارفور');
    expect(hintOnly.labelText, isNull);
    expect(hintOnly.hintText, 'مثال: كارفور');
  });
}
