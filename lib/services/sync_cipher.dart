import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';

import '../domain/sync_record.dart';

/// Baris yang disimpan server: nama yang disamarkan dan isi terkunci.
typedef SealedRow = ({String key, String body});

/// Pengunci isi sinkron (AES-256-GCM). Tiga kunci diturunkan dari satu kunci
/// rahasia: untuk mengunci isi, untuk masuk ke server, dan untuk menyamarkan
/// nama. Server hanya mengenal kunci masuk, yang tidak bisa membuka isi.
class SyncCipher {
  SyncCipher._(this._raw)
    : access = _text(_derive('hafalin-masuk', _raw)),
      _key = SecretKeyData(_derive('hafalin-isi', _raw));

  factory SyncCipher(String secret) {
    final raw = base64Url.decode(base64Url.normalize(secret));
    if (raw.length != 32) throw const FormatException('Kunci tidak sah');
    return SyncCipher._(raw);
  }

  final Uint8List _raw;
  final SecretKeyData _key;

  /// Kunci masuk ke server.
  final String access;

  static final _aes = AesGcm.with256bits();

  static List<int> _derive(String label, List<int> raw, [String extra = '']) =>
      hash.sha256
          .convert([...utf8.encode(label), ...raw, ...utf8.encode(extra)])
          .bytes;

  static String _text(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  String _hide(String name) =>
      _text(_derive('hafalin-nama', _raw, name)).substring(0, 22);

  Future<SealedRow> seal(SyncRecord r) async {
    final key = _hide(r.name);
    final box = await _aes.encrypt(
      utf8.encode(r.encode()),
      secretKey: _key,
      aad: utf8.encode(key),
    );
    return (key: key, body: base64.encode(box.concatenation()));
  }

  /// Null kalau isinya bukan milik kunci ini, rusak, atau dipindah ke nama
  /// lain.
  Future<SyncRecord?> open(SealedRow row) async {
    try {
      final box = SecretBox.fromConcatenation(
        base64.decode(row.body),
        nonceLength: _aes.nonceLength,
        macLength: _aes.macAlgorithm.macLength,
      );
      final text = await _aes.decrypt(
        box,
        secretKey: _key,
        aad: utf8.encode(row.key),
      );
      final r = SyncRecord.decode(utf8.decode(text));
      return r != null && _hide(r.name) == row.key ? r : null;
    } catch (_) {
      return null;
    }
  }
}
