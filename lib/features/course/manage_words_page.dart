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

  Future<void> _add() async {
    final draft = await showWordForm(context, rtl: _rtl);
    if (draft == null) return;
    final existing = await ref
        .read(wordRepoProvider)
        .existingPairs(widget.courseId);
    if (existing.contains(pairKey(draft.indonesian, draft.foreign))) {
      if (mounted) showMessage(context, 'Kata itu sudah ada.');
      return;
    }
    await ref.read(wordRepoProvider).add(widget.courseId, draft);
    ref.read(refreshTickProvider.notifier).bump();
  }

  Future<void> _edit(Word w) async {
    final draft = await showWordForm(context, word: w, rtl: _rtl);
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

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(courseWordsProvider(widget.courseId));
    final rtl = _rtl;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kata')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: context.colors.surface,
        foregroundColor: context.colors.primary,
        elevation: 1,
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
                hintText: 'Cari kata',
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
                          '${w.reading}',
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
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    Dimens.s3,
                    0,
                    Dimens.s3,
                    MediaQuery.paddingOf(context).bottom + 88,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: context.colors.border),
                  itemBuilder: (_, i) {
                    final w = filtered[i];
                    return ListTile(
                      title: Text(w.indonesian),
                      subtitle: Text(
                        w.foreign,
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
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        tooltip: 'Menu kata',
                        onSelected: (v) =>
                            v == 'ubah' ? _edit(w) : _delete(w),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                          PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                        ],
                      ),
                      onTap: () => _edit(w),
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
