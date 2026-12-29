import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/answer_keys.dart';
import '../../../domain/answer_grader.dart';
import '../../../domain/confusion.dart';
import '../../../domain/language.dart';
import '../../../domain/models.dart';
import '../../../domain/sentence_gap.dart';
import '../../../domain/status_rules.dart';
import '../../../domain/text_utils.dart';
import '../../../domain/word_view.dart';
import '../session_page.dart' show answerFeedback;
import '../word_info.dart';
import 'card_env.dart';

/// Mode Ketik Jawaban, Dengar dan Ketik, dan Lengkapi Kalimat.
class TypeCard extends ConsumerStatefulWidget {
  const TypeCard({super.key, required this.env});
  final CardEnv env;

  @override
  ConsumerState<TypeCard> createState() => _TypeCardState();
}

class _TypeCardState extends ConsumerState<TypeCard> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  int _hintLevel = 0;
  bool _almostUsed = false;
  String? _message;
  VerdictKind _messageKind = VerdictKind.info;

  AnswerResult? _result;
  GradeResult? _grade;
  StatusChange? _change;
  bool _busy = false;

  /// Kata lain yang diketik untuk soal ini, kalau tertukar.
  int? _confused;

  /// Hanya di Lengkapi Kalimat. Kalau kalimatnya sudah diubah sampai katanya
  /// tidak ada lagi, kartu menjadi Ketik biasa.
  late final SentenceGap? _gap = env.data.mode == CardMode.kalimat
      ? sentenceGap(word)
      : null;

  CardEnv get env => widget.env;
  WordData get word => env.word;
  bool get _listen => env.data.mode == CardMode.dengar;
  Direction get _direction =>
      _listen ? Direction.foreignToId : env.data.direction;

  /// Jawaban yang dicari dalam bahasa asing?
  bool get _answerForeign =>
      _listen || env.data.direction == Direction.idToForeign;

  String get _expected =>
      _gap?.expectedField ?? (_answerForeign ? word.foreign : word.indonesian);

  @override
  void initState() {
    super.initState();
    if (_listen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _play({bool slow = false}) => SpeakButton.play(
    context,
    ref,
    splitAlternatives(word.foreign).firstOrNull ?? word.foreign,
    env.data.language,
    slow: slow,
  );

  /// Jawaban pertama yang diterima, untuk dibuka huruf demi huruf.
  String get _hintAnswer =>
      withoutParens(splitAlternatives(_expected).firstOrNull ?? _expected);

  bool get _hasMnemonic => word.mnemonic.isNotEmpty && !_listen;

  /// Kata mirip dulu (kalau ada), lalu satu huruf setiap ketukan.
  String? get _hintText {
    if (_hintLevel == 0) return null;
    final letters = _hintLevel - (_hasMnemonic ? 1 : 0);
    return [
      if (_hasMnemonic) 'Mirip: ${word.mnemonic}',
      if (letters > 0) revealLetters(_hintAnswer, letters),
    ].join('\n');
  }

  int get _maxHint => maxRevealSteps(_hintAnswer) + (_hasMnemonic ? 1 : 0);

  void _hint() {
    if (_hintLevel >= _maxHint) return;
    env.tracker.touch();
    setState(() => _hintLevel++);
  }

  Future<void> _submit() async {
    if (_result != null) {
      await env.onNext();
      return;
    }
    if (_input.text.trim().isEmpty || _busy) return;
    env.tracker.touch();
    final grade = const AnswerGrader().grade(
      input: _input.text,
      expectedField: _expected,
      german: env.data.language.isGerman && _answerForeign,
      requireArticle: env.data.requireArticle,
      otherWordAnswers: _listen
          ? const []
          : [
              ...?_gap?.otherForms,
              ...otherAcceptableAnswers(
                word,
                env.data.words.values,
                _direction,
              ),
            ],
    );
    if (grade.outcome == GradeOutcome.wrong ||
        grade.outcome == GradeOutcome.almost) {
      _confused ??= confusedWord(
        input: _input.text,
        target: word,
        course: env.data.words.values,
        answerForeign: _answerForeign,
      );
    }
    switch (grade.outcome) {
      case GradeOutcome.correct:
        await _finish(
          _almostUsed ? AnswerResult.hampir : AnswerResult.benar,
          grade,
        );
      case GradeOutcome.otherWord:
        setState(() {
          _message = _gap != null
              ? 'Itu bentuk atau kata lain. Coba yang pas di kalimat ini.'
              : 'Itu juga benar, tapi yang dicari kata lain.';
          _messageKind = VerdictKind.info;
        });
        _input.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _input.text.length,
        );
      case GradeOutcome.almost:
        if (_almostUsed) {
          await _finish(AnswerResult.salah, grade);
        } else {
          setState(() {
            _almostUsed = true;
            _message = 'Hampir, cek ejaannya.';
            _messageKind = VerdictKind.almost;
          });
        }
      case GradeOutcome.wrong:
        await _finish(AnswerResult.salah, grade);
    }
    _focus.requestFocus();
  }

  Future<void> _giveUp() => _finish(AnswerResult.nyerah, null);

  Future<void> _finish(AnswerResult result, GradeResult? grade) async {
    setState(() => _busy = true);
    if (result == AnswerResult.benar) {
      answerFeedback(context, correct: true);
    } else if (result.isMiss) {
      answerFeedback(context, correct: false);
    }
    final change = await env.onAnswered(
      result,
      usedHint: _hintLevel > 0,
      mode: env.data.mode,
      direction: _direction,
      confusedWith: _confused,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
      _grade = grade;
      _change = change;
      _message = null;
    });
  }

  void _insert(String ch) {
    final sel = _input.selection;
    final text = _input.text;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    _input.value = TextEditingValue(
      text: text.replaceRange(start, end, ch),
      selection: TextSelection.collapsed(offset: start + ch.length),
    );
    env.tracker.touch();
    _focus.requestFocus();
  }

  String _resultText() {
    final r = _result!;
    final change = _change;
    final ctx = env.data.context;
    final g = _grade;
    final left = change?.chancesLeft;
    final stay = left == null
        ? ''
        : ' · masih Sudah Hafal, sisa $left kesempatan';
    if (r == AnswerResult.nyerah) {
      return ctx.isReview && change?.event == StatusEvent.down
          ? 'Nyerah · kembali ke Belum Hafal'
          : 'Nyerah$stay';
    }
    if (r == AnswerResult.salah) {
      final base = g?.articleProblem ?? false
          ? 'Kata bendanya benar, tapi artikelnya salah atau tidak ditulis'
          : 'Salah';
      return change?.event == StatusEvent.down
          ? '$base · kembali ke Belum Hafal'
          : '$base$stay';
    }
    if (r == AnswerResult.hampir) {
      return ctx.isReview
          ? 'Benar setelah cek ejaan · jadwal ulas jadi besok'
          : 'Benar setelah cek ejaan · status tidak berubah';
    }
    // Benar.
    if (change?.event == StatusEvent.up) return 'Benar · masuk Sudah Hafal';
    if (change?.event == StatusEvent.down) {
      return 'Benar, tapi pakai Bantuan · kembali ke Belum Hafal';
    }
    if (left != null) return 'Benar, tapi pakai Bantuan$stay';
    if (ctx.isReview && !env.repeat) {
      return _hintLevel > 0 ? 'Benar dengan Bantuan' : 'Benar · tetap hafal';
    }
    return 'Benar';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = env.data.language;
    final done = _result != null;
    final ok = done && !_result!.isMiss;
    final foreignRtl = lang.rtl;
    final promptRtl = foreignRtl && !_answerForeign;
    final inputRtl = foreignRtl && _answerForeign;
    // Tema memberi semua IconButton ikon abu-abu, yang tidak terbaca di atas
    // latar biru.
    final speakerStyle = IconButton.styleFrom(
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
    );
    final chars = _answerForeign ? env.data.specialChars : const <String>[];
    // Cara Baca dan Contoh Kalimat baru muncul setelah menjawab benar, supaya
    // tidak membocorkan jawaban. Kalau salah, semuanya ada di panel info.
    final showReading =
        ok && env.data.options.showReading && word.reading.isNotEmpty;
    final showExample =
        ok &&
        env.data.options.showExample &&
        _gap == null &&
        word.example.isNotEmpty;
    final confused = env.data.words[_confused];
    final accent = !done
        ? null
        : (ok
              ? (_result == AnswerResult.hampir ? c.warning : c.success)
              : c.error);

    return AnswerKeys(
      autofocus: false,
      // Kotak ketik terkunci setelah menjawab, jadi Enter ditangani di sini.
      onEnter: done && !_busy ? _submit : null,
      child: Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Dimens.s5,
              Dimens.s3,
              Dimens.s5,
              Dimens.s4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (env.repeat) const RepeatTag(),
                QuestionCard(
                  accent: accent,
                  child: Column(
                    children: [
                      if (_listen) ...[
                        Text(
                          'Dengarkan, lalu ketik kata asingnya',
                          style: t.bodySmall,
                        ),
                        const SizedBox(height: Dimens.s3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.filled(
                              style: speakerStyle,
                              tooltip: 'Putar ulang',
                              iconSize: 36,
                              onPressed: _play,
                              icon: const Icon(Icons.volume_up_outlined),
                            ),
                            const SizedBox(width: Dimens.s4),
                            IconButton.filled(
                              style: speakerStyle,
                              tooltip: 'Putar pelan',
                              iconSize: 36,
                              onPressed: () => _play(slow: true),
                              icon: const Icon(Icons.slow_motion_video),
                            ),
                          ],
                        ),
                        if (done) ...[
                          const SizedBox(height: Dimens.s3),
                          CardWord(word.foreign, rtl: foreignRtl),
                        ],
                      ] else if (_gap != null)
                        _GapQuestion(
                          gap: _gap,
                          word: word,
                          rtl: foreignRtl,
                          done: done,
                          accent: accent ?? c.primary,
                        )
                      else ...[
                        Text(
                          _answerForeign
                              ? 'Tulis dalam bahasa ${lang.name}'
                              : 'Tulis artinya dalam bahasa Indonesia',
                          style: t.bodySmall,
                        ),
                        const SizedBox(height: Dimens.s3),
                        CardWord(word.prompt(_direction), rtl: promptRtl),
                        if (!_answerForeign)
                          Padding(
                            padding: const EdgeInsets.only(top: Dimens.s1),
                            child: SpeakButton(
                              text: word.foreign,
                              language: lang,
                            ),
                          ),
                      ],
                      if (showReading) ...[
                        const SizedBox(height: Dimens.s2),
                        Text(word.reading, style: t.bodyMedium),
                      ],
                      if (showExample) ...[
                        const SizedBox(height: Dimens.s2),
                        Text(
                          word.example,
                          style: t.bodyMedium,
                          textAlign: TextAlign.center,
                          textDirection: foreignRtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                        ),
                        if (word.exampleMeaning.isNotEmpty)
                          Text(
                            word.exampleMeaning,
                            style: t.bodyMedium?.copyWith(
                              color: c.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ],
                  ),
                ),
                if (!done && _hintText != null) ...[
                  const SizedBox(height: Dimens.s3),
                  Verdict(kind: VerdictKind.almost, text: _hintText!),
                ],
                if (!done && _message != null) ...[
                  const SizedBox(height: Dimens.s3),
                  Verdict(kind: _messageKind, text: _message!),
                ],
                if (done) ...[
                  const SizedBox(height: Dimens.s3),
                  Verdict(
                    kind: ok
                        ? (_result == AnswerResult.hampir
                              ? VerdictKind.almost
                              : VerdictKind.correct)
                        : VerdictKind.wrong,
                    text: _resultText(),
                  ),
                  if (ok && (_grade?.viaFolding ?? false)) ...[
                    const SizedBox(height: Dimens.s2),
                    Text(
                      'Ejaan tepatnya: ${_grade!.matchedForm}',
                      style: t.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: Dimens.s3),
                  if (ok) ...[
                    _AnswerLine(word: word, language: lang),
                    WordNote(word.note),
                  ] else ...[
                    if (confused != null) ...[
                      Text(
                        'Tertukar dengan kata lain. Ini bedanya:',
                        style: t.bodyMedium,
                      ),
                      const SizedBox(height: Dimens.s2),
                      WordPairBox(a: word, b: confused, language: lang),
                    ] else
                      SurfaceInfo(word: word, language: lang),
                    const SizedBox(height: Dimens.s2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          final text = await showMnemonicSheet(
                            context,
                            word: word,
                          );
                          if (text != null) await env.onMnemonic(text);
                        },
                        icon: const Icon(Icons.lightbulb_outline),
                        label: Text(
                          word.mnemonic.isEmpty
                              ? 'Buat kata mirip'
                              : 'Ubah kata mirip',
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        _InputBar(
          controller: _input,
          focus: _focus,
          rtl: inputRtl,
          chars: done ? const [] : chars,
          readOnly: done,
          busy: _busy,
          done: done,
          canHint: !done && _hintLevel < _maxHint,
          onChanged: () => env.tracker.touch(),
          onInsert: _insert,
          onHint: _hint,
          onGiveUp: _giveUp,
          onSubmit: _submit,
        ),
      ],
    ),
    );
  }
}

/// Soal Lengkapi Kalimat: kalimat dengan bagian kosong, artinya, dan arti kata
/// yang dicari. Setelah menjawab, bagian kosong diisi jawabannya.
class _GapQuestion extends ConsumerWidget {
  const _GapQuestion({
    required this.gap,
    required this.word,
    required this.rtl,
    required this.done,
    required this.accent,
  });

  final SentenceGap gap;
  final WordData word;
  final bool rtl;
  final bool done;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(
      settingsProvider.select((s) => s.value?.wordScale ?? 1),
    );
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return Column(
      children: [
        Text('Lengkapi kalimatnya', style: t.bodySmall),
        const SizedBox(height: Dimens.s3),
        Text.rich(
          TextSpan(
            children: [
              for (final (i, part) in gap.parts.indexed) ...[
                if (i > 0)
                  TextSpan(
                    text: done ? gap.answer : SentenceGap.blank,
                    style: TextStyle(color: accent),
                  ),
                TextSpan(text: part),
              ],
            ],
          ),
          semanticsLabel: done ? word.example : gap.parts.join(' (kosong) '),
          textAlign: TextAlign.center,
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(
            fontSize: 24 * scale,
            fontWeight: FontWeight.w700,
            color: c.text,
            height: 1.35,
          ),
        ),
        if (word.exampleMeaning.isNotEmpty) ...[
          const SizedBox(height: Dimens.s2),
          Text(
            word.exampleMeaning,
            textAlign: TextAlign.center,
            style: t.bodyLarge?.copyWith(color: c.textSecondary),
          ),
        ],
        const SizedBox(height: Dimens.s3),
        Text(
          'Kata yang dicari: ${word.indonesian}',
          textAlign: TextAlign.center,
          style: t.bodyMedium,
        ),
      ],
    );
  }
}

/// Info lengkap di permukaan solid.
class SurfaceInfo extends StatelessWidget {
  const SurfaceInfo({super.key, required this.word, required this.language});
  final WordData word;
  final Language language;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s4,
        Dimens.s1,
        Dimens.s2,
        Dimens.s1,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Dimens.groupRadius),
      ),
      child: WordInfoPanel(word: word, language: language),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({required this.word, required this.language});
  final WordData word;
  final Language language;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            '${word.indonesian} = ${word.foreign}',
            style: t.bodyLarge,
            textDirection: TextDirection.ltr,
          ),
        ),
        // Di arah Indonesia ke Bahasa Asing, speaker baru muncul setelah
        // menjawab.
        SpeakButton(text: word.foreign, language: language),
      ],
    );
  }
}

/// Kotak ketik, huruf khusus, dan tombol. Tetap terlihat saat keyboard
/// terbuka.
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.focus,
    required this.rtl,
    required this.chars,
    required this.readOnly,
    required this.busy,
    required this.done,
    required this.canHint,
    required this.onChanged,
    required this.onInsert,
    required this.onHint,
    required this.onGiveUp,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool rtl;
  final List<String> chars;
  final bool readOnly;
  final bool busy;
  final bool done;
  final bool canHint;
  final VoidCallback onChanged;
  final ValueChanged<String> onInsert;
  final VoidCallback onHint;
  final VoidCallback onGiveUp;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s4,
        Dimens.s3,
        Dimens.s4,
        Dimens.s3,
      ),
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            focusNode: focus,
            readOnly: readOnly,
            autocorrect: false,
            enableSuggestions: false,
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 20),
            decoration: const InputDecoration(hintText: 'Ketik jawaban'),
            onChanged: (_) => onChanged(),
            onSubmitted: (_) => onSubmit(),
          ),
          if (chars.isNotEmpty) ...[
            const SizedBox(height: Dimens.s2),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final ch in chars)
                    Padding(
                      padding: const EdgeInsets.only(right: Dimens.s2),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: EdgeInsets.zero,
                          textStyle: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () => onInsert(ch),
                        child: Text(ch),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Dimens.s2),
          Row(
            children: [
              if (!done) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canHint ? onHint : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.warning,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s2,
                      ),
                    ),
                    icon: const Icon(Icons.lightbulb_outline, size: 20),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Bantuan'),
                    ),
                  ),
                ),
                const SizedBox(width: Dimens.s2),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onGiveUp,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s2,
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Nyerah'),
                    ),
                  ),
                ),
                const SizedBox(width: Dimens.s2),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : onSubmit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: Dimens.s2),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(done ? 'Lanjut' : 'Periksa'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
