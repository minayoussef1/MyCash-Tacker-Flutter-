import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_select.dart';

/// (317) حقل الاختيار بشكل iOS: بيبان زي أي حقل، والدوس عليه بيفتح شيت فيه
/// الستة، والمختار عليه علامة صح. اختيار صف = نفس اللي الدروب داون كان بيعمله.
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

const _items = [
  IosSelectItem('w1', 'المحفظة'),
  IosSelectItem('w2', 'البنك'),
  IosSelectItem('w3', 'الكاش'),
];

/// الشيت بيفتح بأنيميشن الراوت (340ms) — بنصبر عليه.
Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 420));
  await t.pump(const Duration(milliseconds: 420));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
  });

  testWidgets('317 الحقل بيعرض المختار والدوس بيفتح الستة', (t) async {
    await t.pumpWidget(_app(
      _data(),
      IosSelectField<String>(
        decoration: const InputDecoration(),
        items: _items,
        current: 'w2',
        onChanged: (_) {},
      ),
    ));
    await t.pump(const Duration(milliseconds: 30));
    expect(find.text('البنك'), findsOneWidget);
    // (529n) السهم بقى سهم اتجاهي (MockChevron) زي صفوف السجل، مش caret
    // لتحت — فبنعدّ رسمة السهم مش أيقونة Cupertino.
    expect(find.byType(SvgPicture), findsWidgets);

    await t.tap(find.text('البنك'));
    await _settle(t);
    expect(find.text('المحفظة'), findsOneWidget);
    expect(find.text('الكاش'), findsOneWidget);
  });

  testWidgets('317 علامة صح على المختار بس', (t) async {
    await t.pumpWidget(_app(
      _data(),
      IosSelectField<String>(
        decoration: const InputDecoration(),
        items: _items,
        current: 'w2',
        onChanged: (_) {},
      ),
    ));
    await t.pump(const Duration(milliseconds: 30));
    await t.tap(find.text('البنك'));
    await _settle(t);
    expect(find.byIcon(CupertinoIcons.checkmark_alt), findsOneWidget);
  });

  testWidgets('317 اختيار صف بيرجّع القيمة وبيقفل الشيت', (t) async {
    final got = <String>[];
    await t.pumpWidget(_app(
      _data(),
      IosSelectField<String>(
        decoration: const InputDecoration(),
        items: _items,
        current: 'w1',
        onChanged: got.add,
      ),
    ));
    await t.pump(const Duration(milliseconds: 30));
    await t.tap(find.text('المحفظة'));
    await _settle(t);
    await t.tap(find.text('الكاش'));
    await _settle(t);
    expect(got, ['w3']);
    // الشيت قفل: أسماء الستة مش ظاهرة تاني (الحقل بيعرض المختار القديم).
    expect(find.text('الكاش'), findsNothing);
  });

  testWidgets('317 من غير صندوق (فلاتر السجل) وبديل لما القيمة مش في الستة',
      (t) async {
    await t.pumpWidget(_app(
      _data(),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IosSelectField<String>(
            items: _items,
            current: 'w2',
            onChanged: (_) {},
          ),
          IosSelectField<String>(
            items: _items,
            current: 'gone',
            placeholder: 'الكل',
            onChanged: (_) {},
          ),
        ],
      ),
    ));
    await t.pump(const Duration(milliseconds: 30));
    expect(find.text('البنك'), findsOneWidget);
    // القيمة مش موجودة في الستة: بيقع على الـplaceholder بدل ما يرمي.
    expect(find.text('الكل'), findsOneWidget);
    expect(t.getSize(find.byType(IosSelectField<String>).first).height, 44);

    await t.tap(find.text('البنك'));
    await _settle(t);
    expect(find.text('المحفظة'), findsOneWidget);
  });
}
