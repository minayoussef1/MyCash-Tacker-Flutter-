// (553) بوابة الرد الصوتي في مكان واحد: كل مسار حفظ صوتي لازم يعدي عليها،
// والمسارات اللي مش صوتية ما تعديش عليها. حارس المصدر بيمنع أي مسار جديد
// إنه يتضاف ساكت.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/voice/tts.dart';
import 'package:mycash/ui/tx_actions.dart' show saySaved;

const _ch = MethodChannel('mycash/tts');
late List<MethodCall> _calls;

void _mockBridge() {
  _calls = [];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_ch, (call) async {
    _calls.add(call);
    switch (call.method) {
      case 'available':
        return {'ok': true};
      case 'speakWait':
        return true;
    }
    return null;
  });
}

/// جسم دالة من الملف المصدر: من `name(` لآخر قوس متوازن.
String _body(String src, String name) {
  final at = src.indexOf(name + '(');
  expect(at, greaterThan(-1), reason: 'مش لاقي $name');
  final open = src.indexOf('{', at);
  expect(open, greaterThan(-1), reason: '$name مش دالة بجسم');
  var depth = 0;
  for (var i = open; i < src.length; i++) {
    if (src[i] == '{') depth++;
    if (src[i] == '}') {
      depth--;
      if (depth == 0) return src.substring(open, i + 1);
    }
  }
  return src.substring(open);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Tts.resetForTests();
    _mockBridge();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null);
  });

  test('553 كل نقطة حفظ صوتي بتعدي على saySaved', () {
    final card = File('lib/ui/voice_card.dart').readAsStringSync();
    final add = File('lib/ui/add_screen.dart').readAsStringSync();

    expect(_body(card, 'Future<void> _done'), contains('saySaved('),
        reason: 'كارت الصوت في الرئيسية بيحفظ — لازم يعدي على البوابة');
    final saveNow = _body(add, 'Future<void> _saveNow');
    expect(saveNow, contains('saySaved('),
        reason: 'حفظ مسار الصوت في الإضافة لازم يعدي على البوابة');
    expect(saveNow, contains('widget.voice'),
        reason: 'الحفظ العادي ما ينطقش — البوابة على مسار الصوت بس');
  });

  test('553 أي ملف بيحوّل صوت لحركات لازم ينطق', () {
    final bad = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((x) => x.path.endsWith('.dart'))) {
      final s = f.readAsStringSync();
      if (!s.contains('txsFromVoice(')) continue;
      if (f.path.endsWith('core/logic/voice_batch.dart')) continue; // التعريف
      if (!s.contains('saySaved(')) bad.add(f.path);
    }
    expect(bad, isEmpty, reason: 'مسار صوتي بيحفظ من غير بوابة: $bad');
  });

  test('553 المسارات اللي مش صوتية ما بتنطقش', () {
    final add = File('lib/ui/add_screen.dart').readAsStringSync();
    final acts = File('lib/ui/tx_actions.dart').readAsStringSync();
    final wal = File('lib/ui/wallets_screen.dart').readAsStringSync();
    final st = File('lib/core/state/app_state.dart').readAsStringSync();

    expect(_body(add, 'Future<void> _quickSave'), isNot(contains('saySaved(')),
        reason: 'الكتابة السريعة مش صوت');
    expect(_body(acts, 'void duplicateTx'), isNot(contains('saySaved(')),
        reason: 'التكرار مش صوت');
    expect(_body(wal, 'void _save'), isNot(contains('saySaved(')),
        reason: 'التحويل اليدوي مش صوت');
    expect(st, isNot(contains('saySaved(')),
        reason: 'الطبقة الداخلية (متكررة/استرجاع/رسائل) ما تنطقش');
  });

  Future<String?> _run(WidgetTester t, {required bool on}) async {
    String? line;
    final d = AppData(
      settings: const Settings(lang: 'ar', cur: 'ج.م'),
      tx: const [],
      wallets: const [],
      rest: {'ttsOn': on},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: AppScope(
        pal: Pal.light,
        tr: const Tr('ar'),
        perf: Perf.high,
        acc: accentPair(d.settings),
        child: MaterialApp(
          builder: (c, w) =>
              Directionality(textDirection: TextDirection.rtl, child: w!),
          home: Scaffold(
            body: Consumer(
              builder: (c, ref, _) => TextButton(
                onPressed: () async {
                  line = await saySaved(c, ref, [const TtsItem('expense', 'أكل', 150)]);
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    return line;
  }

  testWidgets('553 المفتاح مفتوح → الجملة بتتقال', (t) async {
    final line = await _run(t, on: true);
    expect(line, isNull);
    expect(_calls.where((c) => c.method == 'speakWait').length, 1);
    expect(
        '${_calls.firstWhere((c) => c.method == 'speakWait').arguments['text']}',
        contains('مية وخمسين'));
  });

  testWidgets('553 المفتاح مقفول → ولا نداء للجسر', (t) async {
    final line = await _run(t, on: false);
    expect(line, isNull);
    expect(_calls, isEmpty, reason: 'المفتاح مقفول = سكوت تام');
  });
}
