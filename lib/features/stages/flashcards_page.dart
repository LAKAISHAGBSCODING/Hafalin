import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/word_view.dart';
import '../course/course_providers.dart';
import '../session/cards/card_env.dart';
import '../session/word_info.dart';

/// Kartu hafalan bebas (langkah Kenali). Ketuk kartu untuk membalik sebanyak
/// apa pun, geser atau pakai Sebelumnya dan Lanjut untuk pindah kartu.
/// Tidak ada penilaian, jadi status kata tidak berubah.
class FlashcardsPage extends ConsumerStatefulWidget {
  const FlashcardsPage({
    super.key,
    required this.courseId,
    required this.wordIds,
    this.title = 'Kenali',
  });

  final int courseId;
  final List<int> wordIds;
  final String title;

  @override
  ConsumerState<FlashcardsPage> createState() => _FlashcardsPageState();
}

class _FlashcardsPageState extends ConsumerState<FlashcardsPage> {
  final _pages = PageController();
  final _flipped = <int>{};
  int _index = 0;
  List<WordData>? _cards;
  Language? _lang;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _speakFront(int i) {
    final cards = _cards;
    if (cards == null || _lang == null || i >= cards.length) return;
    autoSpeak(context, cards[i].foreign, _lang!);
  }

  void _go(int i) {
    final d = Motion.of(context, Motion.page);
    if (d == Duration.zero) {
      _pages.jumpToPage(i);
    } else {
      _pages.animateToPage(i, duration: d, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId));
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: const [AutoSpeakButton()],
      ),
      body: course == null
          ? const LoadingView()
          : AsyncView(
              value: words,
              data: (list) {
                if (_cards == null) {
                  final byId = {for (final w in list) w.id: w};
                  _cards = [
                    for (final id in widget.wordIds)
                      if (byId[id] != null) byId[id]!.data,
                  ];
                  _lang = Language.of(course.language);
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _speakFront(0),
                  );
                }
                final cards = _cards!;
                final lang = _lang!;
                if (cards.isEmpty) {
                  return const EmptyView(
                    icon: Icons.style_outlined,
                    title: 'Tidak ada kartu',
                  );
                }
                final last = _index == cards.length - 1;
                return Column(
                  children: [
                    const SizedBox(height: Dimens.s2),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s5,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: (_index + 1) / cards.length,
                          minHeight: 6,
                          color: c.primary,
                          backgroundColor: c.border,
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pages,
                        itemCount: cards.length,
                        onPageChanged: (i) {
                          setState(() => _index = i);
                          if (!_flipped.contains(cards[i].id)) _speakFront(i);
                        },
                        itemBuilder: (_, i) {
                          final w = cards[i];
                          final back = _flipped.contains(w.id);
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(
                              Dimens.s5,
                              Dimens.s4,
                              Dimens.s5,
                              Dimens.s2,
                            ),
                            child: _FlipTile(
                              word: w,
                              language: lang,
                              showBack: back,
                              onTap: () => setState(() {
                                if (!_flipped.remove(w.id)) _flipped.add(w.id);
                              }),
                            ),
                          );
                        },
                      ),
                    ),
                    Text(
                      'Ketuk kartu untuk membalik · geser untuk pindah',
                      style: t.bodySmall,
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: Dimens.s3),
                      padding: const EdgeInsets.all(Dimens.s4),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.border)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _index == 0
                                    ? null
                                    : () => _go(_index - 1),
                                icon: const Icon(Icons.chevron_left_rounded),
                                label: const Text('Sebelumnya'),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Dimens.s3,
                              ),
                              child: Text(
                                '${_index + 1}/${cards.length}',
                                style: t.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: last
                                    ? () => context.pop()
                                    : () => _go(_index + 1),
                                icon: Icon(
                                  last
                                      ? Icons.check_rounded
                                      : Icons.chevron_right_rounded,
                                ),
                                iconAlignment: IconAlignment.end,
                                label: Text(last ? 'Selesai' : 'Lanjut'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

/// Satu kartu yang bisa dibalik bolak-balik tanpa batas.
class _FlipTile extends StatelessWidget {
  const _FlipTile({
    required this.word,
    required this.language,
    required this.showBack,
    required this.onTap,
  });

  final WordData word;
  final Language language;
  final bool showBack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final t = Theme.of(context).textTheme;
      // Kartu mengisi ruang yang ada. Isi belakang yang panjang bisa digulir.
      final inner = max(260.0, box.maxHeight - Dimens.s5 * 2 - 2);
      final front = QuestionCard(
        child: SizedBox(
          height: inner,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(language.name, style: t.bodySmall),
              const SizedBox(height: Dimens.s3),
              CardWord(word.foreign, rtl: language.rtl),
              const SizedBox(height: Dimens.s2),
              SpeakButton(text: word.foreign, language: language),
            ],
          ),
        ),
      );
      final back = QuestionCard(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: inner),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Indonesia',
                textAlign: TextAlign.center,
                style: t.bodySmall,
              ),
              const SizedBox(height: Dimens.s2),
              CardWord(word.indonesian),
              const SizedBox(height: Dimens.s4),
              WordInfoPanel(
                word: word,
                language: language,
                showIndonesian: false,
              ),
            ],
          ),
        ),
      );
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SingleChildScrollView(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: showBack ? 1 : 0),
            duration: Motion.of(context, Motion.flip),
            curve: Curves.easeInOut,
            builder: (_, v, _) {
              final backSide = v >= 0.5;
              final angle = backSide ? (1 - v) * pi : v * pi;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(backSide ? -angle : angle),
                child: backSide ? back : front,
              );
            },
          ),
        ),
      );
    },
  );
}
