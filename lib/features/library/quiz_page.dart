import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/answer_keys.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide_page.dart';
import '../../domain/grammar.dart' show questionBlank;
import '../../domain/language.dart';
import '../../domain/marked_text.dart';
import '../../domain/quiz.dart';
import '../games/game_frame.dart';
import '../session/cards/card_env.dart';
import '../session/cards/choice_card.dart';
import '../session/session_page.dart' show answerFeedback, warmUpSounds;
import '../session/word_info.dart' show SpeakButton, autoSpeak;
import 'marked_text.dart';

/// Buka latihan. [build] dipanggil lagi setiap diulang, supaya urutan dan
/// pilihannya berubah.
Future<void> startQuiz(
  BuildContext context, {
  required String title,
  required Language language,
  required List<QuizItem> Function(Random rng) build,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute(
    builder: (_) => WidePage(
      child: QuizPage(title: title, language: language, build: build),
    ),
  ),
);

/// Latihan pilihan untuk grammar dan percakapan. Hasilnya tidak disimpan dan
/// status hafal kata tidak berubah.
class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({
    super.key,
    required this.title,
    required this.language,
    required this.build,
  });
  final String title;
  final Language language;
  final List<QuizItem> Function(Random rng) build;

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  final _rng = Random();
  late final _tts = ref.read(ttsProvider);
  late List<QuizItem> _queue;
  final _missed = <QuizItem>[];

  /// Jumlah soal sebelum yang salah diulang.
  int _total = 0;
  int _index = 0;
  int? _picked;

  @override
  void initState() {
    super.initState();
    _tts;
    warmUpSounds(ref);
    _start();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  void _start() {
    _queue = widget.build(_rng);
    _total = _queue.length;
    _missed.clear();
    _index = 0;
    _picked = null;
  }

  bool get _repeat => _index >= _total;

  void _pick(int i) {
    if (_picked != null) return;
    final q = _queue[_index];
    final ok = i == q.correct;
    answerFeedback(context, correct: ok);
    if (q.sentence.isNotEmpty) autoSpeak(context, q.sentence, widget.language);
    setState(() {
      _picked = i;
      // Yang salah diulang sekali di akhir.
      if (!ok && !_repeat) {
        _missed.add(q);
        _queue.add(q);
      }
    });
  }

  void _next() {
    _tts.stop();
    setState(() {
      _index++;
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    if (_queue.isEmpty) {
      return GameFrame(
        title: title,
        done: 0,
        total: 0,
        child: const EmptyView(
          icon: Icons.quiz_outlined,
          title: 'Belum ada soal',
          message: 'Isinya masih terlalu sedikit untuk dijadikan soal.',
        ),
      );
    }
    if (_index >= _queue.length) {
      final right = _total - _missed.length;
      return GameFrame(
        title: title,
        // Sudah selesai, jadi hitungan soal tidak perlu tampil lagi.
        done: 0,
        total: 0,
        bottom: GameEndActions(
          onAgain: () => setState(_start),
          againLabel: 'Ulangi',
        ),
        child: GameEnd(
          title: 'Latihan selesai',
          message: _missed.isEmpty
              ? 'Semua $_total soal benar sejak percobaan pertama.'
              : right == 0
              ? 'Semuanya sempat salah. Baca lagi, lalu ulangi kapan saja.'
              : '$right dari $_total soal benar sejak percobaan pertama.',
          missed: [
            for (final q in _missed)
              q.sentence.isEmpty
                  ? (q.answer, q.question)
                  : (
                      q.sentence,
                      q.meaning.isEmpty ? plainText(q.reason) : q.meaning,
                    ),
          ],
          language: widget.language,
        ),
      );
    }
    final done = _picked != null;
    return AnswerKeys(
      count: _queue[_index].options.length,
      onNumber: done ? null : _pick,
      onEnter: done ? _next : null,
      child: GameFrame(
      title: title,
      done: _index + (done ? 1 : 0),
      total: _queue.length,
      bottom: done
          ? SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _next,
                child: const Text('Lanjut'),
              ),
            )
          : null,
      child: AnimatedSwitcher(
        duration: Motion.of(context, Motion.page),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(
          key: ValueKey(_index),
          child: _question(context, _queue[_index]),
        ),
      ),
      ),
    );
  }

  Widget _question(BuildContext context, QuizItem q) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final rtl = widget.language.rtl;
    final picked = _picked;
    final done = picked != null;
    final before = q.before;
    // Jawaban yang benar mengisi bagian kosong setelah dijawab.
    final question = done
        ? q.question.replaceAll(questionBlank, '**${q.answer}**')
        : q.question;
    final muted = t.bodyMedium?.copyWith(color: c.textSecondary);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimens.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_repeat) const RepeatTag(),
          Text(q.source, style: t.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: Dimens.s2),
          QuestionCard(
            child: Column(
              children: [
                Text(q.instruction, style: t.bodySmall),
                if (before != null) ...[
                  const SizedBox(height: Dimens.s3),
                  Text(
                    before.speaker.isEmpty
                        ? plainText(before.sentence)
                        : '${before.speaker}: ${plainText(before.sentence)}',
                    style: q.question.isEmpty ? t.titleLarge : muted,
                    textAlign: TextAlign.center,
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  ),
                  if (q.question.isEmpty && before.meaning.isNotEmpty) ...[
                    const SizedBox(height: Dimens.s1),
                    Text(
                      before.meaning,
                      style: muted,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
                if (question.isNotEmpty) ...[
                  const SizedBox(height: Dimens.s3),
                  MarkedText(
                    question,
                    rtl: rtl && q.questionForeign,
                    textAlign: TextAlign.center,
                    style: t.titleLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ],
                if (q.hint.isNotEmpty) ...[
                  const SizedBox(height: Dimens.s2),
                  Text(q.hint, style: muted, textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
          const SizedBox(height: Dimens.s4),
          for (final (i, o) in q.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: Dimens.s2),
              child: AnswerOption(
                text: o,
                rtl: rtl && q.optionsForeign,
                state: !done
                    ? OptionState.idle
                    : i == q.correct
                    ? OptionState.correct
                    : i == picked
                    ? OptionState.wrong
                    : OptionState.dim,
                onTap: () => _pick(i),
              ),
            ),
          if (done) ...[
            const SizedBox(height: Dimens.s2),
            Verdict(
              kind: picked == q.correct
                  ? VerdictKind.correct
                  : VerdictKind.wrong,
              text: picked == q.correct ? 'Benar' : 'Salah',
            ),
            if (q.sentence.isNotEmpty || q.reason.isNotEmpty) ...[
              const SizedBox(height: Dimens.s2),
              ListGroup(
                indent: Dimens.s4,
                children: [
                  if (q.sentence.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Dimens.s4,
                        Dimens.s2,
                        Dimens.s1,
                        Dimens.s2,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  q.sentence,
                                  style: t.titleSmall,
                                  textDirection: rtl
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                ),
                                if (q.meaning.isNotEmpty)
                                  Text(q.meaning, style: muted),
                              ],
                            ),
                          ),
                          SpeakButton(
                            text: q.sentence,
                            language: widget.language,
                          ),
                        ],
                      ),
                    ),
                  if (q.reason.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(Dimens.s4),
                      child: MarkedText(q.reason),
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
