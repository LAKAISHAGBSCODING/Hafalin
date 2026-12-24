import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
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
      final picked = await pickImportFile(
        context,
        ref,
        existingPairs: existing,
      );
      if (picked != null) setState(() => _picked = picked);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final words = _picked?.preview.ready ?? const [];
    if (words.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(wordRepoProvider).addAll(widget.courseId, words);
      ref.read(refreshTickProvider.notifier).bump();
      if (!mounted) return;
      showMessage(context, '${words.length} kata ditambahkan.');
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
    final picked = _picked;
    final count = picked?.preview.ready.length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah dari file')),
      body: ListView(
        padding: const EdgeInsets.all(Dimens.s5),
        children: [
          Text(
            'Kata baru ditambahkan di akhir. Kata yang sudah ada beserta '
            'progresnya tidak berubah. Pasangan yang sudah ada dilewati.',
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
              TextButton.icon(
                onPressed: () => downloadTemplate(context, ref),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Unduh template'),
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
                    onPressed: _busy || count == 0 ? null : _save,
                    child: Text(
                      count == 0 ? 'Tidak ada kata baru' : 'Simpan $count kata',
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
