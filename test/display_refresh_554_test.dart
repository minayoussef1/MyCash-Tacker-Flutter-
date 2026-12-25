import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/perf/display_mode.dart';

/// (554) التطبيق بيمشي على معدل الشاشة اللي المستخدم مختاره، مش على أعلى
/// معدل. الاختبارات دي بتحرس القرار: نفس المقاس، نفس المعدل الحالي، ومفيش
/// إجبار على ١٢٠.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const m60 = DisplayMode(1, 1080, 2400, 60);
  const m120 = DisplayMode(2, 1080, 2400, 120);
  const m120other = DisplayMode(3, 1440, 3120, 120);
  const m90 = DisplayMode(4, 1080, 2400, 90);

  test('554: بيطلب وضع بنفس معدل الشاشة الحالي، مش الأعلى', () {
    // الشاشة على ٦٠ وفيه ١٢٠ بنفس المقاس: بنطلب ٦٠
    expect(pickDisplayModeId([m60, m120], m60), 1);
    // والشاشة على ١٢٠: بنطلب ١٢٠
    expect(pickDisplayModeId([m60, m120], m120), 2);
    // والشاشة على ٩٠: بنطلب ٩٠
    expect(pickDisplayModeId([m60, m90, m120], m90), 4);
  });

  test('554: نفس المقاس شرط، والمعدل الحالي شرط', () {
    // الشاشة ١٢٠ بدقة تانية: مفيش وضع مطابق بنفس المقاس → منطلبش وضع
    expect(pickDisplayModeId([m60, m120other], m120), isNull);
    // وفيه مطابق: بناخده
    expect(pickDisplayModeId([m60, m120, m120other], m120), 2);
    // مفيش وضع بالمعدل الحالي خالص
    expect(pickDisplayModeId([m60, m120], m90), isNull);
  });

  test('554: مفيش قراية للمعدل الحالي = منعملش حاجة', () {
    expect(pickDisplayModeId([m60, m120], null), isNull);
    expect(pickDisplayModeId(const <DisplayMode>[], m60), isNull);
  });

  test('554: القناة بتطلب المعدل الحالي ومش بترفع', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DisplayRefresh.channel, (call) async {
      calls.add(call);
      if (call.method == 'modes') {
        return <String, Object?>{
          'current': 1,
          'modes': <Object?>[
            <String, Object?>{'id': 1, 'w': 1080, 'h': 2400, 'rate': 60.0},
            <String, Object?>{'id': 2, 'w': 1080, 'h': 2400, 'rate': 120.0},
          ],
        };
      }
      if (call.method == 'apply') return 'surface';
      return null;
    });

    expect(await DisplayRefresh.requestHighRefresh(), 'surface');
    expect(calls.map((c) => c.method).toList(), ['modes', 'apply']);
    // ٦٠ اللي الشاشة عليه، مش ١٢٠ اللي جنبه
    expect(calls.last.arguments, {'rate': 60.0, 'id': 1});
    expect(DisplayRefresh.appliedRate, 60.0);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DisplayRefresh.channel, null);
  });

  test('554: معدل غير مقروء أو قناة فاشلة = التطبيق زي ما هو', () async {
    // مفيش وضع حالي معروف
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DisplayRefresh.channel, (call) async {
      return <String, Object?>{
        'current': 99,
        'modes': <Object?>[
          <String, Object?>{'id': 1, 'w': 1080, 'h': 2400, 'rate': 60.0},
        ],
      };
    });
    expect(await DisplayRefresh.requestHighRefresh(), isNull);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DisplayRefresh.channel, (call) async {
      throw PlatformException(code: 'no_display');
    });
    expect(await DisplayRefresh.requestHighRefresh(), isNull);

    // الجسر رد إن مفيش حاجة اتطبقت
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DisplayRefresh.channel, (call) async {
      if (call.method == 'modes') {
        return <String, Object?>{
          'current': 1,
          'modes': <Object?>[
            <String, Object?>{'id': 1, 'w': 1080, 'h': 2400, 'rate': 60.0},
          ],
        };
      }
      return 'none';
    });
    expect(await DisplayRefresh.requestHighRefresh(), isNull);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DisplayRefresh.channel, null);
  });
}
