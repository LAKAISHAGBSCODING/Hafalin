import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/answer_keys.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/choice_builder.dart';
import '../../domain/models.dart';
import '../../domain/session_engine.dart';
import '../../domain/word_view.dart';
import '../../services/activity_tracker.dart';
import '../session/cards/card_env.dart';
import '../session/result_widgets.dart';
import '../session/session_page.dart' show answerFeedback, warmUpSounds;
import '../session/word_info.dart' show AutoSpeakButton, autoSpeak;
import '../study/study_service.dart';
import 'practice_providers.dart';

/// Kilat: 4 Pilihan sebanyak mungkin dalam 60 detik, atau Santai tanpa waktu. Tidak ada pengulangan di
/// akhir. Jawaban benar terlihat sebentar setiap kali salah.
class KilatPage extends ConsumerStatefulWidget {
  const KilatPage({super.key, required this.courseId, this.wordIds});
  final int courseId;

  /// Kalau diisi, soal hanya dari kata ini (misalnya satu kategori). Pilihan
  /// pengecoh tetap dari semua kata. Skornya tidak dihitung sebagai rekor.
  final List<int>? wordIds;

  @override
  ConsumerState<KilatPage> createState() => _KilatPageState();
}

enum _Phase { ready, playing, done }

class _KilatPageState extends ConsumerState<KilatPage> {
  static const duration = Duration(seconds: 60);
  static const revealTime = Duration(milliseconds: 1100);

  final _rng = Random();
  late final ActivityTracker _tracker = ActivityTracker(
    clock: ref.read(clockProvider),
  );

  /// Santai: tanpa waktu dan tanpa rekor.
  bool _relaxed = false;

  _Phase _phase = _Phase.ready;
  PracticeAvailability? _a;
  StudySession? _session;
  Timer? _timer;
  DateTime? _endAt;
  int _left = 60;

  WordData? _word;
  ChoiceQuestion? _q;
  int? _picked;
  int _score = 0;
  int _answered = 0;
  bool _newRecord = false;
  int? _best;
  final _seen = <int>{};
  final _wrong = <int>[];
  final _wordsById = <int, Word>{};

  @override
  void initState() {
    super.initState();
    warmUpSounds(ref);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _begin(PracticeAvailability a) async {
    final ids = _targets(a).map((w) => w.id).toList();
    final id = await ref
        .read(studyServiceProvider)
        .startPractice(
          courseId: widget.courseId,
          type: PracticeType.kilat,
          mode: CardMode.pilihan,
          direction: Direction.idToForeign,
          wordIds: ids,
        );
    if (id == null) return;
    final session = await ref.read(sessionRepoProvider).get(id);
    _wordsById
      ..clear()
      ..addAll({for (final w in a.words) w.id: w});
    setState(() {
      _a = a;
      _session = session;
      _phase = _Phase.playing;
      _score = 0;
      _answered = 0;
      _seen.clear();
      _wrong.clear();
      _best = a.kilatBest;
      _endAt = ref.read(clockProvider)().add(duration);
      _left = duration.inSeconds;
    });
    _tracker.touch();
    _nextQuestion();
    if (_relaxed) return;
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final left = _endAt!.difference(ref.read(clockProvider)()).inSeconds;
      if (left <= 0) {
        _finish();
      } else if (left != _left) {
        setState(() => _left = left);
      }
    });
  }

  /// Kata yang ditanyakan: semua kata, atau hanya kata kategori.
  List<Word> _targets(PracticeAvailability a) {
    final only = widget.wordIds?.toSet();
    if (only == null) return a.words;
    final list = a.words.where((w) => only.contains(w.id)).toList();
    return list.isEmpty ? a.words : list;
  }

  void _nextQuestion() {
    final pool = _a!.words.map((w) => w.data).toList();
    final targets = _targets(_a!).map((w) => w.data).toList();
    for (var tries = 0; tries < 20; tries++) {
      final w = targets[_rng.nextInt(targets.length)];
      if (w.id == _word?.id && targets.length > 1) continue;
      final q = const ChoiceBuilder().build(
        w,
        pool,
        Direction.idToForeign,
        _rng,
      );
      if (q != null) {
        setState(() {
          _word = w;
          _q = q;
          _picked = null;
        });
        return;
      }
    }
    _finish();
  }

  Future<void> _pick(int i) async {
    if (_picked != null || _phase != _Phase.playing) return;
    // Pilihan selalu bahasa asing di Kilat: ucapkan kata yang diketuk.
    autoSpeak(context, _q!.options[i], _a!.language);
    final ok = i == _q!.correctIndex;
    setState(() {
      _picked = i;
      _answered++;
      if (ok) {
        _score++;
      } else {
        if (!_wrong.contains(_word!.id)) _wrong.add(_word!.id);
      }
    });
    answerFeedback(context, correct: ok);
    final row = _wordsById[_word!.id];
    if (row != null && _session != null) {
      final first = _seen.add(row.id);
      await ref
          .read(studyServiceProvider)
          .recordAnswer(
            session: _session!,
            word: row,
            options: const SessionOptions(
              context: AnswerContext.kilat,
              practice: PracticeType.kilat,
            ),
            mode: CardMode.pilihan,
            direction: Direction.idToForeign,
            firstAttempt: first,
            result: ok ? AnswerResult.benar : AnswerResult.salah,
            usedHint: false,
            activeMs: _tracker.takeMs(),
          );
    }
    if (ok) {
      if (mounted && _phase == _Phase.playing) _nextQuestion();
    } else {
      await Future<void>.delayed(revealTime);
      if (mounted && _phase == _Phase.playing) _nextQuestion();
    }
  }

  Future<void> _finish() async {
    if (_phase != _Phase.playing) return;
    _timer?.cancel();
    setState(() => _phase = _Phase.done);
    final now = ref.read(clockProvider)();
    final record =
        !_relaxed &&
        widget.wordIds == null &&
        await ref
            .read(courseRepoProvider)
            .saveKilatScore(widget.courseId, _score, now);
    final s = _session;
    if (s != null) {
      final state = SessionState(phase: SessionPhase.done, queue: []);
      await ref
          .read(sessionRepoProvider)
          .saveState(s.id, state, addActiveMs: _tracker.takeMs(), now: now);
    }
    await ref.read(studyServiceProvider).afterSessionFinished();
    if (!mounted) return;
    setState(() {
      _newRecord = record;
      if (record) _best = _score;
    });
  }

  @override
  Widget build(BuildContext context) {
    final avail = ref.watch(practiceAvailabilityProvider(widget.courseId));
    return PopScope(
      canPop: _phase != _Phase.playing,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_relaxed) return _finish();
        final ok = await confirm(
          context,
          title: 'Hentikan Kilat?',
          message: 'Skor saat ini tidak dihitung sebagai rekor.',
          confirmLabel: 'Hentikan',
        );
        if (ok && context.mounted) {
          _timer?.cancel();
          setState(() => _phase = _Phase.ready);
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kilat'),
          actions: [
            const AutoSpeakButton(),
            if (_phase == _Phase.playing && !_relaxed)
              Padding(
                padding: const EdgeInsets.only(right: Dimens.s4),
                child: Center(
                  child: Text(
                    '${_left}s',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.colors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          // Bar tombol di layar akhir mengisi sampai tepi bawah.
          bottom: _phase != _Phase.done,
          child: AsyncView(
            value: avail,
            data: (a) => switch (_phase) {
              _Phase.ready => _ready(a),
              _Phase.playing => _playing(),
              _Phase.done => _done(a),
            },
          ),
        ),
      ),
    );
  }

  Widget _ready(PracticeAvailability a) {
    final t = Theme.of(context).textTheme;
    final reason = a.reasons[PracticeType.kilat];
    return Padding(
      padding: const EdgeInsets.all(Dimens.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Segments<bool>(
            values: const [true, false],
            selected: _relaxed,
            label: (v) => v ? 'Santai' : '60 detik',
            onSelected: (v) => setState(() => _relaxed = v),
          ),
          const SizedBox(height: Dimens.s5),
          Text(
            _relaxed
                ? 'Jawab 4 Pilihan sepuasnya, tanpa waktu dan tanpa rekor. '
                      'Berhenti kapan saja.'
                : 'Jawab 4 Pilihan sebanyak mungkin dalam 60 detik. Kalau '
                      'salah, jawaban yang benar terlihat sebentar.',
            style: t.bodyLarge,
          ),
          const SizedBox(height: Dimens.s4),
          Text(
            _relaxed
                ? 'Soal dari ${_targets(a).length} kata.'
                : widget.wordIds != null
                ? 'Soal hanya dari ${_targets(a).length} kata yang sedang '
                      'dipelajari. '
                      'Skornya tidak dihitung sebagai rekor.'
                : a.kilatBest == null
                ? 'Belum ada rekor.'
                : 'Rekor pribadi: ${a.kilatBest}',
            style: t.titleMedium,
          ),
          if (reason != null) ...[
            const SizedBox(height: Dimens.s4),
            Text(reason, style: t.bodyMedium),
          ],
          const Spacer(),
          FilledButton(
            onPressed: reason == null ? () => _begin(a) : null,
            child: const Text('Mulai'),
          ),
        ],
      ),
    );
  }

  /// Warna pilihan setelah menjawab: benar, salah dipilih, atau biasa.
  Color? _shade(int i, ChoiceQuestion q) => _picked == null
      ? null
      : i == q.correctIndex
      ? context.colors.success
      : i == _picked
      ? context.colors.error
      : null;

  Widget _playing() {
    final q = _q;
    final w = _word;
    if (q == null || w == null) return const LoadingView();
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final lang = _a!.language;
    return AnswerKeys(
      count: q.options.length,
      onNumber: _pick,
      child: Column(
      children: [
        if (!_relaxed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.s5),
            child: ThinProgress(value: _left / duration.inSeconds, height: 4),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Dimens.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _relaxed ? '$_score benar dari $_answered' : 'Skor $_score',
                  style: t.titleSmall,
                ),
                const SizedBox(height: Dimens.s3),
                QuestionCard(child: CardWord(w.indonesian)),
                const SizedBox(height: Dimens.s4),
                for (var i = 0; i < q.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Dimens.s2),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(58),
                        backgroundColor: _shade(i, q) == null
                            ? c.surface
                            : c.tint(_shade(i, q)!),
                        side: BorderSide(
                          color: _shade(i, q) ?? Colors.transparent,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            Dimens.groupRadius,
                          ),
                        ),
                      ),
                      onPressed: () => _pick(i),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              q.options[i],
                              textDirection: lang.rtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 18,
                                color: c.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_picked != null && i == q.correctIndex)
                            Icon(Icons.check_circle_outline, color: c.success),
                          if (_picked != null &&
                              i == _picked &&
                              i != q.correctIndex)
                            Icon(Icons.cancel_outlined, color: c.error),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (_relaxed)
          BottomBar(
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s4),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _finish,
                  child: const Text('Selesai'),
                ),
              ),
            ),
          ),
      ],
    ),
    );
  }

  Widget _done(PracticeAvailability a) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Dimens.s5),
            children: [
              Text(
                _relaxed ? 'Selesai' : 'Waktu habis',
                style: t.headlineMedium,
              ),
              if (!_relaxed) ...[
                const SizedBox(height: Dimens.s2),
                Text(
                  widget.wordIds != null
                      ? 'Latihan kategori, tidak dihitung sebagai rekor.'
                      : _newRecord
                      ? 'Rekor baru!'
                      : 'Rekor pribadi: ${_best ?? _score}',
                  style: t.bodyLarge?.copyWith(
                    color: _newRecord ? c.success : c.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: Dimens.s5),
              ResultSummary(
                stats: [
                  ResultStat(Icons.check_rounded, c.success, _score, 'benar'),
                  ResultStat(
                    Icons.close_rounded,
                    c.error,
                    _answered - _score,
                    'salah',
                  ),
                ],
              ),
              ...resultSection(
                title: 'Salah',
                items: resultItems([
                  for (final id in _wrong) _wordsById[id]?.data,
                ]),
                language: a.language,
              ),
            ],
          ),
        ),
        BottomBar(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.pop(),
                      child: const Text('Selesai'),
                    ),
                  ),
                  const SizedBox(width: Dimens.s3),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        ref.invalidate(
                          practiceAvailabilityProvider(widget.courseId),
                        );
                        setState(() => _phase = _Phase.ready);
                      },
                      child: const Text('Main lagi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
