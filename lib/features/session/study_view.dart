import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/word_view.dart';
import 'session_data.dart';
import 'word_info.dart';

/// Layar Hafalan: info lengkap hanya untuk kata yang dipilih. Layar lebar
/// memakai tabel 5 kolom, layar HP memakai kotak ke bawah.
class StudyView extends StatefulWidget {
  const StudyView({super.key, required this.data, required this.onStart});
  final SessionData data;
  final Future<void> Function() onStart;

  @override
  State<StudyView> createState() => _StudyViewState();
}

class _StudyViewState extends State<StudyView> {
  bool _hideForeign = false;
  bool _hideIndonesian = false;
  bool _starting = false;

  List<WordData> get _words => [
    for (final id in widget.data.state.wordIds)
      if (widget.data.words[id] != null) widget.data.words[id]!,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final words = _words;
    final lang = widget.data.language;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.s5,
            Dimens.s1,
            Dimens.s2,
            Dimens.s1,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Kenali dulu kata-kata ini, lalu uji dengan kartu.',
                  style: t.bodySmall,
                ),
              ),
              _EyeToggle(
                label: lang.name,
                hidden: _hideForeign,
                onTap: () => setState(() => _hideForeign = !_hideForeign),
              ),
              _EyeToggle(
                label: 'Indonesia',
                hidden: _hideIndonesian,
                onTap: () => setState(() => _hideIndonesian = !_hideIndonesian),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 720
                ? _Table(
                    words: words,
                    data: widget.data,
                    hideForeign: _hideForeign,
                    hideIndonesian: _hideIndonesian,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      Dimens.s5,
                      Dimens.s2,
                      Dimens.s5,
                      Dimens.s4,
                    ),
                    itemCount: words.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: Dimens.s3),
                    itemBuilder: (_, i) => _WordBox(
                      word: words[i],
                      data: widget.data,
                      hideForeign: _hideForeign,
                      hideIndonesian: _hideIndonesian,
                    ),
                  ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(Dimens.s4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _starting
                  ? null
                  : () async {
                      setState(() => _starting = true);
                      await widget.onStart();
                    },
              child: const Text('Mulai kartu'),
            ),
          ),
        ),
      ],
    );
  }
}

class _EyeToggle extends StatelessWidget {
  const _EyeToggle({
    required this.label,
    required this.hidden,
    required this.onTap,
  });

  final String label;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: hidden ? 'Tampilkan $label' : 'Sembunyikan $label',
    onPressed: onTap,
    icon: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
        ),
        const SizedBox(width: 2),
        Text(
          label.length > 3 ? label.substring(0, 3) : label,
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ],
    ),
  );
}

/// Teks yang bisa disembunyikan; ketuk untuk mengintip.
class _Maskable extends StatefulWidget {
  const _Maskable({
    required this.text,
    required this.hidden,
    required this.style,
    this.rtl = false,
  });

  final String text;
  final bool hidden;
  final TextStyle? style;
  final bool rtl;

  @override
  State<_Maskable> createState() => _MaskableState();
}

class _MaskableState extends State<_Maskable> {
  bool _peek = false;

  @override
  void didUpdateWidget(covariant _Maskable old) {
    super.didUpdateWidget(old);
    if (old.hidden != widget.hidden) _peek = false;
  }

  @override
  Widget build(BuildContext context) {
    final show = !widget.hidden || _peek;
    final c = context.colors;
    return GestureDetector(
      onTap: widget.hidden ? () => setState(() => _peek = !_peek) : null,
      child: show
          ? Text(
              widget.text,
              style: widget.style,
              textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
            )
          : Container(
              height: (widget.style?.fontSize ?? 16) * 1.4,
              constraints: const BoxConstraints(minWidth: 80, maxWidth: 160),
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Text(
                'ketuk untuk lihat',
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
            ),
    );
  }
}

class _WordBox extends StatelessWidget {
  const _WordBox({
    required this.word,
    required this.data,
    required this.hideForeign,
    required this.hideIndonesian,
  });

  final WordData word;
  final SessionData data;
  final bool hideForeign;
  final bool hideIndonesian;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = data.language;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s4,
        Dimens.s3,
        Dimens.s2,
        Dimens.s4,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Dimens.groupRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Maskable(
                  text: word.foreign,
                  hidden: hideForeign,
                  rtl: lang.rtl,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StarButton(wordId: word.id),
              SpeakButton(text: word.foreign, language: lang),
            ],
          ),
          const SizedBox(height: Dimens.s1),
          _Maskable(
            text: word.indonesian,
            hidden: hideIndonesian,
            style: t.bodyLarge,
          ),
          // Kolom kosong tidak ditampilkan.
          if (word.reading.isNotEmpty) ...[
            const SizedBox(height: Dimens.s2),
            Text('Cara baca: ${word.reading}', style: t.bodyMedium),
          ],
          if (word.example.isNotEmpty) ...[
            const SizedBox(height: Dimens.s2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Example(
                    word: word,
                    rtl: lang.rtl,
                    hideMeaning: hideIndonesian,
                  ),
                ),
                SpeakButton(text: word.example, language: lang, size: 20),
              ],
            ),
          ],
          // Catatan bisa memuat jawaban, jadi ikut disembunyikan.
          if (!hideForeign && !hideIndonesian) WordNote(word.note),
          if (word.mnemonic.isNotEmpty) ...[
            const SizedBox(height: Dimens.s2),
            Row(
              children: [
                Icon(Icons.lightbulb_outline, size: 18, color: c.textSecondary),
                const SizedBox(width: Dimens.s2),
                Expanded(
                  child: Text('Mirip: ${word.mnemonic}', style: t.bodyMedium),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Contoh kalimat dengan artinya di bawah. Artinya ikut disembunyikan saat
/// kolom Indonesia ditutup, supaya tidak membocorkan jawaban.
class _Example extends StatelessWidget {
  const _Example({
    required this.word,
    required this.rtl,
    required this.hideMeaning,
  });

  final WordData word;
  final bool rtl;
  final bool hideMeaning;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          word.example,
          style: t.bodyMedium,
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        ),
        if (word.exampleMeaning.isNotEmpty)
          _Maskable(
            text: word.exampleMeaning,
            hidden: hideMeaning,
            style: t.bodyMedium?.copyWith(color: context.colors.textSecondary),
          ),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({
    required this.words,
    required this.data,
    required this.hideForeign,
    required this.hideIndonesian,
  });

  final List<WordData> words;
  final SessionData data;
  final bool hideForeign;
  final bool hideIndonesian;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = data.language;
    TableRow header() => TableRow(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      children: [
        for (final h in [
          'Bahasa Indonesia',
          'Bahasa ${lang.name}',
          'Cara Baca',
          'Contoh Kalimat',
          'Kata mirip',
        ])
          Padding(
            padding: const EdgeInsets.all(Dimens.s3),
            child: Text(h, style: t.labelMedium),
          ),
      ],
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimens.s5),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(Dimens.groupRadius),
        ),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(2),
            1: FlexColumnWidth(2.4),
            2: FlexColumnWidth(1.6),
            3: FlexColumnWidth(3),
            4: FlexColumnWidth(1.6),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            header(),
            for (final w in words)
              TableRow(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.border)),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Dimens.s3),
                    child: _Maskable(
                      text: w.indonesian,
                      hidden: hideIndonesian,
                      style: t.bodyLarge,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Dimens.s2),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Maskable(
                            text: w.foreign,
                            hidden: hideForeign,
                            rtl: lang.rtl,
                            style: t.titleMedium,
                          ),
                        ),
                        SpeakButton(text: w.foreign, language: lang, size: 20),
                        StarButton(wordId: w.id, size: 20),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Dimens.s3),
                    child: Text(w.reading, style: t.bodyMedium),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Dimens.s3),
                    child: _Example(
                      word: w,
                      rtl: lang.rtl,
                      hideMeaning: hideIndonesian,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Dimens.s3),
                    child: Text(w.mnemonic, style: t.bodyMedium),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
