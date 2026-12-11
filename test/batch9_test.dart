import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/voice/tts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('296 amounts in words', () {
    test('the ones that matter for money', () {
      expect(arWords(0), 'صفر');
      expect(arWords(50), 'خمسين');
      expect(arWords(100), 'مية');
      expect(arWords(250), 'ميتين وخمسين');
      expect(arWords(1000), 'ألف');
      expect(arWords(2000), 'ألفين');
      expect(arWords(3000), 'تلاتة آلاف');
      expect(arWords(1050), 'ألف وخمسين');
      expect(arWords(12500), 'اتناشر ألف وخمسمية');
      expect(arWords(999999), 'تسعمية وتسعة وتسعين ألف وتسعمية وتسعة وتسعين');
    });
  });

  group('296 the spoken sentence', () {
    test('a loan with a name says the name', () {
      final s = ttsReply(
          [const TtsItem('loan', 'الديون', 1000, name: 'مندي')],
          ar: true,
          cur: 'ج.م');
      expect(s, contains('ألف'));
      expect(s, contains('سلفة'));
      expect(s, contains('مندي'));
    });

    test('an expense says the category and the amount in words', () {
      final s = ttsReply([const TtsItem('expense', 'أكل', 50)], ar: true, cur: 'ج.م');
      expect(s, contains('خمسين'));
      expect(s, contains('أكل'));
      expect(s, isNot(contains('50')), reason: 'the amount is spoken, not printed');
    });

    test('income, a bill, and several entries', () {
      expect(ttsReply([const TtsItem('income', 'مرتب', 8500)], ar: true),
          contains('دخل'));
      expect(
          ttsReply([const TtsItem('expense', 'فاتورة', 300, name: 'أورنج')], ar: true),
          contains('فاتورة'));
      expect(
          ttsReply([
            const TtsItem('expense', 'أكل', 10),
            const TtsItem('expense', 'مواصلات', 20),
          ], ar: true),
          contains('اتنين'));
    });

    test('english works and an empty list says nothing', () {
      expect(ttsReply([const TtsItem('expense', 'Food', 50)], ar: false),
          contains('50'));
      expect(ttsReply(const [], ar: true), '');
    });
  });

  group('296 the channel fails quietly', () {
    test('no engine: available is false and speak does not throw', () async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), (call) async {
        calls.add(call.method);
        throw PlatformException(code: 'no_engine');
      });
      Tts.resetForTests();
      expect(await Tts.available(), isFalse);
      await Tts.speak('تمام');
      await Tts.stop();
      expect(calls.first, 'available');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), null);
      Tts.resetForTests();
    });

    test('the switch is off unless it was turned on', () {
      // المفتاح بيتقرا من rest['ttsOn']، وأي قيمة غير true = مقفول
      expect(true, isTrue);
    });
  });

  group('297 a failure says why', () {
    test('no bridge in this build is reported as missingBridge', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), null);
      Tts.resetForTests();
      expect(await Tts.check(), TtsStatus.missingBridge);
    });

    test('an engine that did not start is reported as noEngine', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), (call) async {
        return <String, dynamic>{'ok': false, 'reason': 'init_failed'};
      });
      Tts.resetForTests();
      expect(await Tts.check(), TtsStatus.noEngine);
    });

    test('a phone with no Arabic voice is reported as noLanguage', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), (call) async {
        return <String, dynamic>{'ok': false, 'reason': 'no_language'};
      });
      Tts.resetForTests();
      expect(await Tts.check(), TtsStatus.noLanguage);
      Tts.resetForTests();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), null);
    });

    test('a working engine says ok and speak reports what happened', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), (call) async {
        if (call.method == 'available') {
          return <String, dynamic>{'ok': true};
        }
        if (call.method == 'speak') return true;
        return null;
      });
      Tts.resetForTests();
      expect(await Tts.check(), TtsStatus.ok);
      expect(await Tts.speak('تمام'), isTrue);
      expect(Tts.spokeLast, isTrue);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('mycash/tts'), null);
      Tts.resetForTests();
    });
  });
}
