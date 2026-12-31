import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/similar_words.dart';
import '../../domain/word_view.dart';
import '../course/course_providers.dart';
import '../course/word_form.dart';
import '../session/word_info.dart';

final _wordProvider = StreamProvider.autoDispose.family<Word?, int>(
  (ref, id) => ref.watch(wordRepoProvider).watch(id),
);

/// Kata lain di pembelajaran yang sama yang mudah tertukar dengan kata ini.
final _similarProvider = FutureProvider.autoDispose
    .family<List<WordData>, int>((ref, id) async {
      final word = await ref.watch(_wordProvider(id).future);
      if (word == null) return const [];
      final course = await ref.watch(courseProvider(word.courseId).future);
      final words = await ref.watch(courseWordsProvider(word.courseId).future);
      if (course == null) return const [];
      return SimilarWords(
        german: Language.of(course.language).isGerman,
      ).of(word.data, [for (final w in words) w.data]);
    });

/// Lembar detail satu kata: status, semua isinya, bintang, suara, dan ubah.
Future<void> showWordSheet(BuildContext context, int wordId) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _WordSheet(wordId),
    );

class _WordSheet extends ConsumerWidget {
  const _WordSheet(this.wordId);
  final int wordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final word = ref.watch(_wordProvider(wordId)).value;
    final course = word == null
        ? null
        : ref.watch(courseProvider(word.courseId)).value;
    if (word == null || course == null) {
      return const SizedBox(height: 240, child: LoadingView());
    }
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = Language.of(course.language);
    final similar = ref.watch(_similarProvider(wordId)).value ?? const [];
    final status = word.memorized ? c.success : c.textSecondary;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Dimens.s5, 0, Dimens.s5, Dimens.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    word.foreign,
                    style: t.headlineMedium,
                    textDirection: lang.rtl
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                ),
                StarButton(wordId: word.id),
              ],
            ),
            const SizedBox(height: Dimens.s2),
            Row(
              children: [
                Icon(
                  word.memorized
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 18,
                  color: status,
                ),
                const SizedBox(width: Dimens.s1),
                Expanded(
                  child: Text(
                    '${word.memorized ? 'Sudah Hafal · Level ${word.level}' : 'Belum Hafal'}'
                    '${word.category.isEmpty ? '' : ' · ${word.category}'}'
                    ' · ${course.name}',
                    style: t.bodyMedium?.copyWith(color: status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Dimens.s3),
            WordInfoPanel(word: word.data, language: lang),
            if (similar.isNotEmpty) ...[
              Divider(height: 1, color: c.border),
              const SizedBox(height: Dimens.s2),
              Text('Jangan tertukar dengan', style: t.bodySmall),
              for (final w in similar.take(4))
                Text('${w.foreign} (${w.indonesian})', style: t.bodyLarge),
            ],
            const SizedBox(height: Dimens.s3),
            if (word.mnemonic.isEmpty) ...[
              OutlinedButton.icon(
                onPressed: () async {
                  final text = await showMnemonicSheet(
                    context,
                    word: word.data,
                  );
                  if (text == null) return;
                  await ref.read(wordRepoProvider).setMnemonic(word.id, text);
                },
                icon: const Icon(Icons.lightbulb_outline, size: 20),
                label: const Text('Buat kata mirip'),
              ),
              const SizedBox(height: Dimens.s2),
            ],
            OutlinedButton.icon(
              onPressed: () async {
                final categories = await ref
                    .read(wordRepoProvider)
                    .categories(word.courseId);
                if (!context.mounted) return;
                final draft = await showWordForm(
                  context,
                  word: word,
                  rtl: lang.rtl,
                  categories: categories,
                );
                if (draft == null) return;
                await ref.read(wordRepoProvider).updateContent(word.id, draft);
              },
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text('Ubah kata'),
            ),
          ],
        ),
      ),
    );
  }
}
