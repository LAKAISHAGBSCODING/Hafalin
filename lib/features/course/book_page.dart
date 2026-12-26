import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/categories.dart';
import '../../domain/language.dart';
import '../search/word_sheet.dart';
import '../session/word_info.dart';
import 'course_providers.dart';

/// Buku Kata: baca semua kata atau kalimat per kategori seperti buku catatan.
/// Tidak ada soal dan tidak mengubah status kata.
class BookPage extends ConsumerStatefulWidget {
  const BookPage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<BookPage> createState() => _BookPageState();
}

class _BookPageState extends ConsumerState<BookPage> {
  bool _sentences = false;

  /// Kunci kategori yang dibaca. Null berarti semua.
  String? _only;

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId));
    return Scaffold(
      appBar: AppBar(title: const Text('Buku Kata')),
      body: AsyncView(
        value: words,
        data: (list) {
          if (course == null) return const LoadingView();
          return _content(context, list, Language.of(course.language));
        },
      ),
    );
  }

  Widget _content(BuildContext context, List<Word> list, Language lang) {
    final all = groupByCategory(list, (w) => w.category);
    // Kategori terpilih bisa hilang setelah katanya diubah dari sini.
    final only = all.any((g) => g.key == _only) ? _only : null;
    final withSentence = list.where((w) => w.example.isNotEmpty);
    final groups = [
      for (final g in groupByCategory(
        _sentences ? withSentence : list,
        (w) => w.category,
      ))
        if (only == null || g.key == only) g,
    ];
    // Satu daftar datar supaya baris di luar layar tidak ikut dibangun.
    final rows = <({CategoryGroup<Word> group, int index})>[
      for (final g in groups)
        for (var i = all.length > 1 ? -1 : 0; i < g.items.length; i++)
          (group: g, index: i),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s5,
            Dimens.s1,
            Dimens.s5,
            Dimens.s2,
          ),
          child: Segments<bool>(
            values: const [false, true],
            selected: _sentences,
            label: (v) => v
                ? 'Kalimat (${withSentence.length})'
                : 'Kata (${list.length})',
            onSelected: (v) => setState(() => _sentences = v),
          ),
        ),
        if (all.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Dimens.s5),
            child: Row(
              children: [
                for (final (key, label) in [
                  (null, 'Semua'),
                  for (final g in all) (g.key, g.label),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: Dimens.s2),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: key == only,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _only = key),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: rows.isEmpty
              ? EmptyView(
                  icon: Icons.menu_book_outlined,
                  title: _sentences ? 'Belum ada kalimat' : 'Belum ada kata',
                  message: _sentences
                      ? 'Kalimat diambil dari kolom Contoh Kalimat.'
                      : 'Tambahkan kata dulu lewat Kelola Kata.',
                )
              : ListView.builder(
                  // Mulai dari atas lagi setiap ganti isi.
                  key: ValueKey((_sentences, only)),
                  padding: EdgeInsets.fromLTRB(
                    Dimens.s5,
                    Dimens.s2,
                    Dimens.s5,
                    MediaQuery.paddingOf(context).bottom + Dimens.s6,
                  ),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final (:group, :index) = rows[i];
                    if (index < 0) {
                      return Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : Dimens.s5),
                        child: SectionLabel(
                          '${group.label} · ${group.items.length}',
                        ),
                      );
                    }
                    return GroupedItem(
                      index: index,
                      count: group.items.length,
                      child: _Entry(
                        word: group.items[index],
                        language: lang,
                        sentence: _sentences,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Satu baris buku. Ketuk untuk membuka detail katanya.
class _Entry extends StatelessWidget {
  const _Entry({
    required this.word,
    required this.language,
    required this.sentence,
  });
  final Word word;
  final Language language;
  final bool sentence;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final muted = t.bodySmall?.copyWith(color: c.textSecondary);
    final foreign = sentence ? word.example : word.foreign;
    final meaning = sentence ? word.exampleMeaning : word.indonesian;
    final extra = sentence
        ? '${word.foreign} = ${word.indonesian}'
        : word.reading;
    return InkWell(
      onTap: () => showWordSheet(context, word.id),
      child: Padding(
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    foreign,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                    textDirection: language.rtl
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                  if (meaning.isNotEmpty) Text(meaning, style: t.bodyMedium),
                  if (extra.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(extra, style: muted),
                  ],
                  if (!sentence && word.mnemonic.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('Mirip: ${word.mnemonic}', style: muted),
                  ],
                ],
              ),
            ),
            SpeakButton(text: foreign, language: language, size: 22),
          ],
        ),
      ),
    );
  }
}
