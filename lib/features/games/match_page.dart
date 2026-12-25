import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/match_round.dart';
import '../../domain/word_view.dart';
import '../course/course_providers.dart';
import '../session/session_page.dart' show answerFeedback, warmUpSounds;
import '../session/result_widgets.dart';
import '../session/word_info.dart' show autoSpeak;
import 'game_frame.dart';

/// Cocokkan: ketuk kata lalu artinya. Hanya latihan, status kata dan riwayat
/// tidak berubah.
class MatchPage extends ConsumerStatefulWidget {
  const MatchPage({super.key, required this.courseId, this.wordIds});
  final int courseId;

  /// Kalau diisi, hanya dari kata ini (misalnya satu kategori).
  final List<int>? wordIds;

  @override
  ConsumerState<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends ConsumerState<MatchPage> {
  final _rng = Random();
  List<WordData> _all = const [];
  List<List<WordData>>? _rounds;
  Language? _lang;

  int _round = 0;
  List<WordData> _left = const [];
  List<WordData> _right = const [];
  int? _pickLeft;
  int? _pickRight;
  final _matched = <int>{};
  final _missed = <int>{};

  /// Pasangan yang baru saja salah, ditandai merah sebentar.
  (int, int)? _wrong;
  Timer? _timer;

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

  void _start() {
    final only = widget.wordIds?.toSet();
    final scoped = [
      for (final w in _all)
        if (only == null || only.contains(w.id)) w,
    ];
    var rounds = buildMatchRounds(scoped, _rng);
    // Kategori yang katanya terlalu sedikit memakai semua kata.
    if (rounds.isEmpty) rounds = buildMatchRounds(_all, _rng);
    _rounds = rounds;
    _round = 0;
    _missed.clear();
    _deal();
  }

  void _deal() {
    _matched.clear();
    _pickLeft = _pickRight = null;
    _wrong = null;
    if (_round >= _rounds!.length) return;
    _left = [..._rounds![_round]]..shuffle(_rng);
    _right = [..._rounds![_round]]..shuffle(_rng);
  }

  void _tap(WordData w, {required bool foreign}) {
    if (_wrong != null || _matched.contains(w.id)) return;
    if (foreign) autoSpeak(context, w.foreign, _lang!);
    setState(() {
      if (foreign) {
        _pickLeft = _pickLeft == w.id ? null : w.id;
      } else {
        _pickRight = _pickRight == w.id ? null : w.id;
      }
    });
    final a = _pickLeft, b = _pickRight;
    if (a == null || b == null) {
      Haptics.tick(context);
      return;
    }
    final ok = a == b;
    answerFeedback(context, correct: ok);
    if (ok) {
      setState(() {
        _matched.add(a);
        _pickLeft = _pickRight = null;
      });
      if (_matched.length == _left.length) {
        _timer = Timer(const Duration(milliseconds: 650), () {
          if (!mounted) return;
          setState(() {
            _round++;
            _deal();
          });
        });
      }
    } else {
      setState(() {
        _missed.addAll([a, b]);
        _wrong = (a, b);
        _pickLeft = _pickRight = null;
      });
      _timer = Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _wrong = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId));
    if (_rounds == null && course != null && words.value != null) {
      _all = [for (final w in words.value!) w.data];
      _lang = Language.of(course.language);
      _start();
    }
    final rounds = _rounds;
    if (rounds == null) {
      return GameFrame(
        title: 'Cocokkan',
        done: 0,
        total: 0,
        child: words.hasError
            ? ErrorView(error: words.error!)
            : const LoadingView(),
      );
    }
    if (rounds.isEmpty) {
      return const GameFrame(
        title: 'Cocokkan',
        done: 0,
        total: 0,
        child: EmptyView(
          icon: Icons.join_inner_rounded,
          title: 'Katanya belum cukup',
          message: 'Butuh minimal $matchMinPairs kata yang berbeda.',
        ),
      );
    }
    final total = rounds.fold(0, (n, r) => n + r.length);
    if (_round >= rounds.length) {
      final byId = {for (final w in _all) w.id: w};
      return GameFrame(
        title: 'Cocokkan',
        done: total,
        total: total,
        bottom: GameEndActions(onAgain: () => setState(_start)),
        child: GameEnd(
          title: 'Semua cocok',
          message: '$total pasang kata sudah dipasangkan.',
          missed: resultItems([for (final id in _missed) byId[id]]),
          language: _lang!,
        ),
      );
    }
    final before = rounds.take(_round).fold(0, (n, r) => n + r.length);
    return GameFrame(
      title: 'Cocokkan',
      done: before + _matched.length,
      total: total,
      child: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: Motion.of(context, Motion.page),
          child: SingleChildScrollView(
            key: ValueKey(_round),
            padding: const EdgeInsets.all(Dimens.s5),
            child: Column(
              children: [
                Text(
                  'Ketuk kata, lalu ketuk artinya',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: Dimens.s4),
                for (var i = 0; i < _left.length; i++) ...[
                  if (i > 0) const SizedBox(height: Dimens.s3),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _tile(_left[i], foreign: true)),
                        const SizedBox(width: Dimens.s3),
                        Expanded(child: _tile(_right[i], foreign: false)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(WordData w, {required bool foreign}) {
    final wrong = _wrong;
    return _MatchTile(
      text: foreign ? w.foreign : w.indonesian,
      rtl: foreign && _lang!.rtl,
      state: _matched.contains(w.id)
          ? _TileState.matched
          : wrong != null && (foreign ? wrong.$1 : wrong.$2) == w.id
          ? _TileState.wrong
          : (foreign ? _pickLeft : _pickRight) == w.id
          ? _TileState.picked
          : _TileState.idle,
      onTap: () => _tap(w, foreign: foreign),
    );
  }
}

enum _TileState { idle, picked, matched, wrong }

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.text,
    required this.rtl,
    required this.state,
    required this.onTap,
  });

  final String text;
  final bool rtl;
  final _TileState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final matched = state == _TileState.matched;
    final color = switch (state) {
      _TileState.idle => null,
      _TileState.picked => c.primary,
      _TileState.matched => c.success,
      _TileState.wrong => c.error,
    };
    final time = Motion.of(context, Motion.appear);
    return Semantics(
      button: true,
      selected: state == _TileState.picked,
      enabled: !matched,
      child: Pressable(
        enabled: !matched,
        child: GestureDetector(
          onTap: matched ? null : onTap,
          child: AnimatedOpacity(
            duration: time,
            opacity: matched ? 0.45 : 1,
            child: AnimatedContainer(
              duration: time,
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minHeight: 76),
              padding: const EdgeInsets.all(Dimens.s3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color == null ? c.surface : c.tint(color),
                borderRadius: BorderRadius.circular(Dimens.groupRadius),
                border: Border.all(
                  color: color ?? Colors.transparent,
                  width: 2,
                ),
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: c.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
