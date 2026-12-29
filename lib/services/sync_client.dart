import 'dart:convert';

import 'package:http/http.dart' as http;

import 'sync_cipher.dart';

enum SyncProblem {
  offline('Tidak ada internet. Dicoba lagi nanti.'),
  key('Tautannya tidak dikenali server. Minta tautan yang baru.'),
  quota('Jatah gratis server hari ini habis. Dicoba lagi nanti.'),
  server('Server sedang bermasalah. Dicoba lagi nanti.');

  const SyncProblem(this.message);
  final String message;
}

class SyncException implements Exception {
  const SyncException(this.problem);
  final SyncProblem problem;

  @override
  String toString() => problem.message;
}

typedef SyncPage = ({List<SealedRow> rows, int position, bool more});

/// Ada isi yang lebih baru di server ([stale]), atau nomor urut sesudah
/// terkirim.
typedef SyncReceipt = ({bool stale, int position});

/// Percakapan dengan server penghubung.
class SyncClient {
  SyncClient(this.url, this.access, {http.Client? client})
    : _http = client ?? http.Client();

  final String url;
  final String access;
  final http.Client _http;

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response r;
    try {
      r = await request().timeout(const Duration(seconds: 30));
    } on Exception {
      // Tidak ada internet, alamat tidak ketemu, atau terlalu lama.
      throw const SyncException(SyncProblem.offline);
    }
    if (r.statusCode == 200 || r.statusCode == 409) return r;
    throw SyncException(switch (r.statusCode) {
      401 => SyncProblem.key,
      429 => SyncProblem.quota,
      _ => SyncProblem.server,
    });
  }

  Map<String, Object?> _json(http.Response r) {
    try {
      return (jsonDecode(utf8.decode(r.bodyBytes)) as Map)
          .cast<String, Object?>();
    } catch (_) {
      // Misalnya halaman masuk Wi-Fi umum, bukan jawaban server.
      throw const SyncException(SyncProblem.server);
    }
  }

  Map<String, String> get _headers => {'authorization': 'Bearer $access'};

  Future<SyncPage> pull(int from) async {
    final x = _json(
      await _send(
        () => _http.get(
          Uri.parse('$url/api/isi?dari=$from'),
          headers: _headers,
        ),
      ),
    );
    final rows = x['isi'];
    final position = x['n'];
    if (rows is! List || position is! int) {
      throw const SyncException(SyncProblem.server);
    }
    return (
      rows: [
        for (final r in rows)
          (key: (r as Map)['k'] as String, body: r['b'] as String),
      ],
      position: position,
      more: x['lagi'] == true,
    );
  }

  Future<SyncReceipt> push(int from, List<SealedRow> rows) async {
    final r = await _send(
      () => _http.post(
        Uri.parse('$url/api/isi'),
        headers: {..._headers, 'content-type': 'application/json'},
        body: jsonEncode({
          'dari': from,
          'isi': [
            for (final x in rows) {'k': x.key, 'b': x.body},
          ],
        }),
      ),
    );
    final position = _json(r)['n'];
    if (position is! int) throw const SyncException(SyncProblem.server);
    return (stale: r.statusCode == 409, position: position);
  }

  void close() => _http.close();
}
