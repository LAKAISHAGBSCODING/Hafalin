import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/device.dart';
import '../../core/haptics.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/answer_keys.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/word_view.dart';
import '../course/course_providers.dart';
import '../session/cards/card_env.dart';
import '../session/word_info.dart';
import '../../domain/stages.dart';
import 'stage_page.dart';

/// Kartu hafalan bebas (langkah Kenali). Ketuk kartu untuk membalik sebanyak
/// apa pun, geser untuk pindah kartu. Setelah kartu terakhir ada halaman
/// penutup, jadi geseran tertahan di situ dan tidak langsung keluar.
/// Tidak ada penilaian, jadi status kata tidak berubah.
class FlashcardsPage extends ConsumerStatefulWidget {
  const FlashcardsPage({
    super.key,
    required this.courseId,
    required this.wordIds,
    this.stage,
  });

  final int courseId;
  final List<int> wordIds;

  /// Diisi kalau dibuka dari langkah belajar kategori: halaman penutup menawarkan Latih.
  final Stage? stage;

  @override
  ConsumerState<FlashcardsPage> createState() => _FlashcardsPageState();
}

class _FlashcardsPageState extends ConsumerState<FlashcardsPage> {
  final _pages = PageController();
  final _flipped = <int>{};
  int _index = 0;
  bool _busy = false;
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

  void _restart() {
    setState(_flipped.clear);
    final d = Motion.of(context, Motion.page);
    if (d == Duration.zero) {
      _pages.jumpToPage(0);
    } else {
      _pages.animateToPage(0, duration: d * 2, curve: Curves.easeOutCubic);
    }
  }

  Future<void> _toPractice() async {
    setState(() => _busy = true);
    await continueStage(
      context,
      ref,
      widget.courseId,
      widget.stage!.category,
      widget.stage!.number,
      StageStep.latih,
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final words = ref.watch(courseWordsProvider(widget.courseId));
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final stage = widget.stage;
    return Scaffold(
      appBar: AppBar(
        title: Text(stage == null ? 'Kenali' : 'Kenali · ${stage.title}'),
        actions: [
          if (_cards != null && _index < _cards!.length)
            StarButton(wordId: _cards![_index].id),
          const AutoSpeakButton(),
        ],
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
                final atEnd = _index >= cards.length;
                final shown = min(_index + 1, cards.length);
                void flip(WordData w) {
                  Haptics.tick(context);
                  setState(() {
                    if (!_flipped.remove(w.id)) _flipped.add(w.id);
                  });
                }

                final time = Motion.of(context, Motion.page);
                void move(int to) {
                  if (time == Duration.zero) {
                    _pages.jumpToPage(to);
                  } else {
                    _pages.animateToPage(
                      to,
                      duration: time,
                      curve: Curves.easeOutCubic,
                    );
                  }
                }

                return AnswerKeys(
                  onEnter: atEnd ? null : () => flip(cards[_index]),
                  onLeft: _index > 0 ? () => move(_index - 1) : null,
                  onRight: atEnd ? null : () => move(_index + 1),
                  child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Dimens.s5,
                          Dimens.s2,
                          Dimens.s5,
                          0,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: shown / cards.length,
                                  minHeight: 6,
                                  color: c.primary,
                                  backgroundColor: c.border,
                                ),
                              ),
                            ),
                            const SizedBox(width: Dimens.s3),
                            Text(
                              '$shown/${cards.length}',
                              style: t.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _pages,
                          itemCount: cards.length + 1,
                          onPageChanged: (i) {
                            setState(() => _index = i);
                            if (i < cards.length &&
                                !_flipped.contains(cards[i].id)) {
                              _speakFront(i);
                            }
                          },
                          itemBuilder: (_, i) {
                            const pad = EdgeInsets.fromLTRB(
                              Dimens.s5,
                              Dimens.s4,
                              Dimens.s5,
                              Dimens.s3,
                            );
                            if (i == cards.length) {
                              return Padding(
                                padding: pad,
                                child: _EndCard(
                                  count: cards.length,
                                  hasNext: stage != null,
                                  busy: _busy,
                                  onPractice: _toPractice,
                                  onRestart: _restart,
                                  onExit: () => context.pop(),
                                ),
                              );
                            }
                            final w = cards[i];
                            return Padding(
                              padding: pad,
                              child: _FlipTile(
                                word: w,
                                language: lang,
                                showBack: _flipped.contains(w.id),
                                onTap: () => flip(w),
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: Dimens.s4),
                        child: Text(
                          atEnd
                              ? 'Geser ke kanan untuk melihat kartu lagi'
                              : hasKeyboard
                              ? 'Spasi untuk membalik · panah untuk pindah'
                              : 'Ketuk kartu untuk membalik · geser untuk '
                                    'pindah',
                          textAlign: TextAlign.center,
                          style: t.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  ),
                );
              },
            ),
    );
  }
}

/// Satu kartu yang bisa dibalik bolak-balik tanpa batas. Kata utama di depan
/// dan di belakang ada di posisi yang sama, jadi mata tidak perlu pindah.
/// Info tambahan kecil di bawahnya.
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

  /// Susunan dua sisi: label dan kata utama tepat di atas tengah kartu,
  /// detail di bawah tengah.
  Widget _face(
    BuildContext context, {
    required String label,
    required String text,
    required bool rtl,
    required Widget details,
  }) {
    final t = Theme.of(context).textTheme;
    return QuestionCard(
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: t.bodySmall),
                  const SizedBox(height: Dimens.s2),
                  CardWord(text, rtl: rtl),
                ],
              ),
            ),
          ),
          const SizedBox(height: Dimens.s3),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: details,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final dir = language.rtl ? TextDirection.rtl : TextDirection.ltr;

    Widget info(
      String label,
      String value, {
      bool foreign = false,
      String detail = '',
    }) => Padding(
      padding: const EdgeInsets.only(bottom: Dimens.s3),
      child: Column(
        children: [
          Text(label, style: t.labelSmall?.copyWith(color: c.textSecondary)),
          Text(
            value,
            textAlign: TextAlign.center,
            textDirection: foreign ? dir : TextDirection.ltr,
            style: t.bodyMedium,
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: c.textSecondary),
            ),
        ],
      ),
    );

    final front = _face(
      context,
      label: language.name,
      text: word.foreign,
      rtl: language.rtl,
      details: Center(
        child: SpeakButton(text: word.foreign, language: language),
      ),
    );
    final back = _face(
      context,
      label: 'Indonesia',
      text: word.indonesian,
      rtl: false,
      details: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  word.foreign,
                  textDirection: dir,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: c.textSecondary),
                ),
              ),
              SpeakButton(text: word.foreign, language: language, size: 18),
            ],
          ),
          const SizedBox(height: Dimens.s2),
          if (word.reading.isNotEmpty) info('Cara Baca', word.reading),
          if (word.example.isNotEmpty)
            info(
              'Contoh Kalimat',
              word.example,
              foreign: true,
              detail: word.exampleMeaning,
            ),
          if (word.note.isNotEmpty) info('Catatan', word.note),
          if (word.mnemonic.isNotEmpty) info('Mirip', word.mnemonic),
        ],
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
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
    );
  }
}

/// Halaman penutup setelah kartu terakhir.
class _EndCard extends StatelessWidget {
  const _EndCard({
    required this.count,
    required this.hasNext,
    required this.busy,
    required this.onPractice,
    required this.onRestart,
    required this.onExit,
  });

  final int count;
  final bool hasNext;
  final bool busy;
  final VoidCallback onPractice;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return QuestionCard(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.check_circle_rounded, size: 56, color: c.success),
              const SizedBox(height: Dimens.s3),
              Text(
                'Semua $count kartu sudah dilihat',
                textAlign: TextAlign.center,
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Dimens.s1),
              Text(
                hasNext
                    ? 'Lanjut latih supaya makin ingat, atau lihat kartunya lagi.'
                    : 'Lihat kartunya lagi atau keluar.',
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: Dimens.s6),
              if (hasNext) ...[
                FilledButton.icon(
                  onPressed: busy ? null : onPractice,
                  icon: const Icon(Icons.grid_view_rounded),
                  label: const Text('Lanjut ke 2. Latih'),
                ),
                const SizedBox(height: Dimens.s2),
              ],
              // Tanpa langkah berikutnya, mengulang jadi tombol utamanya.
              (hasNext ? OutlinedButton.icon : FilledButton.icon)(
                onPressed: busy ? null : onRestart,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Lihat kartu dari awal'),
              ),
              const SizedBox(height: Dimens.s2),
              TextButton(onPressed: onExit, child: const Text('Keluar')),
            ],
          ),
        ),
      ),
    );
  }
}
