/// Tanggal selalu memakai tanggal di HP (waktu lokal).
library;

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Tambah hari kalender (aman terhadap pergantian jam musim panas).
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

/// Kunci hari `yyyy-mm-dd`.
String dayKey(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

/// Selisih hari kalender dari [from] ke [to].
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
