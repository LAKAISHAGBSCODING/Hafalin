import 'package:collection/collection.dart';

/// Kata yang waktunya diulas.
class DueWord {
  const DueWord(this.wordId, this.courseId, this.nextReviewAt);
  final int wordId;
  final int courseId;
  final DateTime nextReviewAt;
}

class ReviewGroup {
  const ReviewGroup(this.courseId, this.wordIds);
  final int courseId;

  /// Urut dari yang paling lama terlewat.
  final List<int> wordIds;
}

class TodayPlan {
  const TodayPlan({
    required this.reviewGroups,
    required this.newCourseId,
    required this.newCount,
    required this.newSkippedForBacklog,
    required this.reviewLimit,
  });

  /// Dikelompokkan per pembelajaran supaya bahasanya tidak tercampur.
  final List<ReviewGroup> reviewGroups;
  final int? newCourseId;
  final int newCount;

  /// Kata baru dilewati karena ulasan menumpuk lebih dari batas.
  final bool newSkippedForBacklog;
  final int reviewLimit;

  int get totalDue => reviewGroups.fold(0, (s, g) => s + g.wordIds.length);
  bool get isDone => totalDue == 0 && newCount == 0;

  /// Sesi ulasan berikutnya: pembelajaran pertama, maksimal [reviewLimit].
  ReviewGroup? get nextReviewBatch {
    if (reviewGroups.isEmpty) return null;
    final g = reviewGroups.first;
    return ReviewGroup(g.courseId, g.wordIds.take(reviewLimit).toList());
  }
}

/// Penyusun Belajar Hari Ini (bagian 7).
class TodayPlanner {
  const TodayPlanner();

  /// Ulasan yang menumpuk lebih dari ini membuat kata baru dilewati dulu.
  static const backlogThreshold = 30;

  TodayPlan build({
    required List<DueWord> due,
    required int? lastOpenedCourseId,
    required int unlearnedInLastOpened,
    required int newPerDay,
    required int newDoneToday,
    required int reviewLimit,
    bool forceNew = false,
  }) {
    final byCourse = groupBy(due, (DueWord d) => d.courseId);
    final groups =
        byCourse.entries.map((e) {
          final sorted = [...e.value]
            ..sort((a, b) {
              final c = a.nextReviewAt.compareTo(b.nextReviewAt);
              return c != 0 ? c : a.wordId.compareTo(b.wordId);
            });
          return (
            oldest: sorted.first.nextReviewAt,
            group: ReviewGroup(e.key, sorted.map((d) => d.wordId).toList()),
          );
        }).toList()..sort((a, b) {
          final c = a.oldest.compareTo(b.oldest);
          return c != 0 ? c : a.group.courseId.compareTo(b.group.courseId);
        });

    final totalDue = due.length;
    var newCount = 0;
    var skipped = false;
    if (lastOpenedCourseId != null) {
      final quota = (newPerDay - newDoneToday).clamp(0, newPerDay);
      newCount = quota < unlearnedInLastOpened ? quota : unlearnedInLastOpened;
      if (newCount > 0 && totalDue > backlogThreshold && !forceNew) {
        newCount = 0;
        skipped = true;
      }
    }

    return TodayPlan(
      reviewGroups: groups.map((g) => g.group).toList(),
      newCourseId: lastOpenedCourseId,
      newCount: newCount,
      newSkippedForBacklog: skipped,
      reviewLimit: reviewLimit,
    );
  }
}
