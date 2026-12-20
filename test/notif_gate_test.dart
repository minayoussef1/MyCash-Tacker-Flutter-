import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/notif/notif_capture.dart';
import 'package:mycash/core/state/app_state.dart';

const MethodChannel _ch = MethodChannel('mycash/bank_notif');

AppData _data({bool on = false, List<String>? picked}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: {
        'notifOn': on,
        if (picked != null) 'notifAll': false,
        if (picked != null) 'notifPkgs': picked,
      },
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  late List<Map<dynamic, dynamic>?> args;

  void mock({List<Map<String, dynamic>> seen = const [], List<Map<String, dynamic>> drain = const []}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, (call) async {
      calls.add(call.method);
      args.add(call.arguments is Map ? Map<String, dynamic>.from(call.arguments as Map) : null);
      switch (call.method) {
        case 'available':
          return true;
        case 'seen':
          return seen;
        case 'drain':
          return drain;
        default:
          return true;
      }
    });
  }

  setUp(() {
    calls = <String>[];
    args = <Map<dynamic, dynamic>?>[];
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null);
  });

  test('capture off: the choice is pushed, nothing is drained', () async {
    mock();
    final d = _data();
    final n = AppNotifier(d);
    final added = await NotifCapture.sync(d, n);
    expect(added, 0);
    expect(calls.contains('configure'), isTrue);
    expect(calls.contains('drain'), isFalse,
        reason: 'no text should be read while capture is off');
    final cfg = args.firstWhere((a) => a != null && a.containsKey('on'));
    expect(cfg!['on'], isFalse);
    expect(cfg['picked'], isNull, reason: 'null picked = all apps');
  });

  test('capture on with a picked set: the set travels to the service', () async {
    mock();
    final d = _data(on: true, picked: ['com.bank.alex']);
    final n = AppNotifier(d);
    await NotifCapture.sync(d, n);
    final cfg = args.firstWhere((a) => a != null && a.containsKey('on'));
    expect(cfg!['on'], isTrue);
    expect((cfg['picked'] as List).toList(), ['com.bank.alex']);
    expect(calls.contains('drain'), isTrue);
  });

  test('turning capture off wipes what was stored', () async {
    mock();
    final d = _data(on: true);
    final n = AppNotifier(d);
    NotifCapture.setOn(n, false);
    expect(n.state.rest['notifOn'], isFalse);
    expect(calls.contains('clear'), isTrue);
  });

  // (489) القايمة بقت بتتسجل من الإشعار اللي شكله فلوس بس. قبل كده كان أي
  // تطبيق بعت إشعار بيتسجل، فظهرت Screenshot وGallery في القايمة.
  test('489: تطبيق إشعاره مش فلوس مش بيتسجل في القايمة', () async {
    mock(seen: [
      {'pkg': 'com.android.systemui', 'app': 'System UI'},
    ], drain: [
      {'pkg': 'com.android.systemui', 'app': 'Screenshot', 'body': 'Screenshot saved to Gallery'},
    ]);
    final d = _data(on: true);
    final n = AppNotifier(d);
    await NotifCapture.sync(d, n, force: true);
    final seen = n.state.rest['notifSeen'] as List?;
    expect(seen ?? const [], isEmpty,
        reason: 'إشعار مش فلوس مايتسجلش كتطبيق');
  });

  test('489: تطبيق إشعاره اتقرى كحركة فلوس بيتسجل', () async {
    mock(drain: [
      {
        'pkg': 'com.bank.alex',
        'app': 'ALEXBANK',
        'body': 'تم خصم 505.00 ج.م من حسابك المنتهي 1234. الرصيد 561.89 ج.م',
      },
    ]);
    final d = _data(on: true);
    final n = AppNotifier(d);
    await NotifCapture.sync(d, n, force: true);
    final seen = n.state.rest['notifSeen'] as List;
    expect(seen.length, 1);
    expect((seen.first as Map)['pkg'], 'com.bank.alex');
  });

  test('489: تطبيق نظام مش بيتسجل حتى لو نصه اتقرى كحركة', () async {
    final d = _data(on: true);
    final apps = NotifCapture.appsOfMoney([
      {
        'pkg': 'com.android.systemui',
        'app': 'System UI',
        'body': 'تم خصم 120.00 ج.م من حسابك',
      },
    ], d);
    expect(apps, isEmpty);
  });

}
