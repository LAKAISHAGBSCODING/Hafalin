import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../study/study_service.dart';

/// Tawarkan pengingat harian setelah sesi pertama selesai (bukan saat
/// aplikasi baru dibuka). Hanya sekali.
Future<void> offerReminderIfFirstTime(
  BuildContext context,
  WidgetRef ref,
) async {
  final settings = await ref.read(settingsProvider.future);
  if (settings.reminderOffered || settings.reminderOn) return;
  final notifier = ref.read(settingsProvider.notifier);
  await notifier.set(AppSettingsData.keyReminderOffered, 'true');
  if (!context.mounted) return;

  final hour = settings.reminderHour.toString().padLeft(2, '0');
  final minute = settings.reminderMinute.toString().padLeft(2, '0');
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Mau diingatkan tiap hari?'),
      content: Text(
        'HAFALIN mengirim notifikasi jam $hour.$minute kalau ada kata yang '
        'waktunya diulas, misalnya "8 kata waktunya diulas". Tidak dikirim '
        'kalau tidak ada ulasan. Jamnya bisa diubah di Pengaturan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Nanti saja'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Nyalakan'),
        ),
      ],
    ),
  );
  if (yes != true) return;
  final granted = await ref.read(notificationProvider).requestPermission();
  if (!granted) {
    if (context.mounted) {
      showMessage(
        context,
        'Izin notifikasi ditolak. Pengingat bisa dinyalakan nanti di '
        'Pengaturan.',
      );
    }
    return;
  }
  await notifier.set(AppSettingsData.keyReminderOn, 'true');
  await ref.read(studyServiceProvider).refreshReminders();
  if (context.mounted) showMessage(context, 'Pengingat harian menyala.');
}
