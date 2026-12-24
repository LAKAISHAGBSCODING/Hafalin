/// Menghitung waktu belajar aktif.
///
/// Waktu berhenti dihitung kalau tidak ada aktivitas selama 60 detik atau
/// aplikasi ditutup/ke latar belakang.
class ActivityTracker {
  ActivityTracker({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const idleLimit = Duration(seconds: 60);

  final DateTime Function() _clock;
  DateTime? _last;
  int _pendingMs = 0;

  /// Catat aktivitas (ketukan, ketikan, kartu baru).
  void touch() {
    final now = _clock();
    final last = _last;
    if (last != null) {
      var gap = now.difference(last);
      if (gap.isNegative) gap = Duration.zero;
      _pendingMs += (gap > idleLimit ? idleLimit : gap).inMilliseconds;
    }
    _last = now;
  }

  /// Aplikasi ke latar belakang: hitung sampai sekarang lalu berhenti.
  void pause() {
    if (_last != null) touch();
    _last = null;
  }

  /// Aplikasi kembali dibuka: mulai menghitung lagi dari sekarang.
  void resume() => _last = _clock();

  /// Ambil waktu aktif yang terkumpul lalu kosongkan.
  int takeMs() {
    touch();
    final ms = _pendingMs;
    _pendingMs = 0;
    return ms;
  }
}
