import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/language.dart';
import '../../domain/word_search.dart';
import '../home/home_providers.dart';
import 'word_sheet.dart';

final _allWordsProvider = StreamProvider.autoDispose<List<Word>>(
  (ref) => ref.watch(wordRepoProvider).watchAll(),
);

/// Cari kata di semua pembelajaran, dari bahasa Indonesia atau bahasa asing.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const _limit = 100;
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  List<Word> _find(List<Word> words) {
    final hits = <(int, int, Word)>[];
    for (final (i, w) in words.indexed) {
      final rank = searchRank(_input.text, [w.foreign, w.indonesian]);
      if (rank != null) hits.add((rank, i, w));
    }
    hits.sort((a, b) {
      final r = a.$1.compareTo(b.$1);
      return r != 0 ? r : a.$2.compareTo(b.$2);
    });
    return [for (final h in hits) h.$3];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final courses = {
      for (final s in ref.watch(courseSummariesProvider).value ?? const [])
        s.course.id as int: s.course as Course,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Kata')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s1,
              Dimens.s5,
              Dimens.s3,
            ),
            child: TextField(
              controller: _input,
              autofocus: true,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Kata asing atau artinya',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _input.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Kosongkan',
                        icon: Icon(
                          Icons.cancel_rounded,
                          size: 20,
                          color: c.textSecondary,
                        ),
                        onPressed: () => setState(_input.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: ref.watch(_allWordsProvider),
              data: (words) {
                if (searchKey(_input.text).isEmpty) {
                  return EmptyView(
                    icon: Icons.search_rounded,
                    title: 'Cari di semua pembelajaran',
                    message: '${words.length} kata tersimpan.',
                  );
                }
                final hits = _find(words);
                if (hits.isEmpty) {
                  return const EmptyView(
                    icon: Icons.search_off_rounded,
                    title: 'Tidak ketemu',
                    message: 'Coba potongan kata yang lebih pendek.',
                  );
                }
                final shown = hits.take(_limit).toList();
                return ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(
                    left: Dimens.s5,
                    right: Dimens.s5,
                    bottom: MediaQuery.paddingOf(context).bottom + Dimens.s6,
                  ),
                  itemCount: shown.length + 1,
                  itemBuilder: (_, i) {
                    if (i == shown.length) {
                      return Padding(
                        padding: const EdgeInsets.all(Dimens.s4),
                        child: Text(
                          hits.length > _limit
                              ? '$_limit dari ${hits.length} hasil. Ketik '
                                    'lebih lengkap untuk menyaring.'
                              : '${hits.length} hasil',
                          style: t.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    final w = shown[i];
                    final course = courses[w.courseId];
                    final rtl =
                        course != null && Language.of(course.language).rtl;
                    return GroupedItem(
                      index: i,
                      count: shown.length,
                      child: ListTile(
                        title: Text(
                          w.foreign,
                          textDirection: rtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: t.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          course == null
                              ? w.indonesian
                              : '${w.indonesian} · ${course.name}',
                        ),
                        trailing: w.memorized
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: c.success,
                                semanticLabel: 'Sudah hafal',
                              )
                            : null,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          showWordSheet(context, w.id);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
