import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../../domain/dates.dart';

/// Simpan semua data ke satu file pilihan pengguna, lalu catat tanggalnya.
Future<void> backupData(BuildContext context, WidgetRef ref) async {
  try {
    final now = ref.read(clockProvider)();
    final settings = ref.read(settingsProvider.notifier);
    final json = await ref.read(backupServiceProvider).export(now);
    final uri = await FilePicker.saveFile(
      fileName: 'hafalin_cadangan_${dayKey(now)}.json',
      bytes: Uint8List.fromList(utf8.encode(json)),
      mimeType: 'application/json',
      dialogTitle: 'Simpan cadangan',
    );
    if (uri == null) return;
    await settings.set(AppSettingsData.keyLastBackup, now.toIso8601String());
    if (context.mounted) showMessage(context, 'Cadangan tersimpan.');
  } catch (e) {
    if (context.mounted) showMessage(context, 'Gagal mencadangkan: $e');
  }
}
