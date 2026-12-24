import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/confusion.dart';
import '../../domain/language.dart';
import '../course/course_providers.dart';
import '../session/word_info.dart';
import '../study/study_service.dart';

final confusedPairsProvider = FutureProvider.autoDispose
    .family<List<ConfusedPair>, int>((ref, courseId) async {
      ref.watch(refreshTickProvider);
      final pairs = await ref
          .read(studyServiceProvider)
          .confusedPairs(courseId);
      // Pasangan yang salah satu katanya sudah dihapus tidak ditampilkan.
      final ids = {
        for (final w in await ref.read(wordRepoProvider).byCourse(courseId))
          w.id,
      };
      return [
        for (final p in pairs)
          if (ids.contains(p.a) && ids.contains(p.b)) p,
      ];
    });

/// Kata yang sering tertukar, ditampilkan berdampingan.
class ConfusionPage extends ConsumerWidget {
  const ConfusionPage({super.key, required this.courseId});
  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final course = ref.watch(courseProvider(courseId)).value;
    final words = {
      for (final w
          in ref.watch(courseWordsProvider(courseId)).value ?? const <Word>[])
        w.id: w,
    };
    final pairs = ref.watch(confusedPairsProvider(courseId));
    final shown = [
      for (final p in pairs.value ?? const <ConfusedPair>[])
        if (words[p.a] != null && words[p.b] != null) p,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Sering Tertukar')),
      body: AsyncView(
        value: pairs,
        data: (_) => course == null || shown.isEmpty
            ? const EmptyView(
                icon: Icons.compare_arrows_rounded,
                title: 'Belum ada kata yang tertukar',
              )
            : ListView(
                padding: const EdgeInsets.all(Dimens.s5),
                children: [
                  Text(
                    'Bandingkan dulu, lalu latih. Pasangan hilang sendiri '
                    'setelah keduanya kamu jawab benar.',
                    style: t.bodyMedium,
                  ),
                  for (final p in shown) ...[
                    const SizedBox(height: Dimens.s4),
                    WordPairBox(
                      a: words[p.a]!.data,
                      b: words[p.b]!.data,
                      language: Language.of(course.language),
                    ),
                  ],
                ],
              ),
      ),
      bottomNavigationBar: shown.isEmpty
          ? null
          : BottomBar(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.s4),
                  child: FilledButton(
                    onPressed: () => context.push(
                      '/latihan/$courseId/bebas',
                      extra: {
                        for (final p in shown) ...[p.a, p.b],
                      }.toList(),
                    ),
                    child: const Text('Latih kata-kata ini'),
                  ),
                ),
              ),
            ),
    );
  }
}
