import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/import_parser.dart';

class PickedImport {
  const PickedImport(this.fileName, this.preview);
  final String fileName;
  final ImportPreview preview;
}

/// Pilih file .xlsx/.csv lalu buat pratinjau. Null kalau dibatalkan.
Future<PickedImport?> pickImportFile(
  BuildContext context,
  WidgetRef ref, {
  Set<String> existingPairs = const {},
}) async {
  try {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv'],
      dialogTitle: 'Pilih file kosakata',
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final rows = ref.read(spreadsheetProvider).read(file.name, bytes);
    final preview = const ImportParser().parse(
      rows,
      existingPairs: existingPairs,
    );
    return PickedImport(file.name, preview);
  } on FormatException catch (e) {
    return PickedImport(
      'file',
      ImportPreview(fatalError: e.message),
    );
  } catch (e) {
    if (context.mounted) showMessage(context, 'Gagal membuka file: $e');
    return null;
  }
}

/// Simpan contoh template ke HP.
Future<void> downloadTemplate(BuildContext context, WidgetRef ref) async {
  try {
    final bytes = ref.read(spreadsheetProvider).template();
    final uri = await FilePicker.saveFile(
      fileName: 'template_hafalin.xlsx',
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
            const SizedBox(height: Dimens.s1),
            for (final w in p.ready.take(3))
              Text(
                '${w.indonesian}  →  ${w.foreign}',
                style: t.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ],
      ),
    );
  }
}
