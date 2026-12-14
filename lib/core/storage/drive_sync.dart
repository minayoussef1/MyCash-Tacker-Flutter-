import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../util/retry.dart';

/// نسخة احتياطية مشفّرة على جوجل درايف (مجلد التطبيق المخفي appDataFolder).
/// مفيش googleapis: بنكلّم Drive REST مباشرة عن طريق http.
class DriveFile {
  final String id, name, modified;
  final int size;
  const DriveFile(this.id, this.name, this.modified, this.size);
}

/// خطأ تسجيل الدخول بتفاصيله، عشان الشاشة تعرض الكود الحقيقي بدل رسالة عامة.
class DriveAuthError implements Exception {
  /// كود الـ PlatformException (مثلاً sign_in_failed).
  final String code;

  /// نص الاستثناء زي ما جوجل رجّعته.
  final String message;

  /// تفاصيل إضافية لو موجودة.
  final String details;

  /// كود الحالة لو اتقرأ من الرسالة (8 = خطأ داخلي مؤقت، 10 = إعداد OAuth غلط).
  final int? status;

  const DriveAuthError(this.code, this.message, this.details, [this.status]);

  @override
  String toString() => '$code${status == null ? '' : ' ($status)'}: $message'
      '${details.isEmpty ? '' : ' - $details'}';
}

/// عدد الرفعات الشغالة على درايف دلوقتي (ممكن يكون أكتر من واحدة في نفس الوقت).
/// شاشة النسخ بتسمع على الرقم ده عشان أيقونة السحابة تتحرّك وقت الرفع الحقيقي بس،
/// سواء الرفع اتبدأ من الشاشة أو من النسخ التلقائي.
final ValueNotifier<int> driveUploads = ValueNotifier<int>(0);

class DriveSync {
  static const _scope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _up = 'https://www.googleapis.com/upload/drive/v3';
  static const _iters = 60000;
  static const keep = 3;

  /// Web client ID لو حبينا نمرّره كـ serverClientId. فاضي = نفس السلوك الحالي بالظبط.
  static const webClientId =
      '5796363879-ei5ietgg03v9rpk70uc7q5905e7vfm43.apps.googleusercontent.com';

  static GoogleSignIn _gs = GoogleSignIn(
    scopes: const [_scope],
    serverClientId: webClientId.isEmpty ? null : webClientId,
  );

  /// بعد أي نسخة تشخيصية: نسخة أساسية جديدة، عشان أول استخدام جاي يعمل init
  /// بالصلاحيات من جديد (الـ init بيحصل مرة واحدة لكل نسخة).
  static void _restoreMainConfig() {
    _gs = GoogleSignIn(
      scopes: const [_scope],
      serverClientId: webClientId.isEmpty ? null : webClientId,
    );
  }

  static String? get email => _gs.currentUser?.email;

  /// دخول هادي لو كان مسجّل قبل كده
  static Future<String?> silent() async {
    try {
      final u = await _gs.signInSilently();
      return u?.email;
    } catch (_) {
      return null;
    }
  }

  /// بيرمي استثناء لو فشل (مثلاً OAuth client ناقص). null = اتلغى.
  /// الاستثناء بقى [DriveAuthError] وفيه كود الحالة وتفاصيله.
  static Future<String?> signIn() async {
    try {
      final u = await _gs.signIn();
      return u?.email;
    } on PlatformException catch (e) {
      final msg = e.message ?? '';
      throw DriveAuthError(
        e.code,
        msg,
        e.details == null ? '' : '${e.details}',
        _statusFrom(msg),
      );
    }
  }

  /// بيقرا رقم الحالة من نص جوجل. الأسماء بتتغيّر مع R8 (مثلاً "u0.d: 8: ")،
  /// فمش بنعتمد على اسم الكلاس خالص.
  static int? _statusFrom(String msg) {
    final m1 = RegExp(r'^[^:]*:\s*(\d+)\b').firstMatch(msg);
    if (m1 != null) return int.tryParse(m1.group(1) ?? '');
    final m2 = RegExp(r'\b(\d{1,5})\b').firstMatch(msg);
    return m2 == null ? null : int.tryParse(m2.group(1) ?? '');
  }

  /// هل آخر دخول نجح بعد إعادة محاولة؟ (للتشخيص بس)
  static bool lastSignInRetried = false;

  /// زي [signIn] بس بيعمل محاولة تانية لو الكود 8 (خطأ داخلي مؤقت من خدمات جوجل).
  static Future<String?> signInWithRetry() async {
    lastSignInRetried = false;
    try {
      return await signIn();
    } on DriveAuthError catch (e) {
      if (e.status != 8) rethrow;
      lastSignInRetried = true;
      await signOut();
      return signIn();
    }
  }

  static Future<void> signOut() async {
    try {
      await _gs.signOut();
    } catch (_) {}
  }

  /// نسخة تشخيصية بدون صلاحيات، عشان نفصل الهوية عن الصلاحية.
  static GoogleSignIn? _diag;

  /// تشخيص 1: دخول بالهوية بس، من غير أي صلاحيات.
  /// لو نجح، يبقى اسم الحزمة والبصمة وخدمات جوجل سليمين، والمشكلة في خطوة الصلاحية.
  static Future<String?> signInIdentityOnly() async {
    final g = GoogleSignIn();
    try {
      final u = await g.signIn();
      _diag = g;
      return u?.email;
    } on PlatformException catch (e) {
      final msg = e.message ?? '';
      throw DriveAuthError(e.code, msg, e.details == null ? '' : '${e.details}', _statusFrom(msg));
    } finally {
      _restoreMainConfig();
    }
  }

  /// تشخيص 2: طلب صلاحية الدرايف على الحساب اللي دخل في [signInIdentityOnly].
  static Future<bool> requestDriveScopeAfterIdentity() async {
    final g = _diag ?? (_diag = GoogleSignIn());
    try {
      return await g.requestScopes(const [_scope]);
    } on PlatformException catch (e) {
      final msg = e.message ?? '';
      throw DriveAuthError(e.code, msg, e.details == null ? '' : '${e.details}', _statusFrom(msg));
    } finally {
      _restoreMainConfig();
    }
  }

  static Future<Map<String, String>> _headers() async {
    var u = _gs.currentUser ?? await _gs.signInSilently();
    if (u == null) throw StateError('not signed in');
    return u.authHeaders;
  }

  static void _check(http.Response r) {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw StateError('Drive ${r.statusCode}');
    }
  }

  // ---------- تشفير ----------
  static final _aes = AesGcm.with256bits();

  static Future<SecretKey> _key(String pass, List<int> salt, int iters) =>
      Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iters, bits: 256)
          .deriveKeyFromPassword(password: pass, nonce: salt);

  static Future<String> encryptText(String plain, String pass) async {
    final rnd = Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final key = await _key(pass, salt, _iters);
    final box = await _aes.encrypt(utf8.encode(plain), secretKey: key);
    return jsonEncode({
      'v': 1,
      'it': _iters,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'ct': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  /// null لو الباسورد غلط أو الملف تالف
  static Future<String?> decryptText(String envelope, String pass) async {
    try {
      final j = jsonDecode(envelope);
      if (j is! Map || j['v'] != 1) return null;
      final salt = base64Decode('${j['salt']}');
      final it = j['it'] is int ? j['it'] as int : _iters;
      final key = await _key(pass, salt, it);
      final box = SecretBox(
        base64Decode('${j['ct']}'),
        nonce: base64Decode('${j['nonce']}'),
        mac: Mac(base64Decode('${j['mac']}')),
      );
      final clear = await _aes.decrypt(box, secretKey: key);
      return utf8.decode(clear);
    } catch (_) {
      return null;
    }
  }

  // ---------- درايف ----------
  static Future<List<DriveFile>> list() async {
    final h = await _headers();
    final uri = Uri.parse('$_api/files').replace(queryParameters: {
      'spaces': 'appDataFolder',
      'fields': 'files(id,name,modifiedTime,size)',
      'orderBy': 'modifiedTime desc',
      'pageSize': '20',
    });
    // (307) الشبكة بتفشل: بنعيد المحاولة على الأخطاء المؤقتة بس
    final r = await withRetry(() async {
      final x = await http.get(uri, headers: h);
      _check(x);
      return x;
    });
    final j = jsonDecode(r.body);
    final out = <DriveFile>[];
    if (j is Map && j['files'] is List) {
      for (final f in j['files'] as List) {
        if (f is! Map) continue;
        out.add(DriveFile('${f['id']}', '${f['name']}', '${f['modifiedTime'] ?? ''}',
            int.tryParse('${f['size'] ?? 0}') ?? 0));
      }
    }
    return out;
  }

  /// بيرفع النسخة المشفّرة ويسيب آخر [keep] نسخ بس
  static Future<void> upload(String name, String content) async {
    driveUploads.value = driveUploads.value + 1;
    try {
      final h = await _headers();
      const b = 'mycashboundary7f3a9c';
      final meta = jsonEncode({'name': name, 'parents': ['appDataFolder']});
      final body = utf8.encode('--$b\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$meta\r\n'
          '--$b\r\n'
          'Content-Type: application/json\r\n\r\n'
          '$content\r\n'
          '--$b--');
      await withRetry(() async {
        final r = await http.post(
          Uri.parse('$_up/files?uploadType=multipart'),
          headers: {...h, 'Content-Type': 'multipart/related; boundary=$b'},
          body: body,
        );
        _check(r);
        return r;
      });
      try {
        final all = await list();
        for (var i = keep; i < all.length; i++) {
          await http.delete(Uri.parse('$_api/files/${all[i].id}'), headers: await _headers());
        }
      } catch (_) {}
    } finally {
      final left = driveUploads.value - 1;
      driveUploads.value = left < 0 ? 0 : left;
    }
  }

  /// بيمسح نسخة من درايف. الحماية (كلمة السر) بتتحقق في الشاشة قبل النداء ده.
  static Future<void> remove(String id) async {
    final h = await _headers();
    await withRetry(() async {
      final r = await http.delete(Uri.parse('$_api/files/$id'), headers: h);
      if (r.statusCode != 204) _check(r);
      return r;
    });
  }

  static Future<String> download(String id) async {
    final h = await _headers();
    final r = await withRetry(() async {
      final x = await http.get(Uri.parse('$_api/files/$id?alt=media'), headers: h);
      _check(x);
      return x;
    });
    return utf8.decode(r.bodyBytes);
  }
}
