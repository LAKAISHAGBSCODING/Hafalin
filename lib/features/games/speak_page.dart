import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/answer_keys.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide_page.dart';
import '../../domain/language.dart';
import '../../domain/pronunciation.dart';
import '../../services/speech_service.dart';
import '../course/course_providers.dart';
import '../session/cards/card_env.dart';
import '../session/session_page.dart' show answerFeedback, warmUpSounds;
import '../session/word_info.dart' show SpeakButton;
import 'game_frame.dart';
import 'hold_mic.dart';
import 'score_view.dart';

/// Paling banyak sekali latihan.
const _maxItems = 15;

/// Satu kata atau kalimat yang diucapkan.
class SpeakItem {
  const SpeakItem(
    this.text, {
    this.meaning = '',
    this.reading = '',
    this.sentence = false,
  });
  final String text;
  final String meaning;
  final String reading;
  final bool sentence;
}

/// Buka latihan mengucapkan, misalnya contoh kalimat grammar.
Future<void> startSpeaking(
  BuildContext context, {
  required Language language,
  required List<SpeakItem> items,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        WidePage(child: SpeakPractice(language: language, items: items)),
  ),
);

/// Ucapkan untuk kata di sebuah pembelajaran.
class SpeakPage extends ConsumerStatefulWidget {
  const SpeakPage({super.key, required this.courseId, this.wordIds});
  final int courseId;

  /// Kalau diisi, hanya kata ini (misalnya satu kategori).
  final List<int>? wordIds;

  @override
  ConsumerState<SpeakPage> createState() => _SpeakPageState();
}

class _SpeakPageState extends ConsumerState<SpeakPage> {
  /// Diambil sekali, supaya latihan tidak berubah di tengah jalan.
  List<SpeakItem>? _items;

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId)).value;
    if (course == null || words == null) {
      return const GameFrame(
        title: 'Ucapkan',
        done: 0,
        total: 0,
        child: LoadingView(),
      );
    }
    final only = widget.wordIds?.toSet();
    return SpeakPractice(
      language: Language.of(course.language),
      items: _items ??= [
        for (final w in words)
          if (only == null || only.contains(w.id))
            SpeakItem(w.foreign, meaning: w.indonesian, reading: w.reading),
      ],
    );
  }
}

/// Baca keras-keras, lalu lihat seberapa jelas dikenali. Hanya latihan,
/// status kata dan riwayat tidak berubah.
class SpeakPractice extends ConsumerStatefulWidget {
  const SpeakPractice({super.key, required this.language, required this.items});
  final Language language;
  final List<SpeakItem> items;

  @override
  ConsumerState<SpeakPractice> createState() => _SpeakPracticeState();
}

class _SpeakPracticeState extends ConsumerState<SpeakPractice> {
  final _rng = Random();
  late final _tts = ref.read(ttsProvider);
  late final AppLifecycleListener _lifecycle;
  late final Language _lang = widget.language;
  late List<SpeakItem> _items;

  int _index = 0;
  late final _turn = SpeechTurn(ref.read(speechProvider), _tts);
  PronunciationScore? _score;

  /// Nilai terbaik per urutan yang sudah dicoba.
  final _best = <int, int>{};

  @override
  void initState() {
    super.initState();
    _turn;
    warmUpSounds(ref);
    _lifecycle = AppLifecycleListener(onHide: _turn.cancel);
    _start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _turn.dispose();
    _tts.stop();
    super.dispose();
  }

  void _start() {
    _items = ([...widget.items]..shuffle(_rng)).take(_maxItems).toList();
    _best.clear();
    _index = 0;
    _score = null;
  }

  Future<void> _listen() async {
    final at = _index;
    final item = _items[at];
    if (_score != null) setState(() => _score = null);
    final heard = await _turn.start(_lang);
    if (!mounted || heard == null || at != _index) return;
    final score = scorePronunciation(
      item.text,
      heard,
      _lang,
      reading: item.reading,
      sentence: item.sentence,
    );
    if (score == null) {
      _turn.fail(speechMessage(SpeechProblem.nothing, _lang));
      return;
    }
    answerFeedback(context, correct: score.grade != PronunciationGrade.poor);
    setState(() {
      _score = score;
      _best[at] = max(_best[at] ?? 0, score.percent);
    });
  }

  /// Dengan keyboard: Enter untuk mulai, Enter lagi untuk selesai.
  void _enter() {
    if (_turn.active) {
      _turn.release();
    } else if (_score != null) {
      _next();
    } else {
      _listen();
    }
  }

  void _next() {
    _tts.stop();
    _turn.clear();
    setState(() {
      _index++;
      _score = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Ucapkan';
    final list = _items;
    if (list.isEmpty) {
      return const GameFrame(
        title: title,
        done: 0,
        total: 0,
        child: EmptyView(
          icon: Icons.mic_none_rounded,
          title: 'Belum ada isinya',
          message: 'Tambahkan dulu untuk mulai latihan mengucapkan.',
        ),
      );
    }
    if (_index >= list.length) return _end(title, list);

    final tried = _best.containsKey(_index);
    return AnswerKeys(
      onEnter: _enter,
      child: GameFrame(
        title: title,
        done: _index + (tried ? 1 : 0),
        total: list.length,
        bottom: HoldMic(
          turn: _turn,
          onStart: _listen,
          left: tried
              ? null
              : TextButton(onPressed: _next, child: const Text('Lewati')),
          right: tried
              ? FilledButton(onPressed: _next, child: const Text('Lanjut'))
              : null,
        ),
        child: _card(context, list[_index]),
      ),
    );
  }

  Widget _end(String title, List<SpeakItem> list) {
    final tried = _best.length;
    final average = tried == 0
        ? 0
        : (_best.values.reduce((a, b) => a + b) / tried).round();
    return GameFrame(
      title: title,
      done: 0,
      total: 0,
      bottom: GameEndActions(
        onAgain: () => setState(_start),
        againLabel: 'Ulangi',
      ),
      child: GameEnd(
        title: 'Latihan selesai',
        message: tried == 0
            ? 'Belum ada yang diucapkan.'
            : '$tried ${list.first.sentence ? 'kalimat' : 'kata'} '
                  'diucapkan, rata-rata $average%.',
        missedTitle: 'Perlu diulang',
        missed: [
          for (final (i, x) in list.indexed)
            if (_best[i] case final int p
                when PronunciationScore.gradeOf(p) != PronunciationGrade.good)
              (x.text, x.meaning.isEmpty ? '$p%' : '${x.meaning} · $p%'),
        ],
        language: _lang,
      ),
    );
  }

  Widget _card(BuildContext context, SpeakItem item) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = _lang;
    final direction = lang.rtl ? TextDirection.rtl : TextDirection.ltr;
    final muted = t.bodyMedium?.copyWith(color: c.textSecondary);
    final score = _score;

    final big = item.sentence ? t.titleLarge : t.headlineMedium;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimens.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuestionCard(
            accent: score == null ? null : scoreColor(context, score.percent),
            child: Column(
              children: [
                Text(
                  'Ucapkan dalam bahasa ${lang.name}',
                  style: t.bodySmall,
                ),
                const SizedBox(height: Dimens.s3),
                if (score == null)
                  Text(
                    item.text,
                    style: big,
                    textAlign: TextAlign.center,
                    textDirection: direction,
                  )
                else
                  ScoredText(
                    score,
                    language: lang,
                    style: big,
                    textAlign: TextAlign.center,
                  ),
                if (item.reading.isNotEmpty) ...[
                  const SizedBox(height: Dimens.s1),
                  Text(item.reading, style: muted, textAlign: TextAlign.center),
                ],
                if (item.meaning.isNotEmpty) ...[
                  const SizedBox(height: Dimens.s1),
                  Text(
                    item.meaning,
                    style: t.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: Dimens.s2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SpeakButton(text: item.text, language: lang),
                    SpeakButton(text: item.text, language: lang, slow: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Dimens.s4),
          if (score != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                '${score.percent}%',
                style: t.headlineMedium?.copyWith(
                  color: scoreColor(context, score.percent),
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: Dimens.s2),
            Verdict(
              kind: switch (score.grade) {
                PronunciationGrade.good => VerdictKind.correct,
                PronunciationGrade.close => VerdictKind.almost,
                PronunciationGrade.poor => VerdictKind.wrong,
              },
              text: switch (score.grade) {
                PronunciationGrade.good => 'Jelas sekali',
                PronunciationGrade.close => 'Hampir pas',
                PronunciationGrade.poor => 'Belum pas, dengarkan lalu ulangi',
              },
            ),
            const SizedBox(height: Dimens.s3),
            Text(
              'Terdengar: ${score.heard}',
              style: muted,
              textAlign: TextAlign.center,
            ),
          ],
          if (_index == 0 && score == null) ...[
            const SizedBox(height: Dimens.s4),
            Text(
              speechNotice,
              style: t.bodySmall?.copyWith(color: c.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
