import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/language.dart';
import 'import_widgets.dart';

/// Tambah Pembelajaran: nama, bahasa, unggah file atau mulai kosong.
class AddCoursePage extends ConsumerStatefulWidget {
  const AddCoursePage({super.key});

  @override
  ConsumerState<AddCoursePage> createState() => _AddCoursePageState();
}

class _AddCoursePageState extends ConsumerState<AddCoursePage> {
  final _name = TextEditingController();
  final _chars = TextEditingController();
  String _lang = 'de';
  PickedImport? _picked;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _chars.dispose();
    super.dispose();
  }

  bool get _nameOk => _name.text.trim().isNotEmpty;

  Future<void> _pick() async {
    final picked = await pickImportFile(context, ref);
    if (picked != null) setState(() => _picked = picked);
  }

  Future<void> _save({required bool withFile}) async {
    if (!_nameOk) {
      showMessage(context, 'Isi nama pembelajaran dulu.');
      return;
    }
    setState(() => _saving = true);
    try {
      final now = ref.read(clockProvider)();
      final id = await ref
          .read(courseRepoProvider)
          .create(
            name: _name.text,
            language: _lang,
            customChars: _lang == Language.other ? _chars.text : '',
            now: now,
          );
      final words = withFile ? (_picked?.preview.ready ?? const []) : const [];
      if (words.isNotEmpty) {
        await ref.read(wordRepoProvider).addAll(id, [...words]);
      }
      ref.read(refreshTickProvider.notifier).bump();
      if (!mounted) return;
      if (words.isNotEmpty) {
        showMessage(context, '${words.length} kata tersimpan.');
      }
      context.go('/beranda/kursus/$id');
    } catch (e) {
      if (mounted) showMessage(context, 'Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final picked = _picked;
    final canImport = picked != null &&
        picked.preview.ok &&
        picked.preview.ready.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Pembelajaran')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          Dimens.s5,
          Dimens.s2,
          Dimens.s5,
          MediaQuery.paddingOf(context).bottom + 96,
        ),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nama',
              hintText: 'Contoh: Jerman A1 Bab 3',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Dimens.s4),
          DropdownButtonFormField<String>(
            initialValue: _lang,
            decoration: const InputDecoration(labelText: 'Bahasa'),
            items: [
              for (final l in Language.all)
                DropdownMenuItem(value: l.code, child: Text(l.name)),
            ],
            onChanged: (v) => setState(() => _lang = v ?? _lang),
          ),
          if (_lang == Language.other) ...[
            const SizedBox(height: Dimens.s4),
            TextField(
              controller: _chars,
              decoration: const InputDecoration(
                labelText: 'Huruf khusus (opsional)',
                hintText: 'Pisahkan dengan spasi, contoh: å ø æ',
                helperText: 'Muncul sebagai tombol di bawah kotak ketik.',
              ),
            ),
          ],
          const SizedBox(height: Dimens.s6),
          Text('Isi kata', style: t.titleSmall),
          const SizedBox(height: Dimens.s1),
          Text(
            'Unggah file .xlsx atau .csv dengan kolom Bahasa Indonesia, '
            'Bahasa Asing, Cara Baca, Contoh Kalimat, dan Bahasa Indonesia '
            'yang Mirip. Dua kolom pertama wajib.',
            style: t.bodySmall,
          ),
          const SizedBox(height: Dimens.s3),
          Wrap(
            spacing: Dimens.s2,
            runSpacing: Dimens.s2,
            children: [
              OutlinedButton.icon(
                onPressed: _saving ? null : _pick,
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(picked == null ? 'Unggah file' : 'Ganti file'),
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
      bottomNavigationBar: Glass(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s3,
              Dimens.s5,
              Dimens.s3,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving || !_nameOk
                        ? null
                        : () => _save(withFile: false),
                    child: const Text('Mulai kosong'),
                  ),
                ),
                const SizedBox(width: Dimens.s3),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving || !_nameOk || !canImport
                        ? null
                        : () => _save(withFile: true),
                    child: Text(
                      canImport
                          ? 'Simpan ${picked.preview.ready.length} kata'
                          : 'Simpan',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
