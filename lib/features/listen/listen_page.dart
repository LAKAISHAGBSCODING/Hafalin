import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/text_utils.dart';
import '../../domain/word_view.dart';
import '../../services/screen_service.dart';
import '../../services/tts_service.dart';
import '../course/course_providers.dart';
import '../session/cards/card_env.dart';
import '../session/word_info.dart';

/// Dengarkan Otomatis: kata asing, artinya, lalu contoh kalimat dan artinya
/// dibacakan berurutan. Tidak ada penilaian, jadi status kata tidak berubah.
class ListenPage extends ConsumerStatefulWidget {
  const ListenPage({super.key, required this.courseId, this.wordIds});
  final int courseId;

  /// Kosong berarti semua kata di pembelajaran.
  final List<int>? wordIds;

  @override
  ConsumerState<ListenPage> createState() => _ListenPageState();
}

class _ListenPageState extends ConsumerState<ListenPage> {
  late final TtsService _tts = ref.read(ttsProvider);
  final _screen = ScreenService();
  late final AppLifecycleListener _lifecycle;
  List<WordData>? _words;
  Language? _lang;
  int _index = 0;
  bool _playing = false;
  bool _examples = true;
  bool _loop = false;

  /// Naik setiap kali putaran dihentikan atau dipindah, supaya putaran lama
  /// tahu ia harus berhenti.
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _tts;
    // Aplikasi ditinggal atau layar dikunci: berhenti, jangan berbunyi diam-diam.
    _lifecycle = AppLifecycleListener(onHide: _pause);
  }

  @override
  void dispose() {
    _run++;
    _lifecycle.dispose();
    _tts.stop();
    _screen.keepOn(false);
    super.dispose();
  }

  void _pause() {
    _run++;
    _tts.stop();
    _screen.keepOn(false);
    if (mounted) setState(() => _playing = false);
  }

  Future<void> _play() async {
    final run = ++_run;
    setState(() => _playing = true);
    _screen.keepOn(true);
    bool active() => mounted && run == _run;

    // Suara yang tidak ada di HP diganti jeda untuk membaca.
    Future<void> say(String text, Language lang) async {
      if (!active() || text.trim().isEmpty) return;
      final ok = await _tts.speakAndWait(speakableText(text), lang);
      if (!active()) return;
      await Future<void>.delayed(Duration(milliseconds: ok ? 600 : 1500));
    }

    while (active()) {
      final w = _words![_index];
      await say(w.foreign, _lang!);
      await say(w.indonesian, Language.indonesian);
      if (_examples) {
        await say(w.example, _lang!);
        await say(
          w.example.isEmpty ? '' : w.exampleMeaning,
          Language.indonesian,
        );
      }
      if (!active()) return;
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!active()) return;
      if (_index + 1 < _words!.length) {
        setState(() => _index++);
      } else {
        setState(() => _index = 0);
        if (!_loop) return _pause();
      }
    }
  }

  void _go(int step) {
    final n = _words!.length;
    setState(() => _index = (_index + step + n) % n);
    if (_playing) {
      _tts.stop();
      _play();
    }
  }

  void _shuffle() {
    setState(() {
      _words!.shuffle(Random());
      _index = 0;
    });
    if (_playing) {
      _tts.stop();
      _play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId));
    return Scaffold(
      appBar: AppBar(title: const Text('Dengarkan Otomatis')),
      body: course == null
          ? const LoadingView()
          : AsyncView(
              value: words,
              data: (list) {
                if (_words == null) {
                  final only = widget.wordIds?.toSet();
                  _lang = Language.of(course.language);
                  _words = [
                    for (final w in list)
                      if (only == null || only.contains(w.id)) w.data,
                  ];
                }
                if (_words!.isEmpty) {
                  return const EmptyView(
                    icon: Icons.headphones_outlined,
                    title: 'Tidak ada kata',
                  );
                }
                return _content(context);
              },
            ),
    );
  }

  Widget _content(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final w = _words![_index];
    final dir = _lang!.rtl ? TextDirection.rtl : TextDirection.ltr;
    final muted = t.bodyLarge?.copyWith(color: c.textSecondary);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Dimens.s5,
          Dimens.s2,
          Dimens.s5,
          Dimens.s4,
        ),
        child: Column(
          children: [
            ThinProgress(value: (_index + 1) / _words!.length, height: 4),
            const SizedBox(height: Dimens.s4),
            Expanded(
              child: QuestionCard(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Text(
                          '${_index + 1} dari ${_words!.length}',
                          style: t.bodySmall,
                        ),
                        const SizedBox(height: Dimens.s3),
                        CardWord(w.foreign, rtl: _lang!.rtl),
                        if (w.reading.isNotEmpty) ...[
                          const SizedBox(height: Dimens.s1),
                          Text(
                            w.reading,
                            style: t.bodyMedium?.copyWith(
                              color: c.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: Dimens.s3),
                        Text(
                          w.indonesian,
                          style: t.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        if (_examples && w.example.isNotEmpty) ...[
                          const SizedBox(height: Dimens.s6),
                          Text(
                            w.example,
                            style: t.bodyLarge,
                            textAlign: TextAlign.center,
                            textDirection: dir,
                          ),
                          if (w.exampleMeaning.isNotEmpty)
                            Text(
                              w.exampleMeaning,
                              style: muted,
                              textAlign: TextAlign.center,
                            ),
                        ],
                        const SizedBox(height: Dimens.s2),
                        StarButton(wordId: w.id),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Dimens.s3),
            Wrap(
              spacing: Dimens.s2,
              alignment: WrapAlignment.center,
              children: [
                FilterChip(
                  showCheckmark: false,
                  label: const Text('Contoh kalimat'),
                  selected: _examples,
                  onSelected: (v) => setState(() => _examples = v),
                ),
                FilterChip(
                  showCheckmark: false,
                  label: const Text('Ulang terus'),
                  selected: _loop,
                  onSelected: (v) => setState(() => _loop = v),
                ),
                ActionChip(label: const Text('Acak'), onPressed: _shuffle),
              ],
            ),
            const SizedBox(height: Dimens.s3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Kata sebelumnya',
                  iconSize: 36,
                  onPressed: () => _go(-1),
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                const SizedBox(width: Dimens.s4),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: c.primary,
                    foregroundColor: c.onPrimary,
                  ),
                  tooltip: _playing ? 'Jeda' : 'Putar',
                  iconSize: 44,
                  onPressed: _playing ? _pause : _play,
                  icon: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
                const SizedBox(width: Dimens.s4),
                IconButton(
                  tooltip: 'Kata berikutnya',
                  iconSize: 36,
                  onPressed: () => _go(1),
                  icon: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
