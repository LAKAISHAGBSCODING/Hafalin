import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/ai_prompt.dart';
import '../../domain/levels.dart';

/// Pilih level, jumlah, dan topik sebelum menyalin prompt AI. Null kalau
/// dibatalkan.
Future<PromptChoice?> showPromptSheet(
  BuildContext context, {
  required String title,
  required String countLabel,
  required List<int> counts,
  required String topicLabel,
  required String topicHint,
  String initialLevel = '',
}) => showModalBottomSheet<PromptChoice>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _PromptSheet(
    title: title,
    countLabel: countLabel,
    counts: counts,
    topicLabel: topicLabel,
    topicHint: topicHint,
    initialLevel: levels.containsKey(initialLevel) ? initialLevel : 'A1',
  ),
);

/// Salin [prompt] lalu jelaskan langkah berikutnya.
Future<void> copyPrompt(
  BuildContext context,
  String prompt, {
  required String steps,
}) async {
  await Clipboard.setData(ClipboardData(text: prompt));
  if (!context.mounted) return;
  await showAlert(
    context,
    title: 'Prompt tersalin',
    message: '$steps\n\nAI bisa salah, jadi cek lagi isinya.',
    confirmLabel: 'Oke',
    align: TextAlign.start,
  );
}

class _PromptSheet extends StatefulWidget {
  const _PromptSheet({
    required this.title,
    required this.countLabel,
    required this.counts,
    required this.topicLabel,
    required this.topicHint,
    required this.initialLevel,
  });
  final String title;
  final String countLabel;
  final List<int> counts;
  final String topicLabel;
  final String topicHint;
  final String initialLevel;

  @override
  State<_PromptSheet> createState() => _PromptSheetState();
}

class _PromptSheetState extends State<_PromptSheet> {
  late String _level = widget.initialLevel;
  late int _count = widget.counts[1];
  final _topic = TextEditingController();

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    // Latar lembar sama dengan latar pilihan, jadi pilihannya diberi warna.
    child: ChipTheme(
      data: ChipTheme.of(context)
          .copyWith(backgroundColor: context.colors.fill),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s5,
            0,
            Dimens.s5,
            Dimens.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: Dimens.s4),
              const SectionLabel('Level'),
              ChoiceChips<String>(
                options: levels.keys.toList(),
                selected: _level,
                label: levelLabel,
                onSelected: (v) => setState(() => _level = v),
              ),
              const SizedBox(height: Dimens.s4),
              SectionLabel(widget.countLabel),
              ChoiceChips<int>(
                options: widget.counts,
                selected: _count,
                label: (v) => '$v',
                onSelected: (v) => setState(() => _count = v),
              ),
              const SizedBox(height: Dimens.s4),
              TextField(
                controller: _topic,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
                decoration: InputDecoration(
                  labelText: widget.topicLabel,
                  hintText: widget.topicHint,
                  helperText: 'Boleh kosong, nanti AI yang memilih.',
                  helperMaxLines: 3,
                ),
              ),
              const SizedBox(height: Dimens.s5),
              FilledButton.icon(
                onPressed: () => Navigator.pop(
                  context,
                  PromptChoice(
                    level: _level,
                    count: _count,
                    topic: _topic.text.trim(),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 20),
                label: const Text('Salin prompt'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
