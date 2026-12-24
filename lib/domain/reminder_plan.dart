import 'dates.dart';

class ReminderSlot {
  const ReminderSlot(this.at, this.dueCount);
  final DateTime at;
  final int dueCount;

  String get body => '$dueCount kata waktunya diulas';
}

/// Pengingat dari perkiraan ulasan: tiap hari selama [days] hari, lalu
/// seminggu sekali selama [weeks] minggu supaya tetap ada pengingat kalau
/// aplikasi lama tidak dibuka. Hari tanpa ulasan tidak diberi pengingat.
List<ReminderSlot> planReminders({
  required Iterable<DateTime> nextReviews,
  required DateTime now,
  required int hour,
  required int minute,
  int days = 7,
  int weeks = 12,
}) {
  final reviews = nextReviews.toList();
  final out = <ReminderSlot>[];
  final offsets = [
    for (var i = 0; i < days; i++) i,
    for (var w = 1; w <= weeks; w++) days - 1 + 7 * w,
  ];
  for (final i in offsets) {
    final day = addDays(startOfDay(now), i);
    final at = DateTime(day.year, day.month, day.day, hour, minute);
    if (!at.isAfter(now)) continue;
    final endOfDay = addDays(day, 1);
    // Perkiraan: kata yang jadwalnya sampai hari itu, kalau belum diulas.
    final count = reviews.where((r) => r.isBefore(endOfDay)).length;
    if (count > 0) out.add(ReminderSlot(at, count));
  }
  return out;
}
