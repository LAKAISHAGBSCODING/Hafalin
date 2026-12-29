import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/answer_keys.dart';
import '../../../domain/choice_builder.dart';
import '../../../domain/models.dart';
import '../session_page.dart' show answerFeedback;
import '../word_info.dart';
import 'card_env.dart';

/// Latihan der / die / das: kata benda tanpa artikel, pilih artikelnya.
class ArticleCard extends StatefulWidget {
  const ArticleCard({super.key, required this.env});
  final CardEnv env;

  @override
  State<ArticleCard> createState() => _ArticleCardState();
}

class _ArticleCardState extends State<ArticleCard> {
  String? _picked;

  Future<void> _pick(String a, String correct) async {
    if (_picked != null) return;
    setState(() => _picked = a);
    final ok = a == correct;
    answerFeedback(context, correct: ok);
    await widget.env.onAnswered(
      ok ? AnswerResult.benar : AnswerResult.salah,
      usedHint: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final parts = const ArticleRule().of(env.word);
    final c = context.colors;
    final t = Theme.of(context).textTheme;

    if (parts == null) {
      return Padding(
        padding: const EdgeInsets.all(Dimens.s5),
        child: Column(
          children: [
            const Verdict(
              kind: VerdictKind.info,
              text: 'Kata ini tidak punya artikel. Kartu dilewati.',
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
    final ok = _picked == parts.article;
    return AnswerKeys(
      count: ArticleRule.articles.length,
      onNumber: done
          ? null
          : (i) => _pick(ArticleRule.articles.elementAt(i), parts.article),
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
                  accent: !done ? null : (ok ? c.success : c.error),
                  child: Column(
                    children: [
                      Text(env.word.indonesian, style: t.bodySmall),
                      const SizedBox(height: Dimens.s3),
                      CardWord(
                        done
                            ? '${parts.article} ${parts.noun}'
                            : '___ ${parts.noun}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Dimens.s4),
                Row(
                  children: [
                    for (final a in ArticleRule.articles) ...[
                      Expanded(
                        child: _ArticleButton(
                          label: a,
                          state: !done
                              ? null
                              : a == parts.article
                              ? true
                              : (a == _picked ? false : null),
                          onTap: done ? null : () => _pick(a, parts.article),
                        ),
                      ),
                      if (a != ArticleRule.articles.last)
                        const SizedBox(width: Dimens.s2),
                    ],
                  ],
                ),
                if (done) ...[
                  const SizedBox(height: Dimens.s4),
                  Verdict(
                    kind: ok ? VerdictKind.correct : VerdictKind.wrong,
                    text: ok ? 'Benar' : 'Salah, yang benar ${parts.article}',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(env.word.foreign, style: t.bodyLarge),
                      ),
                      SpeakButton(
                        text: '${parts.article} ${parts.noun}',
                        language: env.data.language,
                      ),
                    ],
                  ),
                  WordNote(env.word.note),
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

class _ArticleButton extends StatelessWidget {
  const _ArticleButton({
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String label;

  /// true benar, false salah dipilih, null biasa.
  final bool? state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = state == null ? c.border : (state! ? c.success : c.error);
    return OutlinedButton(
      onPressed: onTap ?? () {},
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 64),
        side: BorderSide(
          color: state == null ? Colors.transparent : color,
          width: 2,
        ),
        backgroundColor: state == null ? c.surface : c.tint(color),
        foregroundColor: c.text,
        textStyle: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label),
          if (state != null) ...[
            const SizedBox(width: Dimens.s1),
            Icon(state! ? Icons.check : Icons.close, size: 20, color: color),
          ],
        ],
      ),
    );
  }
}
