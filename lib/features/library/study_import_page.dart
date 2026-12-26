import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/study_import.dart';
import '../course/import_widgets.dart';

/// Impor grammar atau percakapan dari file: langkah AI, pratinjau, lalu
/// simpan.
class StudyImportPage<T> extends ConsumerStatefulWidget {
  const StudyImportPage({
    super.key,
    required this.title,
    required this.noun,
    required this.parse,
    required this.save,
    required this.describe,
    required this.onCopyPrompt,
    required this.template,
    required this.templateNote,
    this.extra,
  });
  final String title;

  /// "materi" atau "percakapan".
  final String noun;
  final Future<StudyImport<T>> Function(List<List<String>> rows) parse;
  final Future<void> Function(List<T> added, List<({int id, T draft})> updates)
  save;

  /// Satu baris keterangan di pratinjau.
  final String Function(T) describe;
  final VoidCallback? onCopyPrompt;
  final ImportTemplate template;
  final String templateNote;

  /// Baris tambahan di kelompok AI.
  final Widget? extra;

  @override
  ConsumerState<StudyImportPage<T>> createState() => _StudyImportPageState<T>();
}

class _StudyImportPageState<T> extends ConsumerState<StudyImportPage<T>> {
  PickedRows? _file;
  StudyImport<T>? _preview;
  bool _busy = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final file = await pickRows(
        context,
        ref,
        dialogTitle: 'Pilih file ${widget.noun}',
      );
      if (file == null) return;
      final preview = file.error != null
          ? StudyImport<T>(fatalError: file.error)
          : await widget.parse(file.rows);
      if (!mounted) return;
      setState(() {
        _file = file;
        _preview = preview;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final added = _preview!.ready;
    var updates = _preview!.updates;
    if (updates.isNotEmpty) {
      final update = await showAlert(
        context,
        title: 'Perbarui ${updates.length} ${widget.noun} lama?',
        message:
            'Isinya diganti dengan isi dari file. Bagian yang kosong di file '
            'tidak menghapus isi lama.',
        confirmLabel: 'Perbarui',
        cancelLabel: 'Lewati',
      );
      if (update == null || !mounted) return;
      if (!update) updates = const [];
      if (added.isEmpty && updates.isEmpty) return;
    }
    setState(() => _busy = true);
    try {
      await widget.save(added, updates);
      if (!mounted) return;
      showMessage(
        context,
        [
          if (added.isNotEmpty) '${added.length} ${widget.noun} ditambahkan',
          if (updates.isNotEmpty) '${updates.length} ${widget.noun} diperbarui',
        ].join(', '),
      );
      context.pop();
    } catch (e) {
      if (mounted) showMessage(context, 'Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = _preview;
    final count = (p?.ready.length ?? 0) + (p?.updates.length ?? 0);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(Dimens.s5),
        children: [
          const SectionLabel('Dengan bantuan AI'),
          ListGroup(
            children: [
              ListGroupRow(
                icon: Icons.auto_awesome_rounded,
                color: HafalinColors.tilePurple,
                title: '1. Salin prompt AI',
                subtitle: 'Lalu tempel ke ChatGPT atau Claude',
                onTap: widget.onCopyPrompt,
              ),
              ListGroupRow(
                icon: Icons.upload_file_rounded,
                title: p == null ? '2. Pilih file hasilnya' : '2. Ganti file',
                subtitle: 'File .csv atau .xlsx dari AI',
                onTap: _busy ? null : _pick,
              ),
              ?widget.extra,
            ],
          ),
          if (p != null) ...[
            const SizedBox(height: Dimens.s4),
            StudyPreview<T>(
              fileName: _file!.name,
              checkLetters: _file!.checkLetters,
              noun: widget.noun,
              preview: p,
              describe: widget.describe,
            ),
          ],
          const SizedBox(height: Dimens.s6),
          const SectionLabel('Isi sendiri di Excel'),
          ListGroup(
            children: [
              ListGroupRow(
                icon: Icons.download_rounded,
                color: HafalinColors.tileGreen,
                title: 'Unduh template',
                subtitle: 'Isi, simpan, lalu pilih filenya di atas',
                onTap: () =>
                    downloadTemplate(context, ref, template: widget.template),
              ),
            ],
          ),
          const SizedBox(height: Dimens.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.s1),
            child: Text(widget.templateNote, style: t.bodySmall),
          ),
        ],
      ),
      bottomNavigationBar: p == null
          ? null
          : BottomBar(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.s4),
                  child: FilledButton(
                    onPressed: _busy || count == 0 ? null : _save,
                    child: Text(
                      count == 0
                          ? 'Tidak ada yang baru'
                          : 'Simpan $count ${widget.noun}',
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Pratinjau: isi baru, isi lama yang berubah, dan baris bermasalah.
class StudyPreview<T> extends StatelessWidget {
  const StudyPreview({
    super.key,
    required this.fileName,
    required this.checkLetters,
    required this.noun,
    required this.preview,
    required this.describe,
  });
  final String fileName;
  final bool checkLetters;
  final String noun;
  final StudyImport<T> preview;
  final String Function(T) describe;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final p = preview;
    Widget line(IconData icon, Color color, String text, {TextStyle? style}) =>
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: Dimens.s2),
            Expanded(child: Text(text, style: style ?? t.titleSmall)),
          ],
        );
    Widget item(T d) => Padding(
      padding: const EdgeInsets.only(left: Dimens.s8, top: Dimens.s1),
      child: Text(describe(d), style: t.bodySmall),
    );
    const gap = SizedBox(height: Dimens.s3);
    if (!p.ok) {
      return SurfaceBox(
        child: line(
          Icons.error_outline,
          c.error,
          'File tidak bisa dipakai. ${p.fatalError}',
          style: t.bodyMedium,
        ),
      );
    }
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(fileName, style: t.bodySmall),
          const SizedBox(height: Dimens.s2),
          line(
            Icons.check_circle_outline,
            c.success,
            '${p.ready.length} $noun siap masuk',
          ),
          for (final d in p.ready) item(d),
          if (p.updates.isNotEmpty) ...[
            gap,
            line(
              Icons.sync_rounded,
              c.primary,
              '${p.updates.length} $noun lama punya isi baru',
            ),
            for (final u in p.updates) item(u.draft),
          ],
          if (checkLetters) ...[
            gap,
            Text(
              notUtf8Warning,
              style: t.bodyMedium?.copyWith(color: c.warning),
            ),
          ],
          if (p.issues.isNotEmpty) ...[
            gap,
            line(
              Icons.warning_amber_rounded,
              c.warning,
              '${p.issues.length} baris bermasalah',
            ),
            for (final i in p.issues)
              Padding(
                padding: const EdgeInsets.only(top: Dimens.s1),
                child: Text('Baris ${i.row}: ${i.reason}', style: t.bodySmall),
              ),
          ],
        ],
      ),
    );
  }
}
