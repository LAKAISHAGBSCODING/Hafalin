import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/import_parser.dart';
import '../../domain/language.dart';
import 'course_providers.dart';
import 'import_widgets.dart';

/// Tambah kata dari file ke pembelajaran yang sudah ada. Kata lama dan
/// progresnya tetap.
class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  PickedImport? _picked;
  bool _busy = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final existing = await ref
          .read(wordRepoProvider)
          .existingPairs(widget.courseId);
      if (!mounted) return;
      final picked = await pickImportFile(context, ref, existing: existing);
      if (picked != null) setState(() => _picked = picked);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final words = _picked?.preview.ready ?? const <WordDraft>[];
    var updates = _picked?.preview.updates ?? const <WordUpdate>[];
    if (words.isEmpty && updates.isEmpty) return;
    if (updates.isNotEmpty) {
      final update = await _askUpdate(updates.length);
      if (update == null || !mounted) return;
      if (!update) updates = const [];
      if (words.isEmpty && updates.isEmpty) return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(wordRepoProvider)
          .applyImport(widget.courseId, words, updates);
      ref.read(refreshTickProvider.notifier).bump();
      if (!mounted) return;
      showMessage(
        context,
        [
          if (words.isNotEmpty) '${words.length} kata ditambahkan',
          if (updates.isNotEmpty) '${updates.length} kata diperbarui',
        ].join(', '),
      );
      context.pop();
    } catch (e) {
      if (mounted) showMessage(context, 'Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// True: perbarui kata lama, false: lewati, null: batal menyimpan.
  Future<bool?> _askUpdate(int n) => showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Perbarui $n kata lama?'),
      content: const Text(
        'Cara Baca, Contoh Kalimat, kata mirip, dan Catatan diganti dengan isi '
        'dari file. Kolom yang kosong di file tidak menghapus isi lama, dan '
        'progres hafalan tidak berubah.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Lewati'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Perbarui'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final picked = _picked;
    final count = picked?.preview.ready.length ?? 0;
    final updates = picked?.preview.updates.length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah dari file')),
      body: ListView(
        padding: const EdgeInsets.all(Dimens.s5),
        children: [
          Text(
            'Kata baru ditambahkan di akhir. Kata yang sudah ada beserta '
            'progresnya aman. Kalau file berisi kata lama dengan isi baru, kamu '
            'bisa memilih untuk memperbaruinya.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: Dimens.s4),
          Wrap(
            spacing: Dimens.s2,
            runSpacing: Dimens.s2,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(picked == null ? 'Pilih file' : 'Ganti file'),
              ),
              ImportHelpButtons(
                language: Language.of(
                  ref.watch(courseProvider(widget.courseId)).value?.language ??
                      Language.other,
                ),
              ),
            ],
          ),
          if (picked != null) ...[
            const SizedBox(height: Dimens.s4),
            ImportPreviewView(picked: picked),
          ],
        ],
      ),
      bottomNavigationBar: picked == null
          ? null
          : Glass(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.s4),
                  child: FilledButton(
                    onPressed: _busy || count + updates == 0 ? null : _save,
                    child: Text(
                      count + updates == 0
                          ? 'Tidak ada yang baru'
                          : 'Simpan ${count + updates} kata',
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
