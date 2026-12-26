import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/ai_prompt.dart';
import '../../domain/conversation.dart';
import '../../domain/grammar.dart' show titleKey;
import '../../domain/language.dart';
import '../course/course_providers.dart';
import '../course/import_widgets.dart' show ImportTemplate;
import '../library/prompt_sheet.dart';
import '../library/study_import_page.dart';

/// Tambah percakapan dari file, misalnya buatan AI.
class ConversationImportPage extends ConsumerWidget {
  const ConversationImportPage({super.key, required this.courseId});
  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseProvider(courseId)).value;
    final lang = Language.of(course?.language ?? Language.other);
    final all = [
      for (final x
          in ref.watch(courseConversationsProvider(courseId)).value ??
              const <Conversation>[])
        x.draft,
    ];
    final repo = ref.read(conversationRepoProvider);
    return StudyImportPage<ConversationDraft>(
      title: 'Tambah percakapan',
      noun: 'percakapan',
      template: ImportTemplate.conversation,
      templateNote:
          'Satu baris berisi satu kalimat, ditulis berurutan. Kalimat dari '
          'percakapan yang sama memakai Judul yang sama.',
      describe: (d) => [
        d.title,
        if (d.level.isNotEmpty) d.level,
        '${d.lines.length} kalimat',
      ].join(' · '),
      parse: (rows) async => const ConversationParser().parse(
        rows,
        existing: {
          for (final x in await repo.byCourse(courseId))
            titleKey(x.title): (id: x.id, draft: x.draft),
        },
      ),
      save: (added, updates) => repo.applyImport(courseId, added, updates),
      onCopyPrompt: course == null
          ? null
          : () async {
              final words = [
                for (final w
                    in await ref.read(wordRepoProvider).byCourse(courseId))
                  w.foreign,
              ];
              if (!context.mounted) return;
              final choice = await showPromptSheet(
                context,
                title: 'Minta contoh percakapan',
                countLabel: 'Jumlah percakapan',
                counts: const [1, 3, 5],
                topicLabel: 'Situasi yang diinginkan',
                topicHint: 'Contoh: di restoran, belanja, kenalan',
                initialLevel: all.lastOrNull?.level ?? '',
              );
              if (choice == null || !context.mounted) return;
              await copyPrompt(
                context,
                aiConversationPrompt(lang, choice, existing: all, words: words),
                steps:
                    '1. Tempel ke ChatGPT, Gemini, atau Claude.\n'
                    '2. Unduh file CSV-nya.\n'
                    '3. Pilih filenya di sini. Soalnya dibuat otomatis.',
              );
            },
    );
  }
}
