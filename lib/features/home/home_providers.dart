import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/repositories.dart';

final courseSummariesProvider = StreamProvider<List<CourseSummary>>((ref) {
  ref.watch(refreshTickProvider);
  final now = ref.watch(clockProvider)();
  return ref.watch(courseRepoProvider).watchSummaries(now);
});
