import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/import_parser.dart';

/// Ubah nama pembelajaran.
Future<void> renameCourse(
  BuildContext context,
  WidgetRef ref,
  Course course,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => _TextDialog(
      title: 'Ubah nama',
      initial: course.name,
      label: 'Nama pembelajaran',
      action: 'Simpan',
    ),
  );
  if (name == null || name.trim().isEmpty) return;
  await ref.read(courseRepoProvider).rename(course.id, name);
}

/// Hapus pembelajaran, kata, sesi, dan riwayatnya, lewat konfirmasi.
Future<bool> deleteCourse(
  BuildContext context,
  WidgetRef ref,
  Course course,
  int wordCount,
) async {
  final ok = await confirm(
    context,
    title: 'Hapus "${course.name}"?',
    message:
        '$wordCount kata beserta progres, sesi, dan riwayatnya ikut terhapus. '
        'Ini tidak bisa dibatalkan.',
    confirmLabel: 'Hapus',
    destructive: true,
  );
  if (!ok) return false;
  await ref.read(courseRepoProvider).delete(course.id);
  ref.read(refreshTickProvider.notifier).bump();
  return true;
}

/// Bagikan file .xlsx 5 kolom lewat menu berbagi HP. Progres pribadi tidak
/// ikut.
Future<void> shareCourse(
  BuildContext context,
  WidgetRef ref,
  Course course,
) async {
  final words = await ref.read(wordRepoProvider).byCourse(course.id);
  if (!context.mounted) return;
  if (words.isEmpty) {
    showMessage(context, 'Belum ada kata untuk dibagikan.');
    return;
  }
  try {
    final bytes = ref
        .read(spreadsheetProvider)
        .buildXlsx([
          for (final w in words)
            WordDraft(
              indonesian: w.indonesian,
              foreign: w.foreign,
              reading: w.reading,
              example: w.example,
              mnemonic: w.mnemonic,
            ),
        ]);
    final dir = await getTemporaryDirectory();
    final safe = course.name.replaceAll(RegExp(r'[^\w\- ]'), '').trim();
    final file = File(
      p.join(dir.path, '${safe.isEmpty ? 'pembelajaran' : safe}.xlsx'),
    );
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType:
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
        subject: course.name,
        text: 'Kosakata "${course.name}" untuk HAFALIN. '
            'Buka lewat Tambah Pembelajaran.',
      ),
    );
  } catch (e) {
    if (context.mounted) showMessage(context, 'Gagal membagikan: $e');
  }
}

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.initial,
    required this.label,
    required this.action,
  });

  final String title;
  final String initial;
  final String label;
  final String action;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _c,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _c.text),
        child: Text(widget.action),
      ),
    ],
  );
}
