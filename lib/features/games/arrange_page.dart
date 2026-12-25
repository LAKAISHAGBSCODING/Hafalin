import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/haptics.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/sentence_order.dart';
import '../../domain/word_view.dart';
import '../course/course_providers.dart';
import '../session/cards/card_env.dart';
import '../session/session_page.dart' show answerFeedback, warmUpSounds;
import '../session/word_info.dart' show SpeakButton, autoSpeak;
import 'game_frame.dart';

/// Kalimat paling banyak sekali main.
const _maxSentences = 15;

enum _Check { none, correct, wrong, shown }

/// Susun Kalimat: kata di contoh kalimat diacak lalu disusun lagi. Hanya
/// latihan, status kata dan riwayat tidak berubah.
class ArrangePage extends ConsumerStatefulWidget {
  const ArrangePage({super.key, required this.courseId, this.wordIds});
  final int courseId;

  /// Kalau diisi, hanya dari kata ini (misalnya satu kategori).
  final List<int>? wordIds;

  @override
  ConsumerState<ArrangePage> createState() => _ArrangePageState();
}

class _ArrangePageState extends ConsumerState<ArrangePage> {
  final _rng = Random();
  List<WordData> _all = const [];
  List<(WordData, SentenceOrder)>? _items;
  Language? _lang;

  int _index = 0;
  List<String> _bank = const [];

  /// Indeks di [_bank] dalam urutan yang dipilih.
  final _chosen = <int>[];
  _Check _check = _Check.none;
  final _missed = <WordData>[];

  @override
  void initState() {
    super.initState();
    warmUpSounds(ref);
  }

  void _start() {
    List<(WordData, SentenceOrder)> build(Iterable<WordData> words) => [
      for (final w in words)
        if (sentenceOrder(w) case final SentenceOrder o) (w, o),
    ];
    final only = widget.wordIds?.toSet();
    var items = build(_all.where((w) => only == null || only.contains(w.id)));
    // Kategori tanpa kalimat yang cocok memakai semua kata.
    if (items.isEmpty) items = build(_all);
    items.shuffle(_rng);
    _items = items.take(_maxSentences).toList();
    _index = 0;
    _missed.clear();
    _deal();
  }

  void _deal() {
    _chosen.clear();
    _check = _Check.none;
    if (_index < _items!.length) _bank = _items![_index].$2.scrambled(_rng);
  }

  WordData get _word => _items![_index].$1;
  SentenceOrder get _order => _items![_index].$2;
  List<String> get _answer => [for (final i in _chosen) _bank[i]];
  bool get _finished => _check == _Check.correct || _check == _Check.shown;

  void _put(int i) {
    if (_finished || _chosen.contains(i)) return;
    Haptics.tick(context);
    setState(() {
      _check = _Check.none;
      _chosen.add(i);
    });
  }

  void _take(int i) {
    if (_finished) return;
    Haptics.tick(context);
    setState(() {
      _check = _Check.none;
      _chosen.remove(i);
    });
  }

  void _submit() {
    final ok = _order.isCorrect(_answer);
    answerFeedback(context, correct: ok);
    if (ok) autoSpeak(context, _word.example, _lang!);
    setState(() {
      _check = ok ? _Check.correct : _Check.wrong;
      if (!ok && !_missed.contains(_word)) _missed.add(_word);
    });
  }

  /// Susun jawabannya sendiri dari kata yang ada.
  void _show() {
    final left = [for (var i = 0; i < _bank.length; i++) i];
    final order = <int>[];
    for (final token in _order.tokens) {
      final i = left.firstWhere((e) => _bank[e] == token);
      left.remove(i);
      order.add(i);
    }
    autoSpeak(context, _word.example, _lang!);
    setState(() {
      _chosen
        ..clear()
        ..addAll(order);
      _check = _Check.shown;
      if (!_missed.contains(_word)) _missed.add(_word);
    });
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Susun Kalimat';
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId));
    if (_items == null && course != null && words.value != null) {
      _all = [for (final w in words.value!) w.data];
      _lang = Language.of(course.language);
      _start();
    }
    final items = _items;
    if (items == null) {
      return GameFrame(
        title: title,
        done: 0,
        total: 0,
        child: words.hasError
            ? ErrorView(error: words.error!)
            : const LoadingView(),
      );
    }
    if (items.isEmpty) {
      return const GameFrame(
        title: title,
        done: 0,
        total: 0,
        child: EmptyView(
          icon: Icons.short_text_rounded,
          title: 'Belum ada kalimat',
          message: 'Butuh contoh kalimat minimal 3 kata.',
        ),
      );
    }
    if (_index >= items.length) {
      return GameFrame(
        title: title,
        done: items.length,
        total: items.length,
        bottom: GameEndActions(onAgain: () => setState(_start)),
        child: GameEnd(
          title: 'Semua tersusun',
          message: '${items.length} kalimat selesai.',
          missed: [for (final w in _missed) (w.example, w.exampleMeaning)],
          language: _lang!,
        ),
      );
    }
    return GameFrame(
      title: title,
      done: _index + (_finished ? 1 : 0),
      total: items.length,
      bottom: _actions(),
      child: AnimatedSwitcher(
        duration: Motion.of(context, Motion.page),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(key: ValueKey(_index), child: _question(context)),
      ),
    );
  }

  Widget _actions() {
    if (_finished) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => setState(() {
            _index++;
            _deal();
          }),
          child: const Text('Lanjut'),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _show,
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Lihat jawaban'),
            ),
          ),
        ),
        const SizedBox(width: Dimens.s3),
        Expanded(
          child: FilledButton(
            onPressed: _chosen.length == _bank.length ? _submit : null,
            child: const Text('Periksa'),
          ),
        ),
      ],
    );
  }

  Widget _question(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final w = _word;
    final dir = _lang!.rtl ? TextDirection.rtl : TextDirection.ltr;
    final wrong = _check == _Check.wrong
        ? _order.wrongAt(_answer)
        : const <int>{};
    final hasMeaning = w.exampleMeaning.isNotEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimens.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            hasMeaning ? 'Susun kalimat yang artinya' : 'Susun kalimat dengan',
            style: t.bodySmall,
          ),
          const SizedBox(height: Dimens.s1),
          Text(
            hasMeaning ? w.exampleMeaning : '${w.foreign} (${w.indonesian})',
            style: t.titleLarge,
          ),
          const SizedBox(height: Dimens.s5),
          AnimatedContainer(
            duration: Motion.of(context, Motion.appear),
            constraints: const BoxConstraints(minHeight: 132),
            padding: const EdgeInsets.all(Dimens.s4),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Dimens.cardRadius),
              border: Border.all(
                width: 2,
                color: switch (_check) {
                  _Check.correct => c.success,
                  _Check.wrong => c.error,
                  _Check.shown => c.primary,
                  _Check.none => Colors.transparent,
                },
              ),
            ),
            child: _chosen.isEmpty
                ? Center(
                    child: Text(
                      'Ketuk kata di bawah secara berurutan',
                      style: t.bodyMedium?.copyWith(color: c.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  )
                : Wrap(
                    textDirection: dir,
                    spacing: Dimens.s2,
                    runSpacing: Dimens.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (pos, i) in _chosen.indexed)
                        Appear(
                          key: ValueKey('p$i'),
                          child: _WordChip(
                            text: _bank[i],
                            color: wrong.contains(pos)
                                ? c.tint(c.error)
                                : c.fill,
                            onTap: () => _take(i),
                          ),
                        ),
                      if (_chosen.length == _bank.length &&
                          _order.ending.isNotEmpty)
                        Text(_order.ending, style: t.titleLarge),
                    ],
                  ),
          ),
          const SizedBox(height: Dimens.s5),
          if (_check == _Check.wrong)
            const Padding(
              padding: EdgeInsets.only(bottom: Dimens.s4),
              child: Verdict(
                kind: VerdictKind.wrong,
                text: 'Belum pas. Ketuk kata yang merah untuk memindahkannya.',
              ),
            ),
          if (_finished) ...[
            if (_check == _Check.correct)
              const Verdict(kind: VerdictKind.correct, text: 'Benar'),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${w.indonesian} = ${w.foreign}',
                    style: t.bodyLarge,
                  ),
                ),
                SpeakButton(text: w.example, language: _lang!),
              ],
            ),
          ] else
            Wrap(
              textDirection: dir,
              alignment: WrapAlignment.center,
              spacing: Dimens.s2,
              runSpacing: Dimens.s3,
              children: [
                // Kata yang sudah dipakai meninggalkan tempat kosong supaya
                // kata lain tidak bergeser.
                for (var i = 0; i < _bank.length; i++)
                  Visibility(
                    visible: !_chosen.contains(i),
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: _WordChip(
                      text: _bank[i],
                      color: c.surface,
                      onTap: () => _put(i),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({
    required this.text,
    required this.color,
    required this.onTap,
  });

  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(Dimens.controlRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.s4,
            vertical: 13,
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.colors.text,
            ),
          ),
        ),
      ),
    ),
  );
}
