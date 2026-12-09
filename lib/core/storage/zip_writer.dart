import 'dart:convert';
import 'dart:typed_data';

/// كاتب zip بسيط (تخزين بدون ضغط) — بيستخدمه Excel وWord.
/// الملفات اللي بنكتبها صغيرة، والضغط مش محتاج مكتبة.
class ZipWriter {
  static Uint8List build(List<(String, List<int>)> files) {
    final body = BytesBuilder();
    final central = BytesBuilder();
    var offset = 0;
    for (final f in files) {
      final name = utf8.encode(f.$1);
      final data = f.$2;
      final crc = crc32(data);
      final lh = BytesBuilder()
        ..add(u32(0x04034b50))
        ..add(u16(20))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u16(0x21))
        ..add(u32(crc))
        ..add(u32(data.length))
        ..add(u32(data.length))
        ..add(u16(name.length))
        ..add(u16(0))
        ..add(name)
        ..add(data);
      final lhb = lh.toBytes();
      body.add(lhb);
      final ch = BytesBuilder()
        ..add(u32(0x02014b50))
        ..add(u16(20))
        ..add(u16(20))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u16(0x21))
        ..add(u32(crc))
        ..add(u32(data.length))
        ..add(u32(data.length))
        ..add(u16(name.length))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u16(0))
        ..add(u32(0))
        ..add(u32(offset))
        ..add(name);
      central.add(ch.toBytes());
      offset += lhb.length;
    }
    final cen = central.toBytes();
    final end = BytesBuilder()
      ..add(u32(0x06054b50))
      ..add(u16(0))
      ..add(u16(0))
      ..add(u16(files.length))
      ..add(u16(files.length))
      ..add(u32(cen.length))
      ..add(u32(offset))
      ..add(u16(0));
    final out = BytesBuilder()
      ..add(body.toBytes())
      ..add(cen)
      ..add(end.toBytes());
    return out.toBytes();
  }

  static Uint8List u16(int v) => Uint8List.fromList([v & 0xFF, (v >> 8) & 0xFF]);

  static Uint8List u32(int v) => Uint8List.fromList(
      [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);

  static final List<int> _crcTable = List<int>.generate(256, (n) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    return c;
  }, growable: false);

  static int crc32(List<int> data) {
    var c = 0xFFFFFFFF;
    for (final b in data) {
      c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }
}
