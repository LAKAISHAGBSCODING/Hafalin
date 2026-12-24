import 'dates.dart';

class ReminderSlot {
  const ReminderSlot(this.at, this.dueCount);
  final DateTime at;
  final int dueCount;

  String get body => '$dueCount kata waktunya diulas';
}

/// Pengingat 7 hari ke depan dari perkiraan ulasan. Hari tanpa ulasan tidak
/// diberi pengingat.
List<ReminderSlot> planReminders({
  required Iterable<DateTime> nextReviews,
  required DateTime now,
  required int hour,
  required int minute,
  int days = 7,
}) {
  final reviews = nextReviews.toList();
  final out = <ReminderSlot>[];
  for (var i = 0; i < days; i++) {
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
