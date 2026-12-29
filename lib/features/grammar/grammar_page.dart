import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/categories.dart';
import '../../domain/grammar.dart';
import '../../domain/language.dart';
import '../../domain/quiz.dart';
import '../course/course_providers.dart';
import '../games/score_view.dart';
import '../games/speak_page.dart';
import '../library/marked_text.dart';
import '../library/quiz_page.dart';
import '../library/study_list.dart';
import '../session/word_info.dart';
import 'grammar_form.dart';
import 'grammar_import_page.dart';

List<String> _categories(List<GrammarTopic> all) => [
  for (final g in groupByCategory(all, (g) => g.category))
    if (g.name.isNotEmpty) g.name,
];

/// Daftar materi grammar, dikelompokkan per kategori. Tidak mengubah status
/// kata.
class GrammarPage extends ConsumerWidget {
  const GrammarPage({super.key, required this.courseId});
  final int courseId;

  Future<void> _add(BuildContext context, WidgetRef ref, Language lang) async {
    final repo = ref.read(grammarRepoProvider);
    final topics = await repo.byCourse(courseId);
    if (!context.mounted) return;
    final draft = await showGrammarForm(
      context,
      language: lang,
      categories: _categories(topics),
      taken: {for (final g in topics) titleKey(g.title)},
    );
    if (draft != null) await repo.addAll(courseId, [draft]);
  }

  StudyEntry _entry(int id, GrammarDraft d) => StudyEntry(
    id: id,
    title: d.title,
    level: d.level,
    category: d.category,
    info: d.questions.isEmpty ? '' : '${d.questions.length} soal',
    summary: plainText(
      d.explanation.isEmpty
          ? d.examples.firstOrNull?.sentence ?? ''
          : explanationLines(d.explanation).map((l) => l.text).join(' '),
    ),
    searchText: plainText(
      [
        d.title,
        d.category,
        d.explanation,
        for (final e in d.examples) '${e.sentence} ${e.meaning}',
      ].join(' '),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topics = ref.watch(courseGrammarProvider(courseId));
    final course = ref.watch(courseProvider(courseId)).value;
    final lang = Language.of(course?.language ?? Language.other);
    void openImport() => context.push('/grammar/$courseId/impor');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Grammar'),
        actions: [
          IconButton(
            tooltip: 'Tambah dari file atau AI',
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: openImport,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref, lang),
        backgroundColor: context.colors.primary,
        foregroundColor: context.colors.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah materi'),
      ),
      body: AsyncView(
        value: topics,
        onRetry: () => ref.invalidate(courseGrammarProvider(courseId)),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 88),
                child: EmptyView(
                  icon: Icons.auto_stories_outlined,
                  title: 'Belum ada materi',
                  message:
                      'Tulis sendiri, atau minta AI membuatkan materi dan '
                      'soalnya sesuai levelmu.',
                  action: FilledButton.icon(
                    onPressed: openImport,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text('Buat dengan AI'),
                  ),
                ),
              ),
            );
          }
          final drafts = {for (final g in list) g.id: g.draft};
          return StudyList(
            entries: [
              for (final MapEntry(:key, :value) in drafts.entries)
                _entry(key, value),
            ],
            searchHint: 'Cari materi atau contoh',
            onOpen: (id) => context.push('/grammar/$courseId/$id'),
            header: (shown) {
              final picked = [for (final id in shown) drafts[id]!];
              final n = picked.fold(0, (sum, d) => sum + d.questions.length);
              if (n == 0) return null;
              return ListGroup(
                children: [
                  ListGroupRow(
                    icon: Icons.quiz_rounded,
                    color: HafalinColors.tileOrange,
                    title: 'Latihan campuran',
                    subtitle: n > 10
                        ? '10 soal acak dari $n soal di bawah'
                        : '$n soal dari materi di bawah',
                    onTap: () => startQuiz(
                      context,
                      title: 'Latihan Grammar',
                      language: lang,
                      build: (rng) => grammarQuiz(picked, rng),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Satu materi: penjelasan, contoh kalimat, lalu materi sebelum dan
/// sesudahnya.
class GrammarTopicPage extends ConsumerStatefulWidget {
  const GrammarTopicPage({
    super.key,
    required this.courseId,
    required this.topicId,
  });
  final int courseId;
  final int topicId;

  @override
  ConsumerState<GrammarTopicPage> createState() => _GrammarTopicPageState();
}

class _GrammarTopicPageState extends ConsumerState<GrammarTopicPage> {
  late int _id = widget.topicId;

  Future<void> _menu(
    GrammarTopic topic,
    List<GrammarTopic> all,
    Language lang,
  ) async {
    final pick = await showActions<String>(
      context,
      title: topic.title,
      actions: const [
        SheetAction('ubah', 'Ubah', Icons.edit_outlined),
        SheetAction(
          'hapus',
          'Hapus',
          Icons.delete_outline_rounded,
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    final repo = ref.read(grammarRepoProvider);
    if (pick == 'ubah') {
      final draft = await showGrammarForm(
        context,
        language: lang,
        initial: topic.draft,
        categories: _categories(all),
        taken: {
          for (final g in all)
            if (g.id != topic.id) titleKey(g.title),
        },
      );
      if (draft != null) await repo.update(topic.id, draft);
    } else if (pick == 'hapus') {
      final ok = await confirm(
        context,
        title: 'Hapus materi?',
        message: '"${topic.title}" beserta contoh dan soalnya akan dihapus.',
        confirmLabel: 'Hapus',
        destructive: true,
      );
      if (!ok || !mounted) return;
      context.pop();
      await repo.delete(topic.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics = ref.watch(courseGrammarProvider(widget.courseId));
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final lang = Language.of(course?.language ?? Language.other);
    // Urutannya sama dengan di daftar: per kategori.
    final all = [
      for (final g in groupByCategory(
        topics.value ?? const <GrammarTopic>[],
        (g) => g.category,
      ))
        ...g.items,
    ];
    final at = all.indexWhere((g) => g.id == _id);
    return Scaffold(
      appBar: AppBar(
        title: at < 0 || all.length < 2
            ? null
            : Text('${at + 1} dari ${all.length}'),
        actions: [
          if (at >= 0)
            IconButton(
              tooltip: 'Menu materi',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => _menu(all[at], all, lang),
            ),
        ],
      ),
      bottomNavigationBar: at < 0 || all[at].draft.questions.isEmpty
          ? null
          : BottomBar(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.s4),
                  child: FilledButton(
                    onPressed: () {
                      final d = all[at].draft;
                      startQuiz(
                        context,
                        title: 'Latihan',
                        language: lang,
                        build: (rng) =>
                            grammarQuiz([d], rng, max: d.questions.length),
                      );
                    },
                    child: Text(
                      'Latihan · ${all[at].draft.questions.length} soal',
                    ),
                  ),
                ),
              ),
            ),
      body: AsyncView(
        value: topics,
        data: (_) => at < 0
            ? const EmptyView(
                icon: Icons.search_off,
                title: 'Materi tidak ditemukan',
              )
            : _content(context, all, at, lang),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    List<GrammarTopic> all,
    int at,
    Language lang,
  ) {
    final t = Theme.of(context).textTheme;
    final d = all[at].draft;
    final lines = explanationLines(d.explanation).toList();
    Widget neighbor(int i, String label, IconData icon) => ListGroupRow(
      icon: icon,
      color: HafalinColors.tileGray,
      title: all[i].title,
      subtitle: label,
      onTap: () => setState(() => _id = all[i].id),
    );
    return ListView(
      // Mulai dari atas lagi setiap ganti materi.
      key: ValueKey(_id),
      padding: EdgeInsets.fromLTRB(
        Dimens.s5,
        Dimens.s2,
        Dimens.s5,
        MediaQuery.paddingOf(context).bottom + Dimens.s8,
      ),
      children: [
        StudyHeading(title: d.title, level: d.level, category: d.category),
        const SizedBox(height: Dimens.s4),
        if (lines.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(Dimens.s4),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(Dimens.groupRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.s2,
              children: [
                for (final line in lines)
                  line.bullet
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: Dimens.s5,
                              child: Text('•', style: t.bodyLarge),
                            ),
                            Expanded(child: MarkedText(line.text)),
                          ],
                        )
                      : MarkedText(line.text),
              ],
            ),
          ),
        if (d.examples.isNotEmpty) ...[
          const SizedBox(height: Dimens.s5),
          const SectionLabel('Contoh'),
          ListGroup(
            indent: Dimens.s4,
            children: [for (final e in d.examples) _ExampleRow(e, lang)],
          ),
          if (canSpeak(lang)) ...[
            const SizedBox(height: Dimens.s3),
            ListGroup(
              children: [
                ListGroupRow(
                  icon: Icons.mic_rounded,
                  color: HafalinColors.tilePurple,
                  title: 'Ucapkan contoh',
                  subtitle: 'Baca kalimatnya, lalu lihat nilainya',
                  onTap: () => startSpeaking(
                    context,
                    language: lang,
                    items: [
                      for (final e in d.examples)
                        SpeakItem(
                          plainText(e.sentence),
                          meaning: plainText(e.meaning),
                          sentence: true,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
        if (d.questions.isEmpty) ...[
          const SizedBox(height: Dimens.s5),
          ListGroup(
            children: [
              ListGroupRow(
                icon: Icons.quiz_rounded,
                color: HafalinColors.tileOrange,
                title: 'Belum ada soal',
                subtitle: 'Minta AI membuat soal dari materi ini',
                onTap: () => copyQuestionsPrompt(context, lang, [d]),
              ),
            ],
          ),
        ],
        if (all.length > 1) ...[
          const SizedBox(height: Dimens.s8),
          ListGroup(
            children: [
              if (at + 1 < all.length)
                neighbor(
                  at + 1,
                  'Materi berikutnya',
                  Icons.arrow_forward_rounded,
                ),
              if (at > 0)
                neighbor(at - 1, 'Materi sebelumnya', Icons.arrow_back_rounded),
            ],
          ),
        ],
      ],
    );
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow(this.example, this.language);
  final GrammarExample example;
  final Language language;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s4,
        Dimens.s3,
        Dimens.s1,
        Dimens.s3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MarkedText(example.sentence, rtl: language.rtl),
                if (example.meaning.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    plainText(example.meaning),
                    style: t.bodyMedium?.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SpeakButton(
            text: plainText(example.sentence),
            language: language,
            size: 22,
          ),
        ],
      ),
    );
  }
}
