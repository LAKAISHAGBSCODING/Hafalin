import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/dates.dart';
import '../../domain/language.dart';
import '../search/word_sheet.dart';
import '../session/word_info.dart';
import '../study/study_service.dart';
import 'course_providers.dart';

/// Daftar Belum Hafal, Sudah Hafal, dan kata berbintang dalam tiga tab.
class WordListsPage extends ConsumerStatefulWidget {
  const WordListsPage({super.key, required this.courseId, this.initialTab = 0});

  final int courseId;
  final int initialTab;

  @override
  ConsumerState<WordListsPage> createState() => _WordListsPageState();
}

class _WordListsPageState extends ConsumerState<WordListsPage> {
  late int _tab = widget.initialTab;
  late final _pages = PageController(initialPage: _tab);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _open(int i) {
    final d = Motion.of(context, Motion.page);
    d == Duration.zero
        ? _pages.jumpToPage(i)
        : _pages.animateToPage(i, duration: d, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final courseId = widget.courseId;
    final words = ref.watch(courseWordsProvider(courseId));
    final course = ref.watch(courseProvider(courseId)).value;
    final rtl = course != null && Language.of(course.language).rtl;
    final list = words.value ?? const <Word>[];
    final unlearned = list.where((w) => !w.memorized).toList();
    final memorized = list.where((w) => w.memorized).toList()
      ..sort(
        (a, b) => (a.nextReviewAt ?? DateTime(0)).compareTo(
          b.nextReviewAt ?? DateTime(0),
        ),
      );

    final starred = list.where((w) => w.starred).toList();

    final counts = [unlearned.length, memorized.length, starred.length];
    return Scaffold(
      appBar: AppBar(title: Text(course?.name ?? '')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s1,
              Dimens.s5,
              Dimens.s2,
            ),
            child: Segments<int>(
              values: const [0, 1, 2],
              selected: _tab,
              label: (i) =>
                  '${const ['Belum', 'Hafal', 'Bintang'][i]} (${counts[i]})',
              onSelected: _open,
            ),
          ),
          Expanded(
            child: AsyncView(
              value: words,
              data: (_) => PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _tab = i),
                children: [
                  unlearned.isEmpty
                      ? const EmptyView(
                          icon: Icons.check_circle_outline,
                          title: 'Tidak ada kata Belum Hafal',
                        )
                      : ListView.builder(
                          padding: _pad(context),
                          itemCount: unlearned.length,
                          itemBuilder: (_, i) => GroupedItem(
                            index: i,
                            count: unlearned.length,
                            child: _WordTile(word: unlearned[i], rtl: rtl),
                          ),
                        ),
                  memorized.isEmpty
                      ? const EmptyView(
                          icon: Icons.school_outlined,
                          title: 'Belum ada kata Sudah Hafal',
                          message:
                              'Kata masuk ke sini setelah kamu mengetik '
                              'jawabannya dengan benar tanpa bantuan.',
                        )
                      : ListView.builder(
                          padding: _pad(context),
                          itemCount: memorized.length,
                          itemBuilder: (_, i) => GroupedItem(
                            index: i,
                            count: memorized.length,
                            child: _MemorizedTile(word: memorized[i], rtl: rtl),
                          ),
                        ),
                  starred.isEmpty
                      ? const EmptyView(
                          icon: Icons.star_border_rounded,
                          title: 'Belum ada kata berbintang',
                          message:
                              'Ketuk bintang di kartu atau di daftar ini untuk '
                              'menandai kata yang ingin dilatih lagi.',
                        )
                      : ListView.builder(
                          padding: _pad(context),
                          itemCount: starred.length,
                          itemBuilder: (_, i) => GroupedItem(
                            index: i,
                            count: starred.length,
                            child: _WordTile(word: starred[i], rtl: rtl),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  EdgeInsets _pad(BuildContext context) => EdgeInsets.fromLTRB(
    Dimens.s5,
    Dimens.s2,
    Dimens.s5,
    MediaQuery.paddingOf(context).bottom + Dimens.s6,
  );
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word, required this.rtl});
  final Word word;
  final bool rtl;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: () => showWordSheet(context, word.id),
    title: Text(word.indonesian),
    subtitle: Text(
      word.foreign,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    ),
    trailing: StarButton(wordId: word.id),
  );
}

class _MemorizedTile extends ConsumerWidget {
  const _MemorizedTile({required this.word, required this.rtl});
  final Word word;
  final bool rtl;

  String _when(DateTime? d, DateTime now) {
    if (d == null) return '-';
    final diff = daysBetween(now, d);
    if (diff == 0) return 'hari ini';
    if (diff == 1) return 'besok';
    if (diff == -1) return 'kemarin';
    return DateFormat('d MMM', 'id').format(d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final t = Theme.of(context).textTheme;
    final due = word.nextReviewAt != null && !word.nextReviewAt!.isAfter(now);
    return ListTile(
      isThreeLine: true,
      onTap: () => showWordSheet(context, word.id),
      title: Text(word.indonesian),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            word.foreign,
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          ),
          Text(
            'Level ${word.level} · terakhir diulas '
            '${_when(word.lastReviewedAt ?? word.memorizedAt, now)} · '
            'ulas ${due ? 'sekarang' : _when(word.nextReviewAt, now)}',
            style: t.bodySmall?.copyWith(
              color: due ? context.colors.primary : null,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarButton(wordId: word.id),
          IconButton(
            tooltip: 'Kembalikan ke Belum Hafal',
            icon: const Icon(Icons.undo_rounded),
            onPressed: () async {
              final ok = await confirm(
                context,
                title: 'Kembalikan ke Belum Hafal?',
                message:
                    '"${word.indonesian}" akan dipelajari lagi lewat Hafalin. '
                    'Levelnya kembali ke 0.',
                confirmLabel: 'Kembalikan',
              );
              if (!ok) return;
              await ref.read(studyServiceProvider).demoteManually(word);
              ref.read(refreshTickProvider.notifier).bump();
            },
          ),
        ],
      ),
    );
  }
}
