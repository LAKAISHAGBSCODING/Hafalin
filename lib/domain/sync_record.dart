/// Bentuk data yang dikirim antar perangkat (bagian 16). Tidak berhubungan
/// dengan UI maupun jaringan.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'import_parser.dart';
import 'text_utils.dart';

/// Jenis isi yang bisa berubah atau dihapus.
enum SyncType {
  course('c'),
  word('w'),
  grammar('g'),
  talk('t');

  const SyncType(this.id);
  final String id;
}

/// Kiriman riwayat jawaban dan riwayat status. Hanya bertambah.
const syncAnswers = 'a';
const syncStatuses = 's';

/// Satu isi. [value] null berarti dihapus.
class SyncRecord {
  const SyncRecord(this.name, this.value);

  /// Jenis dan id unik, misalnya "w/abc".
  final String name;
  final Map<String, Object?>? value;

  String get kind => name.substring(0, name.indexOf('/'));
  String get uid => name.substring(name.indexOf('/') + 1);

  String encode() => jsonEncode({'k': name, 'v': value});

  /// Null kalau bentuknya tidak dikenal.
  static SyncRecord? decode(String text) {
    try {
      final x = jsonDecode(text) as Map;
      final name = x['k'] as String;
      if (!name.contains('/')) return null;
      return SyncRecord(name, (x['v'] as Map?)?.cast<String, Object?>());
    } catch (_) {
      return null;
    }
  }
}

String _uid(List<String> parts) => base64Url
    .encode(sha256.convert(utf8.encode(parts.join('\u0001'))).bytes)
    .substring(0, 22);

/// Id dibuat dari isinya, jadi pembelajaran atau kata yang sama di dua
/// perangkat otomatis dikenali sebagai isi yang sama.
String courseUid(String name, String language) =>
    _uid(['c', language, normalizeAnswer(name)]);

String wordUid(String course, String indonesian, String foreign) =>
    _uid(['w', course, pairKey(indonesian, foreign)]);

String titleUid(SyncType type, String course, String title) =>
    _uid([type.id, course, normalizeAnswer(title)]);

/// [base], atau "base~2" dan seterusnya kalau sudah dipakai.
String freeUid(String base, Set<String> used) {
  if (!used.contains(base)) return base;
  for (var i = 2; ; i++) {
    final uid = '$base~$i';
    if (!used.contains(uid)) return uid;
  }
}
