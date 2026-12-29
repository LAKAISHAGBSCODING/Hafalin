import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/answer_keys.dart';
import '../../../core/widgets/common.dart';
import '../../../domain/choice_builder.dart';
import '../../../domain/confusion.dart';
import '../../../domain/models.dart';
import '../../../domain/word_view.dart';
import '../session_page.dart' show answerFeedback;
import '../word_info.dart';
import 'card_env.dart';

/// Mode 4 Pilihan: 1 benar, 3 pengecoh dari pembelajaran yang sama.
class ChoiceCard extends ConsumerStatefulWidget {
  const ChoiceCard({super.key, required this.env});
  final CardEnv env;

  @override
  ConsumerState<ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends ConsumerState<ChoiceCard> {
  late final ChoiceQuestion? _q = const ChoiceBuilder().build(
    widget.env.word,
    widget.env.data.words.values.toList(),
    widget.env.data.direction,
    Random(),
  );
  int? _picked;

  Future<void> _pick(int i) async {
    if (_picked != null || _q == null) return;
    setState(() => _picked = i);
    // Pilihan berbahasa asing langsung diucapkan saat diketuk.
    final env = widget.env;
    if (env.data.direction == Direction.idToForeign) {
      autoSpeak(context, _q.options[i], env.data.language);
    }
    final ok = i == _q.correctIndex;
    answerFeedback(context, correct: ok);
    await widget.env.onAnswered(
      ok ? AnswerResult.benar : AnswerResult.salah,
      usedHint: false,
      confusedWith: ok
          ? null
          : confusedWord(
              input: _q.options[i],
              target: env.word,
              course: env.data.words.values,
              answerForeign: env.data.direction == Direction.idToForeign,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final q = _q;
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final d = env.data.direction;
    final lang = env.data.language;
    final WordData word = env.word;

    if (q == null) {
      return Padding(
        padding: const EdgeInsets.all(Dimens.s5),
        child: Column(
          children: [
            const Verdict(
              kind: VerdictKind.info,
              text: 'Pengecoh untuk kata ini kurang. Kartu dilewati.',
            ),
            const SizedBox(height: Dimens.s4),
            FilledButton(
              onPressed: () async {
                await env.onAnswered(AnswerResult.benar, usedHint: false);
                await env.onNext();
              },
              child: const Text('Lanjut'),
            ),
          ],
        ),
      );
    }

    final done = _picked != null;
    return AnswerKeys(
      count: q.options.length,
      onNumber: done ? null : _pick,
      onEnter: done ? env.onNext : null,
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
                  child: Column(
                    children: [
                      Text('Pilih jawabannya', style: t.bodySmall),
                      const SizedBox(height: Dimens.s3),
                      CardWord(
                        word.prompt(d),
                        rtl: lang.rtl && d == Direction.foreignToId,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Dimens.s4),
                for (var i = 0; i < q.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Dimens.s2),
                    child: AnswerOption(
                      text: q.options[i],
                      rtl: lang.rtl && d == Direction.idToForeign,
                      state: !done
                          ? OptionState.idle
                          : i == q.correctIndex
                          ? OptionState.correct
                          : i == _picked
                          ? OptionState.wrong
                          : OptionState.dim,
                      onTap: () => _pick(i),
                    ),
                  ),
                if (done) ...[
                  const SizedBox(height: Dimens.s2),
                  Verdict(
                    kind: _picked == q.correctIndex
                        ? VerdictKind.correct
                        : VerdictKind.wrong,
                    text: _picked == q.correctIndex ? 'Benar' : 'Salah',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${word.indonesian} = ${word.foreign}',
                          style: t.bodyLarge,
                        ),
                      ),
                      SpeakButton(text: word.foreign, language: lang),
                    ],
                  ),
                  WordNote(word.note),
                ],
              ],
            ),
          ),
        ),
        if (done)
          Container(
            padding: const EdgeInsets.all(Dimens.s4),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: env.onNext,
                  child: const Text('Lanjut'),
                ),
              ),
            ),
          ),
      ],
      ),
    );
  }
}

/// Keadaan satu pilihan setelah atau sebelum menjawab.
enum OptionState { idle, correct, wrong, dim }

/// Tombol satu pilihan jawaban.
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.text,
    required this.state,
    required this.onTap,
    required this.rtl,
  });

  final String text;
  final OptionState state;
  final VoidCallback onTap;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (border, icon) = switch (state) {
      OptionState.correct => (c.success, Icons.check_circle_outline),
      OptionState.wrong => (c.error, Icons.cancel_outlined),
      _ => (Colors.transparent, null),
    };
    return Pressable(
      enabled: state == OptionState.idle,
      child: Material(
        color: state == OptionState.correct || state == OptionState.wrong
            ? c.tint(border)
            : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimens.groupRadius),
          side: BorderSide(color: border, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Dimens.groupRadius),
          onTap: state == OptionState.idle ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimens.s4,
                vertical: Dimens.s3,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      text,
                      textDirection: rtl
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: state == OptionState.dim
                            ? c.textSecondary
                            : c.text,
                      ),
                    ),
                  ),
                  if (icon != null) Icon(icon, color: border),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
