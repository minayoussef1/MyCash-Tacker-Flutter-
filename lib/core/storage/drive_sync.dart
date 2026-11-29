import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// نسخة احتياطية مشفّرة على جوجل درايف (مجلد التطبيق المخفي appDataFolder).
/// مفيش googleapis: بنكلّم Drive REST مباشرة عن طريق http.
class DriveFile {
  final String id, name, modified;
  final int size;
  const DriveFile(this.id, this.name, this.modified, this.size);
}

class DriveSync {
  static const _scope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _up = 'https://www.googleapis.com/upload/drive/v3';
  static const _iters = 60000;
  static const keep = 3;

  static final GoogleSignIn _gs = GoogleSignIn(scopes: [_scope]);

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
  static Future<String?> signIn() async {
    final u = await _gs.signIn();
    return u?.email;
  }

  static Future<void> signOut() async {
    try {
      await _gs.signOut();
    } catch (_) {}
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
    final r = await http.get(uri, headers: h);
    _check(r);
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
    final r = await http.post(
      Uri.parse('$_up/files?uploadType=multipart'),
      headers: {...h, 'Content-Type': 'multipart/related; boundary=$b'},
      body: body,
    );
    _check(r);
    try {
      final all = await list();
      for (var i = keep; i < all.length; i++) {
        await http.delete(Uri.parse('$_api/files/${all[i].id}'), headers: await _headers());
      }
    } catch (_) {}
  }

  static Future<String> download(String id) async {
    final h = await _headers();
    final r = await http.get(Uri.parse('$_api/files/$id?alt=media'), headers: h);
    _check(r);
    return utf8.decode(r.bodyBytes);
  }
}
