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
import '../study/study_service.dart';
import 'course_providers.dart';

/// Daftar Belum Hafal dan Sudah Hafal dalam dua tab.
class WordListsPage extends ConsumerWidget {
  const WordListsPage({super.key, required this.courseId, this.initialTab = 0});

  final int courseId;
  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(course?.name ?? ''),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Belum Hafal (${unlearned.length})'),
              Tab(text: 'Sudah Hafal (${memorized.length})'),
            ],
          ),
        ),
        body: AsyncView(
          value: words,
          data: (_) => TabBarView(
            children: [
              unlearned.isEmpty
                  ? const EmptyView(
                      icon: Icons.check_circle_outline,
                      title: 'Tidak ada kata Belum Hafal',
                    )
                  : ListView.builder(
                      padding: _pad(context),
                      itemCount: unlearned.length,
                      itemBuilder: (_, i) => ListTile(
                        title: Text(unlearned[i].indonesian),
                        subtitle: Text(
                          unlearned[i].foreign,
                          textDirection: rtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                        ),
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
                      itemBuilder: (_, i) =>
                          _MemorizedTile(word: memorized[i], rtl: rtl),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  EdgeInsets _pad(BuildContext context) => EdgeInsets.fromLTRB(
    Dimens.s2,
    Dimens.s2,
    Dimens.s2,
    MediaQuery.paddingOf(context).bottom + Dimens.s6,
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
      trailing: IconButton(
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
    );
  }
}
