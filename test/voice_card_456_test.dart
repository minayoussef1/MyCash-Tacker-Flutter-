// (456) كارت الصوت: المايك بيفتح كارت صغير على الرئيسية، والصفوف مرقّمة،
// والحفظ بيمشي على نفس شرط voiceItemSaves.
//   flutter test test/voice_card_456_test.dart
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/voice_batch.dart';
import 'package:mycash/core/logic/voice_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/voice_card.dart';
import 'package:mycash/ui/voice_composer.dart';

class _FakeEngine implements VoiceEngine {
  @override
  Future<bool> init(
          {required void Function(String code) onError,
          required void Function(String status) onStatus}) async =>
      true;
  @override
  Future<void> listen(
      {required void Function(String text, bool isFinal) onResult,
      required void Function(double level) onLevel,
      required String localeId}) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

AppData _data() => const AppData(
      settings: Settings(lang: 'ar', weekStart: 1),
      wallets: [Wallet(id: 'w1', name: 'كاش', open: 5000)],
      rest: {'lastW': 'w1'},
      tx: [],
    );

Widget _app(Widget child) {
  final data = _data();
  return ProviderScope(
    overrides: [appProvider.overrideWith((_) => AppNotifier(data))],
    child: MaterialApp(
      builder: (_, c) => AppScope(
          pal: Pal.light,
          acc: accentPair(data.settings),
          tr: const Tr('ar'),
          perf: Perf.high,
          child: c!),
      home: Scaffold(body: child),
    ),
  );
}

class _One implements VoiceEngine {
  @override
  Future<bool> init(
          {required void Function(String code) onError,
          required void Function(String status) onStatus}) async =>
      true;
  bool _sent = false;
  @override
  Future<void> listen(
      {required void Function(String text, bool isFinal) onResult,
      required void Function(double level) onLevel,
      required String localeId}) async {
    if (!_sent) {
      _sent = true;
      onResult('سلفت عمر صاحبي 1000 جنيه', true);
    }
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

/// مابيقولش حاجة: كارت فاضي.
class _Silent extends _One {
  @override
  Future<void> listen(
      {required void Function(String text, bool isFinal) onResult,
      required void Function(double level) onLevel,
      required String localeId}) async {}
}

/// ست عمليات: أقصى من سقف الكارت.
class _Six extends _One {
  @override
  Future<void> listen(
      {required void Function(String text, bool isFinal) onResult,
      required void Function(double level) onLevel,
      required String localeId}) async {
    if (_sent) return;
    _sent = true;
    onResult(
        'اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه ومسلفه عماد صاحبي '
        '500 جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب ودفعت 150 جنيه '
        'مواصلات',
        true);
  }
}

void main() {
  testWidgets('456 الكارت بيرسم جوه شيت صغير مش شاشة إضافة', (t) async {
    await t.pumpWidget(_app(VoiceCard(engine: _FakeEngine())));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-card')), findsOneWidget);
    // (458) زر قفل واحد بس في الكارت، والمايك ظاهر في الهيدر.
    expect(find.byKey(const ValueKey('voice-card-close')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-card-mic')), findsOneWidget);
    // (462) الحد العلوي بقى العدد مش العنوان — والعدد هو مفتاح تبديل الترتيب.
    expect(find.byKey(const ValueKey('voice-card-variant')), findsOneWidget);
    expect(find.text(const Tr('ar').t('voice_title')), findsNothing);
    // (463) الحفظ في صف المايك في التلاتة، مش فوق.
    expect(find.byKey(const ValueKey('voice-card-save')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (459) الإلغاء بيسأل: «إلغاء الحفظ» + تأكيد، و«كمّل» بيسيب الكارت.
  testWidgets('459 الإلغاء بيسأل قبل ما يرمي المسودة', (t) async {
    await t.pumpWidget(_app(VoiceCard(engine: _One())));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('سلفة'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('voice-card-close')));
    await t.pumpAndSettle();
    final tr = const Tr('ar');
    expect(find.text(tr.t('voice_discard_t')), findsOneWidget);
    await t.tap(find.text(tr.t('add_stay')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('voice-card')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (460) الضغطة المطوّلة على العدد بتقلب الترتيب ١→٢→٣.
  // (463) الحفظ بقى في صف المايك في التلاتة، فالفرق بينهم في الحد العلوي بس.
  testWidgets('460 ضغطة مطوّلة على العدد بتقلب الترتيب', (t) async {
    await t.pumpWidget(_app(VoiceCard(engine: _One())));
    await t.pump(const Duration(milliseconds: 300));
    final tr = const Tr('ar');
    // ١: «إلغاء» نص هادي، من غير أيقونة ✕.
    expect(find.text(tr.t('cancel')), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.xmark), findsNothing);
    expect(find.byKey(const ValueKey('voice-card-save')), findsOneWidget);
    await t.longPress(find.byKey(const ValueKey('voice-card-variant')));
    await t.pumpAndSettle();
    // ٢: أيقونة ✕ صغيرة، من غير نص «إلغاء».
    expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
    expect(find.text(tr.t('cancel')), findsNothing);
    expect(find.byKey(const ValueKey('voice-card-save')), findsOneWidget);
    await t.longPress(find.byKey(const ValueKey('voice-card-variant')));
    await t.pumpAndSettle();
    // ٣: نفس هيدر ١ (نص «إلغاء» صغير)، والفرق في الصفوف: مجموعة inset.
    // (465) الشريط العريض اتشال.
    expect(find.text(tr.t('cancel')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-card-top-bar')), findsNothing);
    expect(find.byKey(const ValueKey('voice-card-group')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-card-save')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (463) مفيش عمليات = مفيش حاجة تتحفظ: الزرار مقفول، مش أكسنت حي.
  testWidgets('463 الحفظ مقفول على كارت فاضي', (t) async {
    await t.pumpWidget(_app(VoiceCard(engine: _Silent())));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    final save = t.widget<PressDim>(
        find.byKey(const ValueKey('voice-card-save')));
    expect(save.onTap, isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (463) وفيه عمليات = الزرار شغال.
  testWidgets('463 الحفظ شغال لما فيه عملية', (t) async {
    await t.pumpWidget(_app(VoiceCard(engine: _One())));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    final live = t.widget<PressDim>(
        find.byKey(const ValueKey('voice-card-save')));
    expect(live.onTap, isNotNull);
    // (464) عملية واحدة = مفيش سكرول = مفيش تدرّج فوق الصف.
    expect(find.byKey(const ValueKey('voice-card-edge')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (463) بعد خمس عمليات الكارت بيسقّف والقايمة بتسكرول جوه، مش يكبر لفوق.
  testWidgets('463 سقف الكارت: القايمة بتسكرول والمايك ثابت', (t) async {
    await t.pumpWidget(_app(VoiceCard(engine: _Six())));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    final rows = find.byKey(const ValueKey('voice-card-rows'));
    expect(rows, findsOneWidget);
    final size = t.getSize(rows);
    // (463) السقف ٥ صفوف: خمس عمليات بتبان كلها، واللي بعدها بيسكرول.
    // (467) وصف إضافة «+» في الهيدر بس — مفيش صف إضافة جوه القايمة، فالسقف
    // خمس صفوف بالحرف (والسقف بيكبر بس لما صف يتفتح للتحرير).
    expect(size.height, lessThanOrEqualTo(kVoiceRowH * 5 + Sp.x6));
    // (464) وفوق الخمسة فيه إشارة إن فوق كلام: تدرّج تحت الشريط.
    expect(find.byKey(const ValueKey('voice-card-edge')), findsOneWidget);
    // والمايك لسه في الكارت في نفس مكانه.
    expect(find.byKey(const ValueKey('voice-card-mic')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (456) العمليات المرقّمة = نفس شرط الحفظ، مش عدّاد تقديري.
  test('456 العدد المرقّم هو عدد اللي هيتحفظ', () {
    const items = [
      VoiceItem('loan', 'الديون', 1000, 'عمر'),
      VoiceItem('expense', 'أكل', 50, 'اكل'),
      VoiceItem('loan', 'الديون', 500, '', needsPerson: true), // بلا اسم
    ];
    final ok = saveableItems(items);
    expect(ok.length, 2);
    expect(items.where((x) => x.needsPerson).length, 1);
  });
}
