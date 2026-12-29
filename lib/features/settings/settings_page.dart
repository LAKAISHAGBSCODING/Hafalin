import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/device.dart';
import '../../core/haptics.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/backup_reminder.dart';
import '../session/cards/card_env.dart' show CardWord;
import '../../services/notification_service.dart';
import '../study/study_service.dart';
import '../sync/sync_controller.dart';
import 'backup_actions.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final sync = ref.watch(syncProvider);
    final t = Theme.of(context).textTheme;
    Future<void> set(String key, String value) =>
        ref.read(settingsProvider.notifier).set(key, value);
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
              const SizedBox(height: Dimens.s5),
              const SectionLabel('Tampilan'),
              ListGroup(
                indent: Dimens.s4,
                children: [
                  _Choice(
                    label: 'Tema',
                    values: {
                      'terang': 'Terang',
                      'gelap': 'Gelap',
                      'sistem': isLaptop ? 'Ikut laptop' : 'Ikut HP',
                    },
                    selected: s.get(AppSettingsData.keyTheme, 'sistem'),
                    onSelected: (v) => set(AppSettingsData.keyTheme, v),
                  ),
                  _Choice(
                    label: 'Ukuran kata di kartu',
                    values: const {
                      'kecil': 'Kecil',
                      'sedang': 'Sedang',
                      'besar': 'Besar',
                    },
                    selected: s.wordSize,
                    onSelected: (v) => set(AppSettingsData.keyWordSize, v),
                    preview: const CardWord('Kata'),
                  ),
                ],
              ),
              const SizedBox(height: Dimens.s6),
              const SectionLabel('Belajar'),
              ListGroup(
                indent: Dimens.s4,
                children: [
                  _Stepper(
                    label: 'Kata per bagian',
                    value: s.stageSize,
                    min: 5,
                    max: 50,
                    step: 5,
                    onChanged: (v) =>
                        _setAndRefresh(ref, AppSettingsData.keyStageSize, '$v'),
                  ),
                  SwitchRow(
                    title: 'Wajib artikel der/die/das',
                    subtitle:
                        'Kalau mati, kata benda Jerman tanpa artikel dianggap '
                        'benar.',
                    value: s.requireArticle,
                    onChanged: (v) =>
                        set(AppSettingsData.keyRequireArticle, '$v'),
                  ),
                ],
              ),
              const SizedBox(height: Dimens.s6),
              const SectionLabel('Suara dan getar'),
              ListGroup(
                indent: Dimens.s4,
                children: [
                  SwitchRow(
                    title: 'Bacakan kata otomatis',
                    subtitle:
                        'Kata asing dibacakan saat muncul. Bisa juga diatur '
                        'dari ikon speaker saat belajar. Tahan tombol suara '
                        'di samping kata untuk memutar pelan.',
                    value: s.autoSpeak,
                    onChanged: (v) => set(AppSettingsData.keyAutoSpeak, '$v'),
                  ),
                  SwitchRow(
                    title: 'Suara benar dan salah',
                    subtitle: 'Bunyi pendek setelah menjawab.',
                    value: s.soundEffects,
                    onChanged: (v) {
                      set(AppSettingsData.keySoundEffects, '$v');
                      // Contoh bunyi saat dinyalakan.
                      if (v) ref.read(soundProvider).play(correct: true);
                    },
                  ),
                  SwitchRow(
                    title: 'Getar halus',
                    subtitle: 'Saat menjawab dan membalik kartu.',
                    value: s.haptics,
                    onChanged: (v) async {
                      await set(AppSettingsData.keyHaptics, '$v');
                      if (v && context.mounted) Haptics.tick(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: Dimens.s6),
              if (NotificationService.supported) ...[
              const SectionLabel('Pengingat harian'),
              ListGroup(
                indent: Dimens.s4,
                children: [
                  SwitchRow(
                    title: 'Nyalakan pengingat',
                    subtitle:
                        'Hanya dikirim kalau ada kata yang waktunya diulas.',
                    value: s.reminderOn,
                    onChanged: (v) => _toggleReminder(context, ref, v),
                  ),
                  if (s.reminderOn)
                    ListGroupRow(
                      icon: Icons.schedule_rounded,
                      color: HafalinColors.tileOrange,
                      title: 'Jam pengingat',
                      value:
                          '${s.reminderHour.toString().padLeft(2, '0')}.'
                          '${s.reminderMinute.toString().padLeft(2, '0')}',
                      onTap: () => _pickTime(context, ref, s),
                    ),
                ],
              ),
              const SizedBox(height: Dimens.s6),
              ],
              const SectionLabel('Data'),
              ListGroup(
                children: [
                  ListGroupRow(
                    icon: Icons.sync_rounded,
                    title: 'Sinkronisasi',
                    subtitle: sync.connected
                        ? sync.describe(ref.watch(clockProvider)())
                        : 'Data yang sama di HP, laptop, dan web.',
                    onTap: () => context.push('/sinkron'),
                  ),
                  ListGroupRow(
                    icon: Icons.save_alt_rounded,
                    color: HafalinColors.tileGreen,
                    title: 'Cadangkan data',
                    subtitle:
                        'Semua pembelajaran, progres, riwayat, dan pengaturan '
                        'ke satu file. ${const BackupReminder().describe(s.lastBackup, ref.watch(clockProvider)())}.',
                    onTap: () => backupData(context, ref),
                  ),
                  ListGroupRow(
                    icon: Icons.restore_rounded,
                    color: HafalinColors.tileIndigo,
                    title: 'Pulihkan data',
                    subtitle: 'Ganti semua data dengan isi file cadangan.',
                    onTap: () => _restore(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: Dimens.s6),
              Text(
                'HAFALIN $appVersion · ${sync.connected ? 'Data terkunci sebelum disinkronkan.' : 'Data tersimpan di $deviceName saja.'} '
                'Font Inter (SIL Open Font License 1.1).',
                style: t.bodySmall,
                textAlign: TextAlign.center,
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
    final picked = await showModalBottomSheet<({int hour, int minute})>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _TimeSheet(hour: s.reminderHour, minute: s.reminderMinute),
    );
    if (picked == null) return;
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.set(AppSettingsData.keyReminderHour, '${picked.hour}');
    await notifier.set(AppSettingsData.keyReminderMinute, '${picked.minute}');
    await ref.read(studyServiceProvider).refreshReminders();
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    // Memulihkan mengganti semua data, jadi tidak boleh ikut terkirim ke
    // perangkat lain.
    if (ref.read(syncProvider).connected) {
      await showAlert(
        context,
        title: 'Putuskan sinkronisasi dulu',
        message:
            'Memulihkan mengganti semua data di $deviceName. Putuskan di '
            'halaman Sinkronisasi, pulihkan, lalu sambungkan lagi. Isinya '
            'akan digabungkan dengan perangkat lain.',
        confirmLabel: 'Oke',
      );
      return;
    }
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
        await showAlert(
          context,
          title: 'File tidak bisa dipulihkan',
          message: '${check.error} Data yang ada tidak diubah.',
          confirmLabel: 'Oke',
        );
        return;
      }
      final n = check.counts;
      final ok = await confirm(
        context,
        title: 'Timpa semua data?',
        message:
            'Isi cadangan: ${n['courses']} pembelajaran, ${n['words']} kata, '
            '${n['grammarTopics']} materi grammar, '
            '${n['conversations']} percakapan, '
            '${n['answerLogs']} riwayat jawaban.\n\nSemua data di $deviceName akan '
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Dimens.s4,
      Dimens.s1,
      Dimens.s1,
      Dimens.s1,
    ),
    child: Row(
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
    ),
  );
}

/// Judul kecil dengan pilihan berderet di bawahnya.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.values,
    required this.selected,
    required this.onSelected,
    this.preview,
  });

  final String label;
  final Map<String, String> values;
  final String selected;
  final ValueChanged<String> onSelected;

  /// Contoh hasil pilihan.
  final Widget? preview;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Dimens.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyLarge),
        if (preview != null)
          SizedBox(
            height: 64,
            child: Center(child: FittedBox(child: preview)),
          )
        else
          const SizedBox(height: Dimens.s3),
        Segments<String>(
          values: values.keys.toList(),
          selected: selected,
          label: (v) => values[v]!,
          onSelected: onSelected,
        ),
      ],
    ),
  );
}

/// Pilih jam dengan dua roda yang diputar.
class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.hour, required this.minute});
  final int hour;
  final int minute;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late int _hour = widget.hour;
  late int _minute = widget.minute;
  late final _hours = FixedExtentScrollController(initialItem: _hour);
  late final _minutes = FixedExtentScrollController(initialItem: _minute);

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget wheel(
      FixedExtentScrollController controller,
      int count,
      String label,
      ValueChanged<int> onChanged,
    ) => Expanded(
      child: Semantics(
        label: label,
        child: CupertinoPicker.builder(
          scrollController: controller,
          itemExtent: 44,
          onSelectedItemChanged: (i) => onChanged(i % count),
          itemBuilder: (_, i) => Center(
            child: Text(
              (i % count).toString().padLeft(2, '0'),
              style: t.titleLarge,
            ),
          ),
        ),
      ),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Dimens.s5, 0, Dimens.s5, Dimens.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Jam pengingat',
              style: t.titleMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(
              height: 200,
              child: Row(
                children: [
                  wheel(_hours, 24, 'Jam', (v) => _hour = v),
                  wheel(_minutes, 60, 'Menit', (v) => _minute = v),
                ],
              ),
            ),
            const SizedBox(height: Dimens.s3),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (hour: _hour, minute: _minute)),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
