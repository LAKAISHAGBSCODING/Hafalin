import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/import_parser.dart';
import '../../domain/language.dart';
import '../../domain/text_utils.dart';
import 'course_providers.dart';
import 'word_form.dart';

/// Kelola Kata: cari, tambah, ubah, hapus.
class ManageWordsPage extends ConsumerStatefulWidget {
  const ManageWordsPage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<ManageWordsPage> createState() => _ManageWordsPageState();
}

class _ManageWordsPageState extends ConsumerState<ManageWordsPage> {
  String _query = '';

  bool get _rtl {
    final c = ref.read(courseProvider(widget.courseId)).value;
    return c != null && Language.of(c.language).rtl;
  }

  Future<List<String>> _categories() =>
      ref.read(wordRepoProvider).categories(widget.courseId);

  Future<void> _add() async {
    final categories = await _categories();
    if (!mounted) return;
    final draft = await showWordForm(
      context,
      rtl: _rtl,
      categories: categories,
    );
    if (draft == null) return;
    final existing = await ref
        .read(wordRepoProvider)
        .existingPairs(widget.courseId);
    if (existing.containsKey(pairKey(draft.indonesian, draft.foreign))) {
      if (mounted) showMessage(context, 'Kata itu sudah ada.');
      return;
    }
    await ref.read(wordRepoProvider).add(widget.courseId, draft);
    ref.read(refreshTickProvider.notifier).bump();
  }

  Future<void> _edit(Word w) async {
    final categories = await _categories();
    if (!mounted) return;
    final draft = await showWordForm(
      context,
      word: w,
      rtl: _rtl,
      categories: categories,
    );
    if (draft == null) return;
    await ref.read(wordRepoProvider).updateContent(w.id, draft);
  }

  Future<void> _delete(Word w) async {
    final ok = await confirm(
      context,
      title: 'Hapus kata?',
      message:
          '"${w.indonesian} – ${w.foreign}" beserta riwayatnya akan dihapus.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(wordRepoProvider).delete(w.id);
    ref.read(refreshTickProvider.notifier).bump();
  }

  Future<void> _menu(Word w) async {
    final pick = await showActions<String>(
      context,
      title: '${w.indonesian} – ${w.foreign}',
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
    if (pick == 'ubah') await _edit(w);
    if (pick == 'hapus') await _delete(w);
  }

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(courseWordsProvider(widget.courseId));
    final rtl = _rtl;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kata')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: context.colors.primary,
        foregroundColor: context.colors.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah kata'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              0,
              Dimens.s5,
              Dimens.s3,
            ),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari kata atau kategori',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = normalizeAnswer(v)),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: words,
              data: (list) {
                final filtered = _query.isEmpty
                    ? list
                    : list.where((w) {
                        final hay = normalizeAnswer(
                          '${w.indonesian} ${w.foreign} ${w.mnemonic} '
                          '${w.reading} ${w.note} ${w.category}',
                        );
                        return hay.contains(_query);
                      }).toList();
                if (list.isEmpty) {
                  return const EmptyView(
                    icon: Icons.edit_note_outlined,
                    title: 'Belum ada kata',
                    message:
                        'Tambah kata satu per satu, atau lewat menu '
                        'Tambah dari file.',
                  );
                }
                if (filtered.isEmpty) {
                  return const EmptyView(
                    icon: Icons.search_off,
                    title: 'Tidak ada yang cocok',
                  );
                }
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    Dimens.s5,
                    0,
                    Dimens.s5,
                    MediaQuery.paddingOf(context).bottom + 88,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final w = filtered[i];
                    return GroupedItem(
                      index: i,
                      count: filtered.length,
                      indent: 56,
                      child: ListTile(
                        title: Text(w.indonesian),
                        subtitle: Text(
                          w.category.isEmpty
                              ? w.foreign
                              : '${w.foreign} · ${w.category}',
                          textDirection: rtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                        ),
                        leading: Icon(
                          w.memorized
                              ? Icons.check_circle_outline
                              : Icons.circle_outlined,
                          color: w.memorized
                              ? context.colors.success
                              : context.colors.textSecondary,
                          semanticLabel: w.memorized
                              ? 'Sudah hafal'
                              : 'Belum hafal',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.more_horiz_rounded),
                          tooltip: 'Menu kata',
                          onPressed: () => _menu(w),
                        ),
                        onTap: () => _edit(w),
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
