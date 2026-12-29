import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide_page.dart';
import '../../domain/conversation.dart';
import '../../domain/language.dart';
import '../../domain/marked_text.dart';
import '../../domain/pronunciation.dart';
import '../../domain/text_utils.dart';
import '../../services/screen_service.dart';
import '../../services/speech_service.dart';
import '../games/game_frame.dart';
import '../games/score_view.dart';
import '../library/marked_text.dart';
import '../session/cards/card_env.dart';
import '../session/session_page.dart' show answerFeedback, warmUpSounds;
import '../session/word_info.dart' show SpeakButton;

Future<void> startRolePlay(
  BuildContext context, {
  required ConversationDraft draft,
  required Language language,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        WidePage(child: RolePlayPage(draft: draft, language: language)),
  ),
);

enum _Step {
  setup,

  /// Aplikasi membacakan pembicara lain.
  other,

  /// Giliran pengguna, mikrofon belum menyala.
  ready,
  listening,
  scored,

  /// Berhenti karena aplikasi ditinggal.
  paused,
  done,
}

/// Ngobrol: aplikasi jadi pembicara lain, pengguna mengucapkan bagiannya.
/// Hanya latihan, tidak ada yang disimpan.
class RolePlayPage extends ConsumerStatefulWidget {
  const RolePlayPage({super.key, required this.draft, required this.language});
  final ConversationDraft draft;
  final Language language;

  @override
  ConsumerState<RolePlayPage> createState() => _RolePlayPageState();
}

class _RolePlayPageState extends ConsumerState<RolePlayPage> {
  late final _speech = ref.read(speechProvider);
  late final _tts = ref.read(ttsProvider);
  late final AppLifecycleListener _lifecycle;
  final _screen = ScreenService();
  final _scroll = ScrollController();

  List<ConversationLine> get _lines => widget.draft.lines;
  Language get _lang => widget.language;

  _Step _step = _Step.setup;
  String _role = '';
  bool _hideMine = false;

  /// Baris yang sedang berlangsung.
  int _at = 0;
  final _scores = <int, PronunciationScore>{};
  final _revealed = <int>{};
  String _partial = '';
  String? _problem;

  /// Mikrofon menyala sendiri di giliran berikutnya setelah sekali berhasil.
  /// Di web tidak, karena sebagian browser mewajibkan ketukan.
  bool _auto = false;

  /// Naik setiap kali alurnya diganti, supaya alur lama tahu ia harus berhenti.
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _speech;
    _tts;
    warmUpSounds(ref);
    _lifecycle = AppLifecycleListener(onHide: _pause);
  }

  @override
  void dispose() {
    _run++;
    _lifecycle.dispose();
    _speech.cancel();
    _tts.stop();
    _screen.keepOn(false);
    _scroll.dispose();
    super.dispose();
  }

  bool _mine(int i) => _lines[i].speaker == _role;
  bool _stale(int run) => !mounted || run != _run;

  void _pause() {
    if (_step case _Step.setup || _Step.done || _Step.paused) return;
    _run++;
    _speech.cancel();
    _tts.stop();
    _screen.keepOn(false);
    if (mounted) setState(() => _step = _Step.paused);
  }

  void _begin(String role) {
    _role = role;
    _at = 0;
    _scores.clear();
    _revealed.clear();
    _go();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    final end = _scroll.position.maxScrollExtent;
    final time = Motion.of(context, Motion.page);
    if (time == Duration.zero) {
      _scroll.jumpTo(end);
    } else {
      _scroll.animateTo(end, duration: time, curve: Curves.easeOutCubic);
    }
  });

  /// Bacakan pembicara lain sampai giliran pengguna atau selesai.
  Future<void> _go() async {
    final run = ++_run;
    _screen.keepOn(true);
    _problem = null;
    _partial = '';
    while (_at < _lines.length && !_mine(_at)) {
      setState(() => _step = _Step.other);
      _toEnd();
      final spoken = await _tts.speakAndWait(
        speakableText(plainText(_lines[_at].sentence)),
        _lang,
      );
      if (_stale(run)) return;
      // Tanpa suara, beri waktu untuk membaca.
      await Future<void>.delayed(Duration(milliseconds: spoken ? 400 : 1500));
      if (_stale(run)) return;
      setState(() => _at++);
    }
    if (_at >= _lines.length) {
      _screen.keepOn(false);
      setState(() => _step = _Step.done);
      return;
    }
    setState(() => _step = _Step.ready);
    _toEnd();
    if (_auto) await _listen();
  }

  void _next() {
    _tts.stop();
    _at++;
    _go();
  }

  Future<void> _listen() async {
    final run = ++_run;
    final at = _at;
    setState(() {
      _step = _Step.listening;
      _problem = null;
      _partial = '';
    });
    _toEnd();
    // Suara contoh jangan ikut terdengar mikrofon.
    await _tts.stop();
    if (_stale(run)) return;
    PronunciationScore? score;
    var problem = SpeechProblem.nothing;
    try {
      final heard = await _speech.listen(
        _lang,
        sentence: true,
        onPartial: (text) {
          if (!_stale(run)) setState(() => _partial = text);
        },
      );
      score = scorePronunciation(
        plainText(_lines[at].sentence),
        heard,
        _lang,
        sentence: true,
      );
    } on SpeechException catch (e) {
      problem = e.problem;
    }
    if (_stale(run)) return;
    if (score == null) {
      setState(() {
        _step = _Step.ready;
        _problem = speechMessage(problem, _lang);
      });
      _toEnd();
      return;
    }
    final result = score;
    final ok = result.grade != PronunciationGrade.poor;
    _auto = !kIsWeb;
    answerFeedback(context, correct: ok);
    setState(() {
      _scores[at] = result;
      _step = _Step.scored;
    });
    _toEnd();
    if (!ok) return;
    // Sudah cukup jelas: obrolan jalan terus.
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!_stale(run)) _next();
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Ngobrol';
    if (_step == _Step.setup) {
      return GameFrame(title: title, done: 0, total: 0, child: _setup(context));
    }
    if (_step == _Step.done) return _end(title);
    final total = [
      for (var i = 0; i < _lines.length; i++)
        if (_mine(i)) i,
    ];
    return GameFrame(
      title: title,
      done: total.where((i) => i < _at || _scores.containsKey(i)).length,
      total: total.length,
      bottom: _actions(),
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(Dimens.s5),
        children: [
          for (var i = 0; i <= _at && i < _lines.length; i++)
            _bubble(context, i),
          if (_step == _Step.listening) ...[
            const SizedBox(height: Dimens.s4),
            Verdict(
              kind: VerdictKind.info,
              text: _partial.isEmpty ? 'Silakan bicara' : _partial,
            ),
          ],
          if (_problem case final String p) ...[
            const SizedBox(height: Dimens.s4),
            Verdict(kind: VerdictKind.info, text: p),
          ],
        ],
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final speakers = widget.draft.speakers;
    return ListView(
      padding: const EdgeInsets.all(Dimens.s5),
      children: [
        Text(widget.draft.title, style: t.headlineMedium),
        const SizedBox(height: Dimens.s2),
        Text(
          'Pilih peranmu. Bagian yang lain dibacakan aplikasi.',
          style: t.bodyLarge?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: Dimens.s5),
        ListGroup(
          children: [
            for (final s in speakers)
              ListGroupRow(
                icon: Icons.person_rounded,
                color: HafalinColors.tilePurple,
                title: s.isEmpty ? 'Baca semua' : 'Jadi $s',
                subtitle:
                    '${_lines.where((l) => l.speaker == s).length} kalimat',
                onTap: () => _begin(s),
              ),
          ],
        ),
        const SizedBox(height: Dimens.s5),
        ListGroup(
          indent: Dimens.s4,
          children: [
            SwitchRow(
              title: 'Sembunyikan kalimatku',
              subtitle: 'Ucapkan dari ingatan, artinya tetap ada.',
              value: _hideMine,
              onChanged: (v) => setState(() => _hideMine = v),
            ),
          ],
        ),
        const SizedBox(height: Dimens.s5),
        Text(
          speechNotice,
          style: t.bodySmall?.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }

  Widget _actions() {
    Widget pair(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: Dimens.s3),
        Expanded(child: b),
      ],
    );
    return switch (_step) {
      _Step.other => SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: _pause,
          child: const Text('Berhenti sebentar'),
        ),
      ),
      _Step.paused => SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: _go, child: const Text('Lanjutkan')),
      ),
      _Step.listening => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _speech.stop,
          icon: const Icon(Icons.stop_rounded),
          label: const Text('Selesai'),
        ),
      ),
      _Step.scored => pair(
        OutlinedButton.icon(
          onPressed: _listen,
          icon: const Icon(Icons.mic_rounded),
          label: const Text('Ulangi'),
        ),
        FilledButton(onPressed: _next, child: const Text('Lanjut')),
      ),
      _ => pair(
        OutlinedButton(onPressed: _next, child: const Text('Lewati')),
        FilledButton.icon(
          onPressed: _listen,
          icon: const Icon(Icons.mic_rounded),
          label: const Text('Bicara'),
        ),
      ),
    };
  }

  Widget _bubble(BuildContext context, int i) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final line = _lines[i];
    final mine = _mine(i);
    final score = _scores[i];
    final hidden =
        mine && _hideMine && score == null && !_revealed.contains(i);
    final muted = t.bodyMedium?.copyWith(color: c.textSecondary);
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    return Padding(
      key: ValueKey(i),
      padding: EdgeInsets.only(
        top: Dimens.s3,
        left: mine ? Dimens.s10 : 0,
        right: mine ? 0 : Dimens.s10,
      ),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            mine
                ? 'Kamu'
                : line.speaker.isEmpty
                ? 'Aplikasi'
                : line.speaker,
            style: t.labelMedium,
          ),
          const SizedBox(height: Dimens.s1),
          Material(
            color: mine ? c.fill : c.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: mine ? big : small,
                topRight: mine ? small : big,
                bottomLeft: big,
                bottomRight: big,
              ),
              side: BorderSide(
                width: 2,
                color: i == _at ? c.primary : Colors.transparent,
              ),
            ),
            child: InkWell(
              onTap: hidden ? () => setState(() => _revealed.add(i)) : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimens.s4,
                  Dimens.s2,
                  Dimens.s1,
                  Dimens.s2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: _lang.rtl
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          if (hidden)
                            Text(
                              'Ketuk untuk lihat kalimatnya',
                              style: muted?.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else if (score != null)
                            ScoredText(
                              score,
                              language: _lang,
                              style: t.bodyLarge,
                            )
                          else
                            MarkedText(line.sentence, rtl: _lang.rtl),
                          if (line.meaning.isNotEmpty)
                            Text(line.meaning, style: muted),
                          if (score != null)
                            Text(
                              score.grade == PronunciationGrade.good
                                  ? '${score.percent}%'
                                  : '${score.percent}% · terdengar: '
                                        '${score.heard}',
                              style: t.labelMedium?.copyWith(
                                color: scoreColor(context, score.percent),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Contoh suara, kecuali saat aplikasi bicara atau
                    // mikrofon menyala.
                    if (!hidden &&
                        _step != _Step.other &&
                        _step != _Step.listening)
                      SpeakButton(
                        text: plainText(line.sentence),
                        language: _lang,
                        size: 20,
                      )
                    else
                      const SizedBox(width: Dimens.s3),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _end(String title) {
    final n = _scores.length;
    final average = n == 0
        ? 0
        : (_scores.values.map((s) => s.percent).reduce((a, b) => a + b) / n)
              .round();
    return GameFrame(
      title: title,
      done: 0,
      total: 0,
      bottom: GameEndActions(
        onAgain: () => setState(() => _step = _Step.setup),
        againLabel: 'Ngobrol lagi',
      ),
      child: GameEnd(
        title: 'Obrolan selesai',
        message: n == 0
            ? 'Belum ada kalimat yang diucapkan.'
            : '$n kalimat diucapkan, rata-rata $average%.',
        missedTitle: 'Perlu diulang',
        missed: [
          for (final MapEntry(key: i, value: s) in _scores.entries)
            if (s.grade != PronunciationGrade.good)
              (plainText(_lines[i].sentence), _lines[i].meaning),
        ],
        language: _lang,
      ),
    );
  }
}
