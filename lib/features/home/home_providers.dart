import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/repositories.dart';
import '../../domain/today_plan.dart';
import '../study/study_service.dart';

final courseSummariesProvider = StreamProvider<List<CourseSummary>>((ref) {
  ref.watch(refreshTickProvider);
  final now = ref.watch(clockProvider)();
  return ref.watch(courseRepoProvider).watchSummaries(now);
});

final todayPlanProvider = FutureProvider<TodayPlan>((ref) async {
  ref.watch(refreshTickProvider);
  // Hitung ulang setiap daftar pembelajaran berubah.
  await ref.watch(courseSummariesProvider.future);
  await ref.watch(settingsProvider.future);
  return ref.read(studyServiceProvider).todayPlan();
});

/// Keterangan tombol Belajar Hari Ini, misalnya "8 ulasan, 5 kata baru".
String todaySummary(TodayPlan p) {
  if (p.isDone) return 'Selesai untuk hari ini';
  final parts = <String>[
    if (p.totalDue > 0) '${p.totalDue} ulasan',
    if (p.newCount > 0) '${p.newCount} kata baru',
  ];
  if (parts.isEmpty) return 'Selesai untuk hari ini';
  return parts.join(', ');
}
