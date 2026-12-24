import 'dates.dart';

/// Kapan mengingatkan pengguna untuk mencadangkan data. Data hanya ada di
/// HP, jadi hilang kalau HP rusak atau aplikasi dihapus.
class BackupReminder {
  const BackupReminder();

  static const everyDays = 14;
  static const snoozeDays = 7;

  /// [since] adalah saat pembelajaran pertama dibuat. Belum ada kata yang
  /// hafal berarti belum ada progres yang perlu dijaga.
  bool shouldRemind({
    required DateTime now,
    required DateTime? since,
    required int memorized,
    DateTime? lastBackup,
    DateTime? snoozedAt,
  }) {
    if (memorized == 0) return false;
    if (snoozedAt != null && daysBetween(snoozedAt, now) < snoozeDays) {
      return false;
    }
    final from = lastBackup ?? since;
    return from != null && daysBetween(from, now) >= everyDays;
  }

  String describe(DateTime? lastBackup, DateTime now) {
    if (lastBackup == null) return 'Belum pernah dicadangkan';
    final d = daysBetween(lastBackup, now);
    if (d <= 0) return 'Terakhir dicadangkan hari ini';
    if (d == 1) return 'Terakhir dicadangkan kemarin';
    return 'Terakhir dicadangkan $d hari lalu';
  }
}
