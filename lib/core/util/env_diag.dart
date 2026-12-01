import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// تشخيص بيئة التطبيق من غير أي تسجيل دخول: اسم الحزمة وبصمة شهادة الـ APK.
/// بدون كود native: بنقرا /proc وملف الـ APK نفسه ونفك كتلة التوقيع (v2/v3).
class EnvInfo {
  final String package, apkPath, sha1, sha256, gms, error;
  const EnvInfo(this.package, this.apkPath, this.sha1, this.sha256, this.gms, this.error);
}

class EnvDiag {
  static String _hex(List<int> b) =>
      b.map((x) => x.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');

  static Future<EnvInfo> read() async {
    var pkg = '?', apk = '?', s1 = '?', s256 = '?', gms = '?', err = '';
    try {
      final raw = await File('/proc/self/cmdline').readAsBytes();
      pkg = String.fromCharCodes(raw.takeWhile((x) => x != 0));
    } catch (e) {
      err += 'cmdline: $e\n';
    }
    try {
      final maps = await File('/proc/self/maps').readAsString();
      for (final l in maps.split('\n')) {
        final i = l.indexOf('/');
        if (i >= 0 && l.contains('base.apk')) {
          apk = l.substring(i).trim();
          break;
        }
      }
    } catch (e) {
      err += 'maps: $e\n';
    }
    if (apk != '?') {
      try {
        final cert = await _firstCert(apk);
        if (cert == null) {
          err += 'no v2/v3 signing block found\n';
        } else {
          s1 = _hex(sha1.convert(cert).bytes);
          s256 = _hex(sha256.convert(cert).bytes);
        }
      } catch (e) {
        err += 'apk: $e\n';
      }
    }
    try {
      final r = await Process.run('cmd', ['package', 'list', 'packages', '--show-versioncode'])
          .timeout(const Duration(seconds: 4));
      final line = '${r.stdout}'
          .split('\n')
          .firstWhere((l) => l.contains('com.google.android.gms'), orElse: () => '');
      gms = line.isEmpty ? 'unavailable (blocked by the system)' : line.trim();
    } catch (e) {
      gms = 'unavailable ($e)';
    }
    return EnvInfo(pkg, apk, s1, s256, gms, err.trim());
  }

  static Future<List<int>?> _firstCert(String path) async {
    final f = await File(path).open();
    try {
      final len = await f.length();
      final tailLen = len < 65557 ? len : 65557;
      await f.setPosition(len - tailLen);
      final tail = await f.read(tailLen);
      var e = -1;
      for (var i = tail.length - 22; i >= 0; i--) {
        if (tail[i] == 0x50 && tail[i + 1] == 0x4b && tail[i + 2] == 5 && tail[i + 3] == 6) {
          e = i;
          break;
        }
      }
      if (e < 0) return null;
      final cd = ByteData.sublistView(Uint8List.fromList(tail), e + 16, e + 20)
          .getUint32(0, Endian.little);
      await f.setPosition(cd - 24);
      final foot = ByteData.sublistView(Uint8List.fromList(await f.read(24)));
      final size = foot.getUint64(0, Endian.little);
      final magic = String.fromCharCodes(
          Uint8List.sublistView(foot.buffer.asUint8List(), 8, 24));
      if (magic != 'APK Sig Block 42') return null;
      final start = cd - size - 8;
      await f.setPosition(start);
      final blk = Uint8List.fromList(await f.read(cd - start));
      final bd = ByteData.sublistView(blk);
      var p = 8;
      final end = blk.length - 24;
      while (p + 12 <= end) {
        final l = bd.getUint64(p, Endian.little);
        final id = bd.getUint32(p + 8, Endian.little);
        final v = p + 12;
        if (id == 0x7109871a || id == 0xf05368c0) {
          // seq(signers) > signer > signedData > digests, certificates
          var q = v + 4; // signers seq length
          q += 4; // signer length
          q += 4; // signedData length
          final dl = bd.getUint32(q, Endian.little);
          q += 4 + dl; // skip digests
          q += 4; // certificates seq length
          final cl = bd.getUint32(q, Endian.little);
          q += 4;
          return blk.sublist(q, q + cl);
        }
        p += 8 + l;
      }
      return null;
    } finally {
      await f.close();
    }
  }
}
