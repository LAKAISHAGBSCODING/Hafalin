import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/categories.dart';
import '../../domain/levels.dart';
import '../../domain/word_search.dart';

/// Satu baris di daftar grammar atau percakapan.
class StudyEntry {
  const StudyEntry({
    required this.id,
    required this.title,
    required this.summary,
    required this.level,
    required this.category,
    required this.searchText,
    this.info = '',
  });
  final int id;
  final String title;
  final String summary;
  final String level;
  final String category;
  final String searchText;

  /// Keterangan kecil, misalnya "5 soal".
  final String info;
}

/// Label kecil untuk level.
class LevelTag extends StatelessWidget {
  const LevelTag(this.level, {super.key});
  final String level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Dimens.s2, vertical: 2),
    decoration: BoxDecoration(
      color: context.colors.fill,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(level, style: Theme.of(context).textTheme.labelSmall),
  );
}

/// Judul halaman materi atau percakapan, dengan level dan kategorinya.
class StudyHeading extends StatelessWidget {
  const StudyHeading({
    super.key,
    required this.title,
    required this.level,
    required this.category,
  });
  final String title;
  final String level;
  final String category;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.headlineMedium),
        if (level.isNotEmpty || category.isNotEmpty) ...[
          const SizedBox(height: Dimens.s2),
          Wrap(
            spacing: Dimens.s2,
            runSpacing: Dimens.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (level.isNotEmpty) LevelTag(levelLabel(level)),
              if (category.isNotEmpty) Text(category, style: t.bodySmall),
            ],
          ),
        ],
      ],
    );
  }
}

/// Daftar yang bisa dicari, disaring per level, dan dikelompokkan per
/// kategori.
class StudyList extends StatefulWidget {
  const StudyList({
    super.key,
    required this.entries,
    required this.searchHint,
    required this.onOpen,
    required this.header,
  });
  final List<StudyEntry> entries;
  final String searchHint;
  final ValueChanged<int> onOpen;

  /// Tombol di atas daftar, sesuai isi yang sedang tampil.
  final Widget? Function(Set<int> shown) header;

  @override
  State<StudyList> createState() => _StudyListState();
}

class _StudyListState extends State<StudyList> {
  String _query = '';
  String? _level;

  @override
  Widget build(BuildContext context) {
    final all = widget.entries;
    final levels = {
      for (final e in all)
        if (e.level.isNotEmpty) e.level,
    }.toList()..sort();
    // Level terpilih bisa hilang setelah isinya diubah atau dihapus.
    final level = levels.contains(_level) ? _level : null;
    final shown = [
      for (final e in all)
        if ((level == null || e.level == level) &&
            (_query.isEmpty || searchKey(e.searchText).contains(_query)))
          e,
    ];
    final groups = groupByCategory(shown, (e) => e.category);
    final labeled = groups.length > 1 || groups.any((g) => g.name.isNotEmpty);
    final rows = <({CategoryGroup<StudyEntry> group, int index})>[
      for (final g in groups)
        for (var i = labeled ? -1 : 0; i < g.items.length; i++)
          (group: g, index: i),
    ];
    final header = widget.header({for (final e in shown) e.id});
    final top = header == null ? 0 : 1;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Dimens.s5, 0, Dimens.s5, 0),
          child: TextField(
            decoration: searchDecoration(context, widget.searchHint),
            onChanged: (v) => setState(() => _query = searchKey(v)),
          ),
        ),
        if (levels.length > 1)
          SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                Dimens.s5,
                Dimens.s2,
                Dimens.s3,
                0,
              ),
              child: Row(
                children: [
                  for (final v in [null, ...levels])
                    Padding(
                      padding: const EdgeInsets.only(right: Dimens.s2),
                      child: ChoiceChip(
                        label: Text(v ?? 'Semua level'),
                        selected: v == level,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _level = v),
                      ),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: Dimens.s3),
        Expanded(
          child: shown.isEmpty
              ? const EmptyView(
                  icon: Icons.search_off,
                  title: 'Tidak ada yang cocok',
                )
              : ListView.builder(
                  key: ValueKey(level),
                  padding: EdgeInsets.fromLTRB(
                    Dimens.s5,
                    0,
                    Dimens.s5,
                    MediaQuery.paddingOf(context).bottom + 88,
                  ),
                  itemCount: rows.length + top,
                  itemBuilder: (_, i) {
                    if (i < top) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: Dimens.s5),
                        child: header,
                      );
                    }
                    final (:group, :index) = rows[i - top];
                    if (index < 0) {
                      return Padding(
                        padding: EdgeInsets.only(top: i == top ? 0 : Dimens.s5),
                        child: SectionLabel(
                          '${group.label} · ${group.items.length}',
                        ),
                      );
                    }
                    final e = group.items[index];
                    return GroupedItem(
                      index: index,
                      count: group.items.length,
                      child: _Row(e, onTap: () => widget.onOpen(e.id)),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.entry, {required this.onTap});
  final StudyEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final e = entry;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Dimens.s4,
          Dimens.s3,
          Dimens.s3,
          Dimens.s3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (e.summary.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      e.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall,
                    ),
                  ],
                  if (e.level.isNotEmpty || e.info.isNotEmpty) ...[
                    const SizedBox(height: Dimens.s2),
                    Wrap(
                      spacing: Dimens.s2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (e.level.isNotEmpty) LevelTag(e.level),
                        if (e.info.isNotEmpty) Text(e.info, style: t.bodySmall),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Dimens.s2),
            Icon(
              Icons.chevron_right_rounded,
              color: c.textSecondary.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pilihan level dan kategori di form.
class LevelCategoryFields extends StatelessWidget {
  const LevelCategoryFields({
    super.key,
    required this.level,
    required this.onLevel,
    required this.category,
    required this.categories,
    required this.hint,
  });
  final String level;
  final ValueChanged<String> onLevel;
  final TextEditingController category;
  final List<String> categories;
  final String hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionLabel('Level'),
      ChoiceChips<String>(
        options: {'', ...levels.keys, level}.toList(),
        selected: level,
        label: (v) => v.isEmpty ? 'Tanpa' : v,
        onSelected: onLevel,
      ),
      const SizedBox(height: Dimens.s3),
      TextField(
        controller: category,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Kategori (opsional)',
          hintText: hint,
        ),
      ),
      if (categories.isNotEmpty) ...[
        const SizedBox(height: Dimens.s2),
        ListenableBuilder(
          listenable: category,
          builder: (_, _) => ChoiceChips<String>(
            options: categories,
            selected: categories.firstWhere(
              (x) => categoryKey(x) == categoryKey(category.text),
              orElse: () => '',
            ),
            label: (x) => x,
            onSelected: (x) => category.text = x,
          ),
        ),
      ],
    ],
  );
}

/// Kerangka form satu halaman penuh: Simpan di kanan atas, dan keluar dengan
/// perubahan yang belum disimpan harus lewat konfirmasi.
class StudyFormFrame extends StatelessWidget {
  const StudyFormFrame({
    super.key,
    required this.title,
    required this.error,
    required this.changed,
    required this.onSave,
    required this.children,
  });
  final String title;
  final String? error;
  final bool Function() changed;
  final VoidCallback onSave;
  final List<Widget> children;

  Future<void> _close(BuildContext context) async {
    if (changed()) {
      final ok = await confirm(
        context,
        title: 'Buang perubahan?',
        message: 'Tulisanmu di halaman ini belum disimpan.',
        confirmLabel: 'Buang',
        destructive: true,
      );
      if (!ok) return;
    }
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _close(context);
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          TextButton(
            style: TextButton.styleFrom(backgroundColor: Colors.transparent),
            onPressed: onSave,
            child: const Text('Simpan'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Di luar daftar supaya terlihat dari posisi gulir mana pun.
          if (error != null)
            Container(
              width: double.infinity,
              color: context.colors.tint(context.colors.error),
              padding: const EdgeInsets.symmetric(
                horizontal: Dimens.s5,
                vertical: Dimens.s3,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 20,
                    color: context.colors.error,
                  ),
                  const SizedBox(width: Dimens.s2),
                  Expanded(
                    child: Text(
                      error!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            // Bukan ListView: kolom di luar layar tidak boleh dibuang.
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                Dimens.s5,
                Dimens.s4,
                Dimens.s5,
                MediaQuery.paddingOf(context).bottom + Dimens.s8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Satu kelompok kolom di form dengan nomor dan tombol hapus.
class FormBlock extends StatelessWidget {
  const FormBlock({
    super.key,
    required this.title,
    required this.onRemove,
    required this.children,
  });
  final String title;
  final VoidCallback onRemove;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.labelMedium),
          ),
          IconButton(
            tooltip: 'Hapus $title',
            icon: const Icon(Icons.remove_circle_outline, size: 22),
            onPressed: onRemove,
          ),
        ],
      ),
      for (final (i, w) in children.indexed) ...[
        if (i > 0) const SizedBox(height: Dimens.s2),
        w,
      ],
    ],
  );
}
