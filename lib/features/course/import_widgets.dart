import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/spreadsheet.dart';
import '../../domain/ai_prompt.dart';
import '../../domain/categories.dart';
import '../../domain/import_parser.dart';
import '../../domain/language.dart';
import '../../domain/word_view.dart';

class PickedImport {
  const PickedImport(this.fileName, this.preview, {this.checkLetters = false});
  final String fileName;
  final ImportPreview preview;

  /// Jenis teks filenya hanya tebakan: huruf khusus perlu dicek.
  final bool checkLetters;
}

/// Isi mentah file yang dipilih. [error] terisi kalau filenya tidak terbaca,
/// dan [checkLetters] true kalau jenis teksnya hanya tebakan.
typedef PickedRows = ({
  String name,
  List<List<String>> rows,
  String? error,
  bool checkLetters,
});

const notUtf8Warning =
    'File ini bukan UTF-8. Cek dulu huruf khususnya di contoh isi, '
    'misalnya ä atau é. Kalau ada yang salah, simpan ulang sebagai '
    '"CSV UTF-8".';

/// Pilih file .xlsx/.csv lalu baca barisnya. Null kalau dibatalkan.
Future<PickedRows?> pickRows(
  BuildContext context,
  WidgetRef ref, {
  required String dialogTitle,
}) async {
  var name = 'file';
  try {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv'],
      dialogTitle: dialogTitle,
    );
    if (file == null) return null;
    name = file.name;
    final bytes = await file.readAsBytes();
    return (
      name: name,
      rows: ref.read(spreadsheetProvider).read(name, bytes),
      error: null,
      checkLetters:
          name.toLowerCase().endsWith('.csv') &&
          Spreadsheet.decodeText(bytes).guessed,
    );
  } on FormatException catch (e) {
    return (
      name: name,
      rows: const <List<String>>[],
      error: e.message,
      checkLetters: false,
    );
  } catch (e) {
    if (context.mounted) showMessage(context, 'Gagal membuka file: $e');
    return null;
  }
}

/// Pilih file kosakata lalu buat pratinjau. Null kalau dibatalkan.
Future<PickedImport?> pickImportFile(
  BuildContext context,
  WidgetRef ref, {
  Map<String, WordData> existing = const {},
}) async {
  final file = await pickRows(context, ref, dialogTitle: 'Pilih file kosakata');
  if (file == null) return null;
  return PickedImport(
    file.name,
    file.error != null
        ? ImportPreview(fatalError: file.error)
        : const ImportParser().parse(file.rows, existing: existing),
    checkLetters: file.checkLetters,
  );
}

/// Contoh file yang bisa diunduh.
enum ImportTemplate { words, grammar, conversation }

/// Simpan contoh template ke HP.
Future<void> downloadTemplate(
  BuildContext context,
  WidgetRef ref, {
  ImportTemplate template = ImportTemplate.words,
}) async {
  try {
    final sheets = ref.read(spreadsheetProvider);
    final (name, bytes) = switch (template) {
      ImportTemplate.words => ('hafalin', sheets.template()),
      ImportTemplate.grammar => ('grammar', sheets.grammarTemplate()),
      ImportTemplate.conversation => (
        'percakapan',
        sheets.conversationTemplate(),
      ),
    };
    final uri = await FilePicker.saveFile(
      fileName: 'template_$name.xlsx',
      bytes: bytes,
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      dialogTitle: 'Simpan template',
    );
    if (uri != null && context.mounted) {
      showMessage(context, 'Template tersimpan.');
    }
  } catch (e) {
    if (context.mounted) showMessage(context, 'Gagal menyimpan template: $e');
  }
}

/// Tombol di bawah pilihan file: contoh template dan prompt untuk AI.
class ImportHelpButtons extends ConsumerWidget {
  const ImportHelpButtons({
    super.key,
    required this.language,
    this.categories = const [],
    this.withoutMnemonic = const [],
  });
  final Language language;

  /// Kata yang belum punya kata mirip. Kalau ada, prompt untuk mengisinya
  /// ikut ditawarkan.
  final List<({String indonesian, String foreign})> withoutMnemonic;

  /// Kategori yang sudah ada, disebut di prompt supaya namanya sama.
  final List<String> categories;

  Future<void> _copyPrompt(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: aiCsvPrompt(language, categories: categories)),
    );
    if (!context.mounted) return;
    await showAlert(
      context,
      title: 'Prompt tersalin',
      message:
          '1. Tempel ke ChatGPT, Gemini, atau Claude.\n'
          '2. Ganti bagian dalam [kurung siku], misalnya topik, jumlah '
          'kata, dan kategori.\n'
          '3. Unduh file CSV-nya, lalu unggah di sini.',
      confirmLabel: 'Oke',
      align: TextAlign.start,
    );
  }

  Future<void> _copyMnemonicPrompt(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: aiMnemonicPrompt(language, withoutMnemonic)),
    );
    if (!context.mounted) return;
    await showAlert(
      context,
      title: 'Prompt tersalin',
      message:
          '1. Tempel ke ChatGPT, Gemini, atau Claude. Daftar katamu sudah '
          'ikut di dalamnya.\n'
          '2. Unduh file CSV-nya.\n'
          '3. Unggah di sini, lalu pilih Perbarui.\n\n'
          'Progres hafalan tidak berubah.',
      confirmLabel: 'Oke',
      align: TextAlign.start,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: Dimens.s2,
    runSpacing: Dimens.s2,
    children: [
      TextButton.icon(
        onPressed: () => _copyPrompt(context),
        icon: const Icon(Icons.auto_awesome_outlined),
        label: const Text('Salin prompt AI'),
      ),
      if (withoutMnemonic.isNotEmpty)
        TextButton.icon(
          onPressed: () => _copyMnemonicPrompt(context),
          icon: const Icon(Icons.lightbulb_outline),
          label: Text('Prompt kata mirip (${withoutMnemonic.length} kata)'),
        ),
      TextButton.icon(
        onPressed: () => downloadTemplate(context, ref),
        icon: const Icon(Icons.download_outlined),
        label: const Text('Unduh template'),
      ),
    ],
  );
}

/// Pratinjau impor: jumlah kata siap masuk dan baris bermasalah.
class ImportPreviewView extends StatelessWidget {
  const ImportPreviewView({super.key, required this.picked});
  final PickedImport picked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final p = picked.preview;
    if (!p.ok) {
      return SurfaceBox(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: c.error),
            const SizedBox(width: Dimens.s3),
            Expanded(
              child: Text(
                'File tidak bisa dipakai. ${p.fatalError}',
                style: t.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(picked.fileName, style: t.bodySmall),
          const SizedBox(height: Dimens.s2),
          Row(
            children: [
              Icon(Icons.check_circle_outline, color: c.success),
              const SizedBox(width: Dimens.s2),
              Expanded(
                child: Text(
                  '${p.ready.length} kata siap masuk',
                  style: t.titleSmall,
                ),
              ),
            ],
          ),
          if (p.updates.isNotEmpty) ...[
            const SizedBox(height: Dimens.s3),
            Row(
              children: [
                Icon(Icons.sync_rounded, color: c.primary),
                const SizedBox(width: Dimens.s2),
                Expanded(
                  child: Text(
                    '${p.updates.length} kata lama punya isi baru',
                    style: t.titleSmall,
                  ),
                ),
              ],
            ),
          ],
          if (p.ready.isNotEmpty) ...[
            const SizedBox(height: Dimens.s3),
            _CategoryLine(p.ready),
          ],
          if (picked.checkLetters) ...[
            const SizedBox(height: Dimens.s3),
            Text(
              notUtf8Warning,
              style: t.bodyMedium?.copyWith(color: c.warning),
            ),
          ],
          if (p.issues.isNotEmpty) ...[
            const SizedBox(height: Dimens.s3),
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: c.warning),
                const SizedBox(width: Dimens.s2),
                Expanded(
                  child: Text(
                    '${p.issues.length} baris dilewati',
                    style: t.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Dimens.s2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: p.issues.length,
                itemBuilder: (_, i) {
                  final issue = p.issues[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      'Baris ${issue.row}: ${issue.reason}',
                      style: t.bodySmall,
                    ),
                  );
                },
              ),
            ),
          ],
          if (p.ready.isNotEmpty) ...[
            const SizedBox(height: Dimens.s3),
            Text('Contoh isi:', style: t.labelMedium),
            for (final (i, w) in p.ready.take(3).indexed) ...[
              if (i > 0) Divider(height: 0.5, thickness: 0.5, color: c.border),
              const SizedBox(height: Dimens.s2),
              Text(
                w.foreign,
                style: t.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                w.indonesian,
                style: t.bodyMedium?.copyWith(color: c.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Dimens.s2),
            ],
          ],
        ],
      ),
    );
  }
}

/// Kategori yang terbaca dari file beserta jumlah katanya.
class _CategoryLine extends StatelessWidget {
  const _CategoryLine(this.words);
  final List<WordDraft> words;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final groups = groupByCategory(words, (w) => w.category);
    final named = groups.where((g) => g.name.isNotEmpty).length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.folder_outlined, color: c.primary),
        const SizedBox(width: Dimens.s2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                named == 0 ? 'Belum ada kategori' : '$named kategori',
                style: t.titleSmall,
              ),
              Text(
                named == 0
                    ? 'Tambahkan kolom Kategori di file supaya katanya '
                          'dikelompokkan. Boleh juga menyusul nanti.'
                    : [for (final g in groups) '${g.label} ${g.items.length}']
                          .join(' · '),
                style: t.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
