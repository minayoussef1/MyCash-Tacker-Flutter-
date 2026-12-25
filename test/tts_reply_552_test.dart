// (552) الرد الصوتي رجع: بيتكلم لما rest['ttsOn'] مفتوح، وبيسكت لما مقفول،
// وبيقول «الصوت مش متاح» بالسبب لما المفتاح مفتوح والمحرك مش قادر.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/voice/tts.dart';

const _ch = MethodChannel('mycash/tts');

late List<MethodCall> _calls;

/// بيموّك جسر الكلام: available بيرد باللي بنحدده، وspeakWait بينجح.
void _mockBridge({bool voiceOk = true, String reason = ''}) {
  _calls = [];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_ch, (call) async {
    _calls.add(call);
    switch (call.method) {
      case 'available':
        return voiceOk ? {'ok': true} : {'ok': false, 'reason': reason};
      case 'speakWait':
        return true;
      case 'speak':
        return true;
    }
    return null;
  });
}

Iterable<MethodCall> get _spoke => _calls.where((c) => c.method == 'speakWait');

const _tr = Tr('ar');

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

  test('552 المفتاح مفتوح → الجملة بتتقال', () async {
    const reply = 'تمام، سجلت مية وخمسين أكل';
    final line = await Tts.replyIfOn(
      on: true,
      text: reply,
      noLine: _tr.t('tts_no'),
      whyLine: _tr.t('tts_why'),
      reasons: {TtsStatus.noLanguage: _tr.t('tts_r_lang')},
    );
    // بنسيب الميكروتاسك بتاع الإرسال يخلص.
    await Future<void>.delayed(Duration.zero);
    expect(line, isNull, reason: 'المحرك شغال، فمفيش سطر تحذير');
    expect(_spoke.length, 1, reason: 'لازم ينادي الكلام مرة واحدة');
    expect(_spoke.first.arguments['text'], reply);
  });

  test('552 المفتاح مقفول → سكوت تام', () async {
    final line = await Tts.replyIfOn(
      on: false,
      text: 'تمام، سجلت مية وخمسين أكل',
      noLine: _tr.t('tts_no'),
      whyLine: _tr.t('tts_why'),
      reasons: {TtsStatus.noLanguage: _tr.t('tts_r_lang')},
    );
    await Future<void>.delayed(Duration.zero);
    expect(line, isNull);
    expect(_calls, isEmpty, reason: 'المفتاح مقفول = مفيش ولا نداء للجسر');
  });

  test('552 المفتاح مفتوح ومفيش صوت عربي → سطر «الصوت مش متاح» بالسبب',
      () async {
    Tts.resetForTests();
    _mockBridge(voiceOk: false, reason: 'no_language');
    final line = await Tts.replyIfOn(
      on: true,
      text: 'تمام، سجلت مية وخمسين أكل',
      noLine: _tr.t('tts_no'),
      whyLine: _tr.t('tts_why'),
      reasons: {TtsStatus.noLanguage: _tr.t('tts_r_lang')},
    );
    expect(line, contains(_tr.t('tts_no')));
    expect(line, contains(_tr.t('tts_r_lang')));
    expect(_spoke, isEmpty, reason: 'مفيش محرك، فمفيش كلام');
  });

}
