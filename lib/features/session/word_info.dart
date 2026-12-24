import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/language.dart';
import '../../domain/text_utils.dart';
import '../../domain/word_view.dart';

/// Tombol speaker. Memberi tahu kalau suara bahasa itu tidak ada di HP.
class SpeakButton extends ConsumerWidget {
  const SpeakButton({
    super.key,
    required this.text,
    required this.language,
    this.slow = false,
    this.size = 24,
  });

  final String text;
  final Language language;
  final bool slow;
  final double size;

  static Future<void> play(
    BuildContext context,
    WidgetRef ref,
    String text,
    Language language, {
    bool slow = false,
  }) async {
    final ok = await ref
        .read(ttsProvider)
        .speak(speakableText(text), language, slow: slow);
    if (!ok && context.mounted) {
      showMessage(
        context,
        language.ttsLocale == null
            ? 'Suara tidak tersedia untuk bahasa ${language.name}.'
            : 'Suara bahasa ${language.name} belum ada di HP ini. Pasang lewat '
                  'Setelan HP > Text-to-speech.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: slow ? 'Putar pelan' : 'Putar suara',
    iconSize: size,
    icon: Icon(slow ? Icons.slow_motion_video : Icons.volume_up_outlined),
    onPressed: () => play(context, ref, text, language, slow: slow),
  );
}

/// Info lengkap satu kata. Kolom kosong tidak ditampilkan.
class WordInfoPanel extends StatelessWidget {
  const WordInfoPanel({
    super.key,
    required this.word,
    required this.language,
    this.showSpeaker = true,
    this.showIndonesian = true,
  });

  final WordData word;
  final Language language;
  final bool showSpeaker;

  /// False kalau kata Indonesia sudah tampil besar di atas panel.
  final bool showIndonesian;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final dir = language.rtl ? TextDirection.rtl : TextDirection.ltr;

    Widget row(
      String label,
      String value, {
      bool foreign = false,
      bool speak = false,
    }) => Padding(
      padding: const EdgeInsets.only(top: Dimens.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.bodySmall),
                Text(
                  value,
                  style: t.bodyLarge,
                  textDirection: foreign ? dir : TextDirection.ltr,
                ),
              ],
            ),
          ),
          if (speak && showSpeaker)
            SpeakButton(text: value, language: language, size: 20),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showIndonesian) row('Bahasa Indonesia', word.indonesian),
        row('Bahasa Asing', word.foreign, foreign: true, speak: true),
        if (word.reading.isNotEmpty) row('Cara Baca', word.reading),
        if (word.example.isNotEmpty)
          row('Contoh Kalimat', word.example, foreign: true, speak: true),
        if (word.note.isNotEmpty) row('Catatan', word.note),
        if (word.mnemonic.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Dimens.s2),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline, size: 18, color: c.textSecondary),
                const SizedBox(width: Dimens.s2),
                Expanded(
                  child: Text('Mirip: ${word.mnemonic}', style: t.bodyMedium),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Catatan kata di bawah jawaban. Tidak tampil kalau kosong.
class WordNote extends StatelessWidget {
  const WordNote(this.note, {super.key});
  final String note;

  @override
  Widget build(BuildContext context) {
    if (note.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.s2),
      child: Text(
        'Catatan: $note',
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: context.colors.textSecondary),
      ),
    );
  }
}

/// Panel bawah untuk membuat/mengubah kata mirip tanpa keluar dari sesi.
Future<String?> showMnemonicSheet(
  BuildContext context, {
  required WordData word,
}) => showModalBottomSheet<String>(
  useRootNavigator: true,
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _MnemonicSheet(word: word),
);

class _MnemonicSheet extends StatefulWidget {
  const _MnemonicSheet({required this.word});
  final WordData word;

  @override
  State<_MnemonicSheet> createState() => _MnemonicSheetState();
}

class _MnemonicSheetState extends State<_MnemonicSheet> {
  late final _c = TextEditingController(text: widget.word.mnemonic);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Dimens.s5,
        0,
        Dimens.s5,
        MediaQuery.viewInsetsOf(context).bottom + Dimens.s5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.word.mnemonic.isEmpty
                ? 'Buat kata mirip'
                : 'Ubah kata mirip',
            style: t.titleLarge,
          ),
          const SizedBox(height: Dimens.s1),
          Text(
            '${widget.word.indonesian} → ${widget.word.foreign}',
            style: t.bodyMedium,
          ),
          const SizedBox(height: Dimens.s3),
          TextField(
            controller: _c,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Kata Indonesia yang mirip',
              hintText: 'Kata yang bunyinya mengingatkanmu',
            ),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
          const SizedBox(height: Dimens.s4),
          FilledButton(
            onPressed: () => Navigator.pop(context, _c.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

/// Bacakan kata asing kalau "bacakan otomatis" nyala. Jawaban dengan
/// beberapa pilihan hanya dibacakan yang pertama.
void autoSpeak(BuildContext context, String foreignField, Language language) {
  final c = ProviderScope.containerOf(context, listen: false);
  final on = c.read(settingsProvider).value?.autoSpeak ?? true;
  if (!on || language.ttsLocale == null) return;
  final alts = splitAlternatives(foreignField);
  final text = alts.isEmpty ? foreignField : alts.first;
  if (text.trim().isEmpty) return;
  c.read(ttsProvider).speak(speakableText(text), language);
}

/// Tombol di kanan atas sesi: nyalakan atau matikan "bacakan otomatis".
class AutoSpeakButton extends ConsumerWidget {
  const AutoSpeakButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    final speak = s?.autoSpeak ?? true;
    final effects = s?.soundEffects ?? true;
    final any = speak || effects;
    return IconButton(
      tooltip: 'Atur suara',
      isSelected: any,
      icon: const Icon(Icons.volume_off_outlined),
      selectedIcon: Icon(
        Icons.volume_up_rounded,
        color: context.colors.primary,
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => const _SoundSheet(),
      ),
    );
  }
}

/// Lembar pengaturan suara cepat, dibuka dari tombol speaker di kanan atas.
class _SoundSheet extends ConsumerWidget {
  const _SoundSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    final speak = s?.autoSpeak ?? true;
    final effects = s?.soundEffects ?? true;
    final t = Theme.of(context).textTheme;
    void set(String key, bool v) =>
        ref.read(settingsProvider.notifier).set(key, '$v');
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, Dimens.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.s5,
                0,
                Dimens.s5,
                Dimens.s2,
              ),
              child: Text(
                'Suara',
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.record_voice_over_outlined),
              title: const Text('Bacakan kata otomatis'),
              subtitle: const Text('Kata bahasa asing dibacakan saat muncul'),
              value: speak,
              onChanged: (v) {
                set(AppSettingsData.keyAutoSpeak, v);
                if (!v) ref.read(ttsProvider).stop();
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.music_note_outlined),
              title: const Text('Suara benar dan salah'),
              subtitle: const Text('Bunyi pendek setelah menjawab'),
              value: effects,
              onChanged: (v) {
                set(AppSettingsData.keySoundEffects, v);
                if (v) ref.read(soundProvider).play(correct: true);
              },
            ),
          ],
        ),
      ),
    );
  }
}
