import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/device.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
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
  final topics = await ref.read(grammarRepoProvider).byCourse(course.id);
  final talks = await ref.read(conversationRepoProvider).byCourse(course.id);
  if (!context.mounted) return false;
  final extra = [
    if (topics.isNotEmpty) '${topics.length} materi grammar, ',
    if (talks.isNotEmpty) '${talks.length} percakapan, ',
  ].join();
  final ok = await confirm(
    context,
    title: 'Hapus "${course.name}"?',
    message:
        '$extra$wordCount kata beserta progres, sesi, dan riwayatnya ikut terhapus. '
        'Ini tidak bisa dibatalkan.',
    confirmLabel: 'Hapus',
    destructive: true,
  );
  if (!ok) return false;
  await ref.read(courseRepoProvider).delete(course.id);
  ref.read(refreshTickProvider.notifier).bump();
  return true;
}

/// Menu satu pembelajaran. Mengembalikan true kalau pembelajarannya dihapus.
Future<bool> showCourseMenu(
  BuildContext context,
  WidgetRef ref,
  Course course,
  int wordCount, {
  VoidCallback? onImport,
}) async {
  final pick = await showActions<String>(
    context,
    title: course.name,
    actions: [
      if (onImport != null)
        const SheetAction(
          'impor',
          'Tambah dari file',
          Icons.upload_file_outlined,
        ),
      const SheetAction('ubah', 'Ubah nama', Icons.edit_outlined),
      const SheetAction('bagikan', 'Bagikan', Icons.ios_share_rounded),
      const SheetAction(
        'hapus',
        'Hapus',
        Icons.delete_outline_rounded,
        destructive: true,
      ),
    ],
  );
  if (!context.mounted) return false;
  switch (pick) {
    case 'impor':
      onImport!();
    case 'ubah':
      await renameCourse(context, ref, course);
    case 'bagikan':
      await shareCourse(context, ref, course);
    case 'hapus':
      return deleteCourse(context, ref, course, wordCount);
  }
  return false;
}

/// Bagikan file .xlsx lewat menu berbagi HP. Progres pribadi tidak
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
    final bytes = ref.read(spreadsheetProvider).buildXlsx([
      for (final w in words)
        WordDraft(
          indonesian: w.indonesian,
          foreign: w.foreign,
          reading: w.reading,
          example: w.example,
          exampleMeaning: w.exampleMeaning,
          mnemonic: w.mnemonic,
          note: w.note,
          category: w.category,
        ),
    ]);
    final safe = course.name.replaceAll(RegExp(r'[^\w\- ]'), '').trim();
    final fileName = '${safe.isEmpty ? 'pembelajaran' : safe}.xlsx';
    if (isLaptop || kIsWeb) {
      // Di laptop dan web, file langsung disimpan.
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Simpan pembelajaran',
      );
      if (uri != null && context.mounted) {
        showMessage(context, 'File tersimpan.');
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
        subject: course.name,
        text:
            'Kosakata "${course.name}" untuk HAFALIN. '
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
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Dialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Dimens.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: t.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Dimens.s4),
            TextField(
              controller: _c,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: widget.label),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
            const SizedBox(height: Dimens.s4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: Dimens.s3),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _c.text),
                    child: Text(widget.action),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
