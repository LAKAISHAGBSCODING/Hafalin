import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/ai_prompt.dart';
import '../../domain/grammar.dart';
import '../../domain/language.dart';
import '../course/course_providers.dart';
import '../course/import_widgets.dart' show ImportTemplate;
import '../library/prompt_sheet.dart';
import '../library/study_import_page.dart';

String describeGrammar(GrammarDraft d) => [
  d.title,
  if (d.level.isNotEmpty) d.level,
  if (d.examples.isNotEmpty) '${d.examples.length} contoh',
  if (d.questions.isNotEmpty) '${d.questions.length} soal',
].join(' · ');

/// Salin prompt untuk membuat soal bagi [topics] yang sudah ada.
Future<void> copyQuestionsPrompt(
  BuildContext context,
  Language language,
  List<GrammarDraft> topics, {
  bool onImportPage = false,
}) => copyPrompt(
  context,
  aiGrammarQuestionsPrompt(language, topics),
  steps:
      '1. Tempel ke ChatGPT, Gemini, atau Claude. Materinya sudah ikut di '
      'dalamnya.\n'
      '2. Unduh file CSV-nya.\n'
      '3. ${onImportPage ? 'Pilih filenya di sini' : 'Unggah lewat ikon file di halaman Grammar'}, '
      'lalu pilih Perbarui.',
);

/// Tambah materi grammar dari file, misalnya buatan AI.
class GrammarImportPage extends ConsumerWidget {
  const GrammarImportPage({super.key, required this.courseId});
  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseProvider(courseId)).value;
    final lang = Language.of(course?.language ?? Language.other);
    final topics = [
      for (final g
          in ref.watch(courseGrammarProvider(courseId)).value ??
              const <GrammarTopic>[])
        g.draft,
    ];
    final empty = [
      for (final d in topics)
        if (d.questions.isEmpty) d,
    ];
    final repo = ref.read(grammarRepoProvider);
    return StudyImportPage<GrammarDraft>(
      title: 'Tambah grammar',
      noun: 'materi',
      template: ImportTemplate.grammar,
      templateNote:
          'Satu baris berisi satu contoh kalimat dan satu soal. Untuk '
          'menambah, tulis baris baru dengan Materi yang sama. Pilihan '
          'jawaban dipisah titik koma.',
      describe: describeGrammar,
      parse: (rows) async => const GrammarParser().parse(
        rows,
        existing: {
          for (final g in await repo.byCourse(courseId))
            titleKey(g.title): (id: g.id, draft: g.draft),
        },
      ),
      save: (added, updates) => repo.applyImport(courseId, added, updates),
      onCopyPrompt: course == null
          ? null
          : () async {
              final choice = await showPromptSheet(
                context,
                title: 'Minta materi grammar',
                countLabel: 'Jumlah materi',
                counts: const [3, 5, 10],
                topicLabel: 'Materi yang diinginkan',
                topicHint: 'Contoh: kalimat tanya, kata depan',
                initialLevel: topics.lastOrNull?.level ?? '',
              );
              if (choice == null || !context.mounted) return;
              await copyPrompt(
                context,
                aiGrammarPrompt(lang, choice, existing: topics),
                steps:
                    '1. Tempel ke ChatGPT, Gemini, atau Claude.\n'
                    '2. Unduh file CSV-nya.\n'
                    '3. Pilih filenya di sini.',
              );
            },
      extra: empty.isEmpty
          ? null
          : ListGroupRow(
              icon: Icons.quiz_rounded,
              color: HafalinColors.tileOrange,
              title: 'Minta soal saja',
              subtitle: '${empty.length} materi belum punya soal',
              onTap: () =>
                  copyQuestionsPrompt(context, lang, empty, onImportPage: true),
            ),
    );
  }
}
