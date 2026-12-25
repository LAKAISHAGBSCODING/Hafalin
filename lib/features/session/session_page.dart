import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/session_engine.dart';
import '../../domain/status_rules.dart';
import '../../domain/word_view.dart';
import '../../services/activity_tracker.dart';
import '../../services/tts_service.dart';
import '../study/study_service.dart';
import 'cards/article_card.dart';
import 'cards/card_env.dart';
import 'cards/choice_card.dart';
import 'cards/flip_card.dart';
import 'cards/type_card.dart';
import 'end_view.dart';
import 'reminder_offer.dart';
import 'session_data.dart';
import 'study_view.dart';
import 'word_info.dart';

/// Layar sesi: Layar Hafalan, kartu, lalu Layar Akhir Sesi. Navigasi bawah
/// disembunyikan.
class SessionPage extends ConsumerWidget {
  const SessionPage({super.key, required this.sessionId});
  final int sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(sessionDataProvider(sessionId));
    return data.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          error: e,
          onRetry: () => ref.invalidate(sessionDataProvider(sessionId)),
        ),
      ),
      data: (d) => _SessionView(key: ValueKey(sessionId), data: d),
    );
  }
}

class _SessionView extends ConsumerStatefulWidget {
  const _SessionView({super.key, required this.data});
  final SessionData data;

  @override
  ConsumerState<_SessionView> createState() => _SessionViewState();
}

class _SessionViewState extends ConsumerState<_SessionView> {
  late final SessionData d = widget.data;
  late final SessionState state = d.state;
  late final ActivityTracker tracker = ActivityTracker(
    clock: ref.read(clockProvider),
  );
  late final AppLifecycleListener _lifecycle;
  late int _shown = state.position;
  late final TtsService _tts = ref.read(ttsProvider);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    tracker.touch();
    _tts;
    warmUpSounds(ref);
    // Sesi yang dilanjutkan langsung ke kartu: bacakan soal pertama.
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakPrompt());
    _lifecycle = AppLifecycleListener(
      onPause: tracker.pause,
      onHide: tracker.pause,
      onResume: tracker.resume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tts.stop();
    super.dispose();
  }

  SessionItem? get _shownItem =>
      _shown < state.queue.length ? state.queue[_shown] : null;

  Future<void> _startCards() async {
    // Urutan kartu selalu diacak supaya tidak hafal urutan.
    state.queue.shuffle(Random());
    state.startCards();
    await ref.read(sessionRepoProvider).saveState(d.session.id, state);
    tracker.touch();
    setState(() => _shown = state.position);
    _speakPrompt();
  }

  /// Kartu baru: hentikan suara kartu sebelumnya supaya tidak telat terdengar,
  /// lalu bacakan soalnya kalau soal itu kata asing.
  void _speakPrompt() {
    _tts.stop();
    final item = _shownItem;
    if (item == null || state.phase != SessionPhase.cards) return;
    if (d.direction != Direction.foreignToId) return;
    if (d.mode == CardMode.dengar || d.mode == CardMode.artikel) return;
    final w = d.words[item.wordId];
    if (w != null && mounted) autoSpeak(context, w.foreign, d.language);
  }

  /// Jawaban akhir untuk kartu yang sedang tampil: terapkan aturan, catat
  /// riwayat, simpan sesi.
  Future<StatusChange?> _answered(
    AnswerResult result, {
    required bool usedHint,
    CardMode? mode,
    Direction? direction,
    int? confusedWith,
  }) async {
    final item = state.current;
    if (item == null || _saving) return null;
    _saving = true;
    // Kata asing dibacakan saat ia muncul di layar. Di arah Indonesia ke
    // bahasa asing, kata asing baru terlihat setelah menjawab. (4 Pilihan
    // membacakan pilihan yang diketuk; Bolak-Balik membacakan saat dibalik.)
    final spoken = d.words[item.wordId];
    final m = mode ?? d.mode;
    final dir = direction ?? d.direction;
    if (spoken != null &&
        dir == Direction.idToForeign &&
        m != CardMode.pilihan &&
        m != CardMode.bolak) {
      autoSpeak(
        context,
        m == CardMode.kalimat ? spoken.example : spoken.foreign,
        d.language,
      );
    }
    try {
      final row = d.rows[item.wordId];
      final service = ref.read(studyServiceProvider);
      StatusChange? change;
      final ms = tracker.takeMs();
      if (row != null) {
        change = await service.recordAnswer(
          session: d.session,
          word: row,
          options: d.options,
          mode: mode ?? d.mode,
          direction: direction ?? d.direction,
          firstAttempt: !item.repeat,
          result: result,
          usedHint: usedHint,
          activeMs: ms,
          confusedWith: confusedWith,
        );
        final fresh = await ref.read(wordRepoProvider).get(row.id);
        if (fresh != null) d.rows[row.id] = fresh;
      }
      state.record(
        result,
        repeatOnMiss: !d.isKilat,
        promoted: change?.event == StatusEvent.up,
        demoted: change?.event == StatusEvent.down,
      );
      await ref
          .read(sessionRepoProvider)
          .saveState(
            d.session.id,
            state,
            addActiveMs: ms,
            now: ref.read(clockProvider)(),
          );
      if (mounted) setState(() {});
      return change;
    } finally {
      _saving = false;
    }
  }

  Future<void> _next() async {
    tracker.touch();
    setState(() => _shown = state.position);
    _speakPrompt();
    if (state.phase == SessionPhase.done) {
      await ref.read(studyServiceProvider).afterSessionFinished();
      if (mounted) await offerReminderIfFirstTime(context, ref);
    }
  }

  Future<void> _saveMnemonic(int wordId, String text) async {
    await ref.read(wordRepoProvider).setMnemonic(wordId, text);
    final w = d.words[wordId];
    if (w != null) {
      d.words[wordId] = WordData(
        id: w.id,
        indonesian: w.indonesian,
        foreign: w.foreign,
        reading: w.reading,
        example: w.example,
        exampleMeaning: w.exampleMeaning,
        mnemonic: text.trim(),
        note: w.note,
        category: w.category,
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _exit() async {
    if (state.phase == SessionPhase.done) {
      context.pop();
      return;
    }
    final ok = await confirm(
      context,
      title: 'Keluar dari sesi?',
      message:
          'Progres sudah tersimpan. Kamu bisa melanjutkannya nanti dari menu '
          'pembelajaran.',
      confirmLabel: 'Keluar',
    );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final showingDone =
        state.phase == SessionPhase.done && _shown >= state.queue.length;
    final total = state.queue.length;
    final answered = state.position.clamp(0, total);

    Widget body;
    if (state.phase == SessionPhase.study) {
      body = StudyView(data: d, onStart: _startCards);
    } else if (showingDone || _shownItem == null) {
      body = EndView(data: d, state: state);
    } else {
      final item = _shownItem!;
      final word = d.words[item.wordId];
      if (word == null) {
        // Kata terhapus di tengah sesi: lewati.
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          await _answered(AnswerResult.benar, usedHint: false);
          await _next();
        });
        body = const LoadingView();
      } else {
        final env = CardEnv(
          data: d,
          word: word,
          repeat: item.repeat,
          tracker: tracker,
          onAnswered: _answered,
          onNext: _next,
          onMnemonic: (text) => _saveMnemonic(word.id, text),
        );
        body = switch (d.mode) {
          CardMode.ketik ||
          CardMode.kalimat ||
          CardMode.dengar => TypeCard(key: ValueKey('k$_shown'), env: env),
          CardMode.pilihan => ChoiceCard(key: ValueKey('p$_shown'), env: env),
          CardMode.bolak => FlipCard(key: ValueKey('b$_shown'), env: env),
          CardMode.artikel => ArticleCard(key: ValueKey('a$_shown'), env: env),
        };
      }
    }

    return PopScope(
      canPop: state.phase == SessionPhase.done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          // Bar tombol di layar akhir mengisi sampai tepi bawah.
          bottom: body is! EndView,
          child: Listener(
            onPointerDown: (_) => tracker.touch(),
            child: Column(
              children: [
                _Header(
                  title: _title(),
                  progress:
                      state.phase == SessionPhase.cards ||
                          state.phase == SessionPhase.done
                      ? (total == 0 ? 1 : answered / total)
                      : null,
                  counter: state.phase == SessionPhase.study
                      ? '${state.firstCount} kata'
                      : '$answered/$total',
                  onClose: _exit,
                  wordId: state.phase == SessionPhase.study
                      ? null
                      : _shownItem?.wordId,
                ),
                Expanded(
                  // Kartu baru masuk dari kanan sambil memudar; kartu lama
                  // hilang cepat supaya keduanya tidak terlihat bertumpuk.
                  child: AnimatedSwitcher(
                    duration: Motion.of(context, Motion.page),
                    reverseDuration: Motion.of(
                      context,
                      const Duration(milliseconds: 90),
                    ),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.04, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(
                        state.phase == SessionPhase.study
                            ? 'hafalan'
                            : (showingDone || _shownItem == null
                                  ? 'akhir'
                                  : 'kartu-$_shown'),
                      ),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _title() {
    final p = d.options.practice;
    if (p != null) return p.label;
    return switch (d.context) {
      AnswerContext.ulas => 'Ulas Ulang',
      AnswerContext.todayReview => 'Belajar Hari Ini · Ulasan',
      AnswerContext.todayNew => 'Belajar Hari Ini · Kata baru',
      _ => 'Hafalin',
    };
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.progress,
    required this.counter,
    required this.onClose,
    this.wordId,
  });

  /// Kata di kartu yang sedang tampil, untuk tombol bintang.
  final int? wordId;
  final String title;
  final double? progress;
  final String counter;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s1,
        Dimens.s1,
        Dimens.s5,
        Dimens.s2,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Keluar',
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
              Expanded(
                child: Text(
                  title,
                  style: t.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: Dimens.s2),
              Text(
                counter,
                style: t.labelMedium?.copyWith(
                  color: context.colors.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (wordId != null) StarButton(wordId: wordId!),
              const AutoSpeakButton(),
            ],
          ),
          if (progress != null)
            Padding(
              padding: const EdgeInsets.only(left: Dimens.s4),
              child: ThinProgress(value: progress!, height: 4),
            ),
        ],
      ),
    );
  }
}

/// Siapkan suara benar/salah saat layar sesi dibuka, kalau dinyalakan.
void warmUpSounds(WidgetRef ref) {
  if (ref.read(settingsProvider).value?.soundEffects ?? true) {
    ref.read(soundProvider).warmUp();
  }
}

/// Umpan balik setelah menjawab: getar halus dan suara benar atau salah,
/// masing-masing bisa dimatikan di Pengaturan.
void answerFeedback(BuildContext context, {required bool correct}) {
  Haptics.answer(context, correct: correct);
  final container = ProviderScope.containerOf(context, listen: false);
  final on = container.read(settingsProvider).value?.soundEffects ?? true;
  if (on) container.read(soundProvider).play(correct: correct);
}
