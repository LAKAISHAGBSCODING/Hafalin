import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/dates.dart';
import '../study/study_service.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView(
          value: settings,
          onRetry: () => ref.invalidate(settingsProvider),
          data: (s) => ListView(
            padding: EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s5,
              Dimens.s5,
              MediaQuery.paddingOf(context).bottom + Dimens.s6,
            ),
            children: [
              Text('Pengaturan', style: t.headlineMedium),
              const SizedBox(height: Dimens.s6),
              const SectionLabel('Tema'),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'terang', label: Text('Terang')),
                  ButtonSegment(value: 'gelap', label: Text('Gelap')),
                  ButtonSegment(value: 'sistem', label: Text('Ikut HP')),
                ],
                selected: {s.get(AppSettingsData.keyTheme, 'sistem')},
                onSelectionChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .set(AppSettingsData.keyTheme, v.first),
              ),
              const SizedBox(height: Dimens.s6),
              const SectionLabel('Belajar Hari Ini'),
              _Stepper(
                label: 'Kata baru per hari',
                value: s.newPerDay,
                min: 1,
                max: 50,
                onChanged: (v) =>
                    _setAndRefresh(ref, AppSettingsData.keyNewPerDay, '$v'),
              ),
              _Stepper(
                label: 'Batas ulasan per sesi',
                value: s.reviewLimit,
                min: 5,
                max: 100,
                step: 5,
                onChanged: (v) =>
                    _setAndRefresh(ref, AppSettingsData.keyReviewLimit, '$v'),
              ),
              const SizedBox(height: Dimens.s5),
              const SectionLabel('Pengingat harian'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Nyalakan pengingat'),
                subtitle: const Text(
                  'Hanya dikirim kalau ada kata yang waktunya diulas.',
                ),
                value: s.reminderOn,
                onChanged: (v) => _toggleReminder(context, ref, v),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: s.reminderOn,
                title: const Text('Jam pengingat'),
                trailing: Text(
                  '${s.reminderHour.toString().padLeft(2, '0')}.'
                  '${s.reminderMinute.toString().padLeft(2, '0')}',
                  style: t.titleMedium,
                ),
                onTap: () => _pickTime(context, ref, s),
              ),
              const SizedBox(height: Dimens.s5),
              const SectionLabel('Suara'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Suara benar dan salah'),
                subtitle: const Text('Bunyi pendek setelah menjawab.'),
                value: s.soundEffects,
                onChanged: (v) {
                  ref
                      .read(settingsProvider.notifier)
                      .set(AppSettingsData.keySoundEffects, '$v');
                  // Contoh bunyi saat dinyalakan.
                  if (v) ref.read(soundProvider).play(correct: true);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bacakan kata otomatis'),
                subtitle: const Text(
                  'Kata asing dibacakan setelah menjawab. Bisa juga diatur '
                  'dari ikon speaker saat belajar.',
                ),
                value: s.autoSpeak,
                onChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .set(AppSettingsData.keyAutoSpeak, '$v'),
              ),
              const SizedBox(height: Dimens.s5),
              const SectionLabel('Penilaian'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Wajib artikel der/die/das'),
                subtitle: const Text(
                  'Kalau mati, kata benda Jerman tanpa artikel dianggap benar.',
                ),
                value: s.requireArticle,
                onChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .set(AppSettingsData.keyRequireArticle, '$v'),
              ),
              const SizedBox(height: Dimens.s5),
              const SectionLabel('Data'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.save_alt_outlined),
                title: const Text('Cadangkan data'),
                subtitle: const Text(
                  'Semua pembelajaran, progres, riwayat, dan pengaturan ke '
                  'satu file.',
                ),
                onTap: () => _backup(context, ref),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restore_outlined),
                title: const Text('Pulihkan data'),
                subtitle: const Text(
                  'Ganti semua data dengan isi file cadangan.',
                ),
                onTap: () => _restore(context, ref),
              ),
              const SizedBox(height: Dimens.s6),
              Text(
                'HAFALIN 1.0 · Data tersimpan di HP ini saja. '
                'Font Plus Jakarta Sans (SIL Open Font License 1.1).',
                style: t.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setAndRefresh(WidgetRef ref, String key, String value) async {
    await ref.read(settingsProvider.notifier).set(key, value);
    ref.read(refreshTickProvider.notifier).bump();
  }

  Future<void> _toggleReminder(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final notifier = ref.read(settingsProvider.notifier);
    if (on) {
      final granted = await ref.read(notificationProvider).requestPermission();
      if (!granted) {
        if (context.mounted) {
          showMessage(
            context,
            'Izin notifikasi ditolak. Izinkan lewat Setelan HP > Aplikasi > '
            'HAFALIN > Notifikasi.',
          );
        }
        return;
      }
    }
    await notifier.set(AppSettingsData.keyReminderOn, '$on');
    await notifier.set(AppSettingsData.keyReminderOffered, 'true');
    await ref.read(studyServiceProvider).refreshReminders();
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    AppSettingsData s,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute),
      helpText: 'Jam pengingat',
    );
    if (picked == null) return;
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.set(AppSettingsData.keyReminderHour, '${picked.hour}');
    await notifier.set(AppSettingsData.keyReminderMinute, '${picked.minute}');
    await ref.read(studyServiceProvider).refreshReminders();
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    try {
      final now = ref.read(clockProvider)();
      final json = await ref.read(backupServiceProvider).export(now);
      final uri = await FilePicker.saveFile(
        fileName: 'hafalin_cadangan_${dayKey(now)}.json',
        bytes: Uint8List.fromList(utf8.encode(json)),
        mimeType: 'application/json',
        dialogTitle: 'Simpan cadangan',
      );
      if (uri != null && context.mounted) {
        showMessage(context, 'Cadangan tersimpan.');
      }
    } catch (e) {
      if (context.mounted) showMessage(context, 'Gagal mencadangkan: $e');
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        dialogTitle: 'Pilih file cadangan',
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final service = ref.read(backupServiceProvider);
      // Periksa isi file sebelum menimpa data yang ada.
      final check = service.check(utf8.decode(bytes, allowMalformed: true));
      if (!context.mounted) return;
      if (!check.ok) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('File tidak bisa dipulihkan'),
            content: Text('${check.error} Data yang ada tidak diubah.'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Oke'),
              ),
            ],
          ),
        );
        return;
      }
      final n = check.counts;
      final ok = await confirm(
        context,
        title: 'Timpa semua data?',
        message:
            'Isi cadangan: ${n['courses']} pembelajaran, ${n['words']} kata, '
            '${n['answerLogs']} riwayat jawaban.\n\nSemua data di HP ini akan '
            'diganti dan tidak bisa dikembalikan. Cadangkan data sekarang dulu '
            'kalau masih dibutuhkan.',
        confirmLabel: 'Timpa',
        destructive: true,
      );
      if (!ok) return;
      await service.restore(check);
      await ref.read(settingsProvider.notifier).reload();
      ref.read(refreshTickProvider.notifier).bump();
      await ref.read(studyServiceProvider).refreshReminders();
      if (context.mounted) showMessage(context, 'Data berhasil dipulihkan.');
    } catch (e) {
      if (context.mounted) showMessage(context, 'Gagal memulihkan: $e');
    }
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      ),
      IconButton(
        tooltip: 'Kurangi',
        onPressed: value - step >= min ? () => onChanged(value - step) : null,
        icon: const Icon(Icons.remove_circle_outline),
      ),
      SizedBox(
        width: 40,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton(
        tooltip: 'Tambah',
        onPressed: value + step <= max ? () => onChanged(value + step) : null,
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
  );
}
