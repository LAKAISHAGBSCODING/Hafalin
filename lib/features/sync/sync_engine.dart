import '../../data/sync_store.dart';
import '../../domain/sync_record.dart';
import '../../services/sync_cipher.dart';
import '../../services/sync_client.dart';

/// Satu putaran sinkron: ambil dan gabungkan dulu, baru kirim.
class SyncEngine {
  const SyncEngine(this.store, this.cipher, this.client);
  final SyncStore store;
  final SyncCipher cipher;
  final SyncClient client;

  /// Mengembalikan true kalau ada data dari perangkat lain.
  Future<bool> run() async {
    var changed = false;
    // Kalau perangkat lain mengirim di saat yang sama, ulangi dari ambil.
    for (var attempt = 0; attempt < 6; attempt++) {
      changed = await _pull() || changed;
      await store.register();
      if (await _push()) return changed;
    }
    throw const SyncException(SyncProblem.server);
  }

  Future<bool> _pull() async {
    final start = await store.position;
    var position = start;
    final records = <SyncRecord>[];
    for (var more = true; more;) {
      final page = await client.pull(position);
      for (final row in page.rows) {
        final r = await cipher.open(row);
        if (r != null) records.add(r);
      }
      more = page.more && page.position > position;
      position = page.position;
    }
    if (position == start && records.isEmpty) return false;
    return store.apply(records, position);
  }

  /// False kalau ada yang lebih baru di server.
  Future<bool> _push() async {
    while (true) {
      final items = await store.pending();
      if (items.isEmpty) return true;
      final rows = [for (final x in items) await cipher.seal(x.record)];
      for (var i = 0; i < items.length;) {
        // Satu kiriman paling besar sekitar 3 MB.
        var end = i;
        var size = 0;
        while (end < items.length &&
            (end == i || size + rows[end].body.length <= 3000000)) {
          size += rows[end++].body.length;
        }
        final from = await store.position;
        final receipt = await client.push(from, rows.sublist(i, end));
        if (receipt.stale) {
          // Nomor server mundur: servernya dipasang ulang dari kosong.
          if (receipt.position < from) await store.resend();
          return false;
        }
        await store.markSent(items.sublist(i, end), receipt.position);
        i = end;
      }
    }
  }
}
