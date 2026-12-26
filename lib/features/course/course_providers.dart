import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/database.dart';
import '../home/home_providers.dart';

final courseProvider = StreamProvider.family<Course?, int>(
  (ref, id) => ref.watch(courseRepoProvider).watch(id),
);

final courseWordsProvider = StreamProvider.family<List<Word>, int>(
  (ref, id) => ref.watch(wordRepoProvider).watchByCourse(id),
);

final courseGrammarProvider = StreamProvider.family<List<GrammarTopic>, int>(
  (ref, id) => ref.watch(grammarRepoProvider).watchByCourse(id),
);

final courseConversationsProvider =
    StreamProvider.family<List<Conversation>, int>(
      (ref, id) => ref.watch(conversationRepoProvider).watchByCourse(id),
    );

final activeSessionProvider = StreamProvider.family<List<StudySession>, int>(
  (ref, id) => ref.watch(sessionRepoProvider).watchActive(id),
);

/// Jumlah kata yang waktunya diulas di sebuah pembelajaran.
final courseDueProvider = Provider.family<int, int>((ref, id) {
  final list = ref.watch(courseSummariesProvider).value ?? const [];
  for (final s in list) {
    if (s.course.id == id) return s.due;
  }
  return 0;
});
