import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/browser.dart';
import '../../core/device.dart';
import '../../core/providers.dart';
import '../../data/sync_store.dart';
import '../../domain/sync_link.dart';
import '../../services/sync_cipher.dart';
import '../../services/sync_client.dart';
import '../study/study_service.dart';
import 'sync_engine.dart';

class SyncStatus {
  const SyncStatus({this.link, this.busy = false, this.lastOk, this.problem});

  /// Null kalau belum disambungkan.
  final SyncLink? link;
  final bool busy;
  final DateTime? lastOk;
  final String? problem;

  bool get connected => link != null;

  /// Keterangan singkat untuk Pengaturan dan halaman Sinkronisasi.
  String describe(DateTime now) {
    if (busy) return 'Sedang menyinkronkan';
    if (problem != null) return problem!;
    final t = lastOk;
    if (t == null) return 'Belum pernah sinkron';
    final ago = now.difference(t);
    if (ago.inMinutes < 1) return 'Baru saja sinkron';
    if (ago.inHours < 1) return 'Sinkron ${ago.inMinutes} menit lalu';
    if (ago.inDays < 1) return 'Sinkron ${ago.inHours} jam lalu';
    return 'Sinkron ${ago.inDays} hari lalu';
  }
}

final syncStoreProvider = Provider(
  (ref) => SyncStore(ref.watch(databaseProvider)),
);

/// Pembuat koneksi. Diganti di tes.
final syncClientProvider = Provider<SyncClient Function(SyncLink, SyncCipher)>(
  (ref) =>
      (link, cipher) => SyncClient(link.url, cipher.access),
);

final syncProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);

/// Kapan sinkron berjalan: saat aplikasi dibuka, tidak lama setelah ada
/// perubahan, saat aplikasi ditinggalkan, dan berkala selama terbuka.
class SyncController extends Notifier<SyncStatus> {
  static const _afterChange = Duration(seconds: 15);
  static const _interval = Duration(minutes: 2);

  SyncEngine? _engine;
  Timer? _delay;
  Timer? _periodic;
  StreamSubscription<Object?>? _changes;
  Future<void>? _running;
  bool _started = false;

  SyncStore get _store => ref.read(syncStoreProvider);

  @override
  SyncStatus build() {
    ref.onDispose(_stop);
    return const SyncStatus();
  }

  /// Dipanggil sekali saat aplikasi dibuka.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final pending = SyncLink.parse(browser.takePending());
    if (!await _store.connected) {
      // Dilanjutkan setelah dimuat ulang, atau dibuka dari ikon Layar Utama
      // yang membawa sambungannya. Kalau gagal, tombolnya tetap ada.
      final link =
          pending ??
          (browser.installed && !browser.disconnected ? launchLink : null);
      if (link == null || !ref.mounted) return;
      try {
        await connect(link);
      } catch (e) {
        if (ref.mounted) state = SyncStatus(problem: _message(e));
      }
      return;
    }
    final link = SyncLink.parse(await _store.read('link') ?? '');
    final last = DateTime.tryParse(await _store.read('terakhir') ?? '');
    if (link == null || !ref.mounted) return;
    state = SyncStatus(link: link, lastOk: last);
    _listen(link);
    await syncNow();
  }

  void _listen(SyncLink link) {
    final cipher = SyncCipher(link.secret);
    _engine = SyncEngine(
      _store,
      cipher,
      ref.read(syncClientProvider)(link, cipher),
    );
    _changes = ref
        .read(databaseProvider)
        .tableUpdates(
          const TableUpdateQuery.allOf([
            TableUpdateQuery.onTableName('courses'),
            TableUpdateQuery.onTableName('words'),
            TableUpdateQuery.onTableName('answer_logs'),
            TableUpdateQuery.onTableName('kilat_records'),
            TableUpdateQuery.onTableName('grammar_topics'),
            TableUpdateQuery.onTableName('conversations'),
          ]),
        )
        .listen((_) {
          _delay?.cancel();
          _delay = Timer(_afterChange, syncNow);
        });
    resume(sync: false);
  }

  void _stop() {
    _delay?.cancel();
    _periodic?.cancel();
    _changes?.cancel();
    _engine?.client.close();
    _delay = null;
    _periodic = null;
    _changes = null;
    _engine = null;
  }

  /// Sambungkan perangkat ini. Data yang sudah ada digabungkan, bukan
  /// diganti. Kalau gagal, perangkat ini tetap tidak tersambung.
  Future<void> connect(SyncLink link) async {
    if (state.connected) return;
    _started = true;
    state = SyncStatus(busy: true, link: state.link);
    final cipher = SyncCipher(link.secret);
    final probe = ref.read(syncClientProvider)(link, cipher);
    try {
      // Periksa alamat dan kuncinya sebelum mengubah apa pun.
      await probe.pull(0);
      await _store.connect('$link');
    } catch (_) {
      // Penyimpanan browser putus: halaman dimuat ulang, lalu dilanjutkan.
      if (await reopenIfClosed(ref.read(databaseProvider), pending: link)) {
        return;
      }
      state = const SyncStatus();
      rethrow;
    } finally {
      probe.close();
    }
    browser.markDisconnected(false);
    state = SyncStatus(link: link);
    _listen(link);
    await syncNow();
  }

  /// Data di perangkat ini dan di server tetap ada.
  Future<void> disconnect() async {
    _stop();
    await _running;
    await _store.disconnect();
    browser.markDisconnected(true);
    state = const SyncStatus();
  }

  /// Aplikasi terlihat lagi.
  void resume({bool sync = true}) {
    if (_engine == null) return;
    _periodic?.cancel();
    _periodic = Timer.periodic(_interval, (_) => syncNow());
    if (sync) syncNow();
  }

  /// Aplikasi ditinggalkan: kirim yang tertunda, lalu berhenti berkala.
  void pause() {
    _periodic?.cancel();
    _periodic = null;
    if (_delay?.isActive ?? false) syncNow();
  }

  static String _message(Object e) =>
      e is SyncException ? e.problem.message : 'Gagal sinkron: $e';

  Future<void> syncNow() => _running ??= _run().whenComplete(() {
    _running = null;
  });

  Future<void> _run() async {
    final engine = _engine;
    if (engine == null) return;
    _delay?.cancel();
    final before = state;
    state = SyncStatus(link: before.link, lastOk: before.lastOk, busy: true);
    try {
      final changed = await engine.run();
      final now = ref.read(clockProvider)();
      if (_engine != engine) return;
      await _store.write('terakhir', now.toIso8601String());
      if (!ref.mounted) return;
      state = SyncStatus(link: before.link, lastOk: now);
      if (changed) {
        ref.read(refreshTickProvider.notifier).bump();
        await ref.read(studyServiceProvider).refreshReminders();
      }
    } catch (e) {
      if (!ref.mounted || _engine != engine) return;
      if (e is! SyncException &&
          await reopenIfClosed(ref.read(databaseProvider))) {
        return;
      }
      if (!ref.mounted || _engine != engine) return;
      state = SyncStatus(
        link: before.link,
        lastOk: before.lastOk,
        problem: _message(e),
      );
    }
  }
}
