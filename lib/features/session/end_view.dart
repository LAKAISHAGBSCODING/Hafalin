import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/session_engine.dart';
import '../course/course_providers.dart';
import '../stages/stage_page.dart';
import '../study/study_service.dart';
import 'result_widgets.dart';
import 'session_data.dart';

/// Layar Akhir Sesi.
class EndView extends ConsumerStatefulWidget {
  const EndView({super.key, required this.data, required this.state});
  final SessionData data;
  final SessionState state;

  @override
  ConsumerState<EndView> createState() => _EndViewState();
}

class _EndViewState extends ConsumerState<EndView> {
  bool _busy = false;

  SessionData get d => widget.data;
  SessionState get s => widget.state;

  Future<void> _go(Future<int?> Function() start, String emptyMessage) async {
    setState(() => _busy = true);
    final id = await start();
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) {
      showMessage(context, emptyMessage);
      return;
    }
    context.pushReplacement('/sesi/$id');
  }

  Future<void> _repeatMissed(List<int> missed) async {
    final service = ref.read(studyServiceProvider);
    final courseId = d.course.id;
    if (d.kind == SessionKind.latihan) {
      await _go(
        () => service.startPractice(
          courseId: courseId,
          type: d.options.practice ?? PracticeType.bebas,
          mode: d.mode,
          direction: d.direction,
          wordIds: missed,
          showReading: d.options.showReading,
          showExample: d.options.showExample,
          stage: d.options.stage,
          category: d.options.category,
        ),
        'Tidak ada kata untuk diulang.',
      );
      return;
    }
    // Hafalin dan Ulas Ulang: kata yang salah dipelajari
    // lagi lewat Hafalin (Layar Hafalan lalu Ketik).
    final rows = await ref.read(wordRepoProvider).byIds(missed);
    final unlearned = [
      for (final w in rows)
        // Kata yang gagal diulas bisa masih Sudah Hafal, tapi tetap dilatih.
        if (d.context.isReview || !w.memorized) w.id,
    ];
    await _go(
      () => service.startHafalin(
        courseId,
        count: unlearned.length,
        random: false,
        wordIds: unlearned,
      ),
      'Semua kata itu sudah hafal.',
    );
  }

  Future<void> _nextGroup() async {
    final service = ref.read(studyServiceProvider);
    final courseId = d.course.id;
    if (d.context.isReview) {
      await _go(
        () => service.startReview(courseId, count: s.firstCount),
        'Tidak ada lagi yang waktunya diulas.',
      );
    } else {
      // Kelompok berikutnya tetap dari kategori yang sedang dipelajari.
      await ref.read(courseWordsProvider(courseId).future);
      final next = ref.read(stagePlanProvider(courseId)).value?.current;
      if (!mounted) return;
      await _go(
        () => service.startHafalin(
          courseId,
          count: s.firstCount,
          wordIds: next?.unlearnedIds.take(s.firstCount).toList(),
          random: false,
          showReading: d.options.showReading,
          showExample: d.options.showExample,
        ),
        'Semua kata sudah hafal.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final ids = s.wordIds;
    final review = d.context.isReview;
    final learning =
        d.context.canPromote &&
        d.mode == CardMode.ketik &&
        d.direction == Direction.idToForeign;

    final List<int> good, bad;
    final String goodLabel, badLabel;
    if (review) {
      bad = [
        for (final id in ids)
          if (s.outcomes[id]?.demoted ?? false) id,
      ];
      good = [
        for (final id in ids)
          if (!bad.contains(id)) id,
      ];
      goodLabel = 'bertahan';
      badLabel = 'keluar ke Belum Hafal';
    } else if (learning) {
      good = [
        for (final id in ids)
          if (s.outcomes[id]?.promoted ?? false) id,
      ];
      bad = s.missedWordIds;
      goodLabel = 'masuk Sudah Hafal';
      badLabel = 'salah';
    } else {
      good = [
        for (final id in ids)
          if (s.outcomes[id]?.first == AnswerResult.benar) id,
      ];
      bad = s.missedWordIds;
      goodLabel = 'benar pada percobaan pertama';
      badLabel = 'salah';
    }
    // Kata yang sudah hafal sebelum sesi ini tidak bisa "masuk" lagi, jadi
    // ditulis terpisah supaya jawaban benarnya tidak terlihat gagal.
    final kept = [
      if (learning)
        for (final id in ids)
          if (s.outcomes[id]?.first == AnswerResult.benar &&
              !good.contains(id) &&
              (d.rows[id]?.memorized ?? false))
            id,
    ];
    final missed = s.missedWordIds;
    final isToday = d.kind == SessionKind.today;
    final stage = d.kind == SessionKind.latihan ? d.options.stage : null;

    List<Widget> section(String title, List<int> ids) => resultSection(
      title: title,
      items: resultItems([for (final id in ids) d.words[id]]),
      language: d.language,
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Dimens.s5),
            children: [
              Text('Sesi selesai', style: t.headlineMedium),
              const SizedBox(height: Dimens.s5),
              ResultSummary(
                stats: [
                  ResultStat(
                    Icons.check_rounded,
                    c.success,
                    good.length,
                    goodLabel,
                  ),
                  if (kept.isNotEmpty)
                    ResultStat(
                      Icons.verified_outlined,
                      c.primary,
                      kept.length,
                      'benar, memang sudah hafal',
                    ),
                  ResultStat(
                    Icons.close_rounded,
                    c.error,
                    bad.length,
                    badLabel,
                  ),
                ],
              ),
              ...section(review ? 'Keluar' : 'Salah', bad),
              ...section(
                review ? 'Bertahan' : (learning ? 'Hafal' : 'Benar'),
                good,
              ),
              ...section('Tetap hafal', kept),
              if (learning &&
                  good.length + kept.length < ids.length - bad.length) ...[
                const SizedBox(height: Dimens.s4),
                Text(
                  'Kata yang benar setelah Bantuan, cek ejaan, atau di '
                  'pengulangan belum naik. Kata itu bisa naik di sesi '
                  'berikutnya.',
                  style: t.bodySmall,
                ),
              ],
            ],
          ),
        ),
        BottomBar(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(Dimens.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (missed.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Dimens.s2),
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _repeatMissed(missed),
                        child: Text('Ulangi yang Salah (${missed.length})'),
                      ),
                    ),
                  if (stage != null)
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => continueStage(
                              context,
                              ref,
                              d.course.id,
                              d.options.category,
                              stage,
                              StageStep.uji,
                            ),
                      child: const Text(
                        'Lanjut ke 3. Uji',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else if (isToday)
                    FilledButton(
                      onPressed: () =>
                          context.pushReplacement('/kategori/${d.course.id}'),
                      child: const Text('Lihat Kategori'),
                    )
                  else if (d.kind != SessionKind.latihan)
                    FilledButton(
                      onPressed: _busy ? null : _nextGroup,
                      child: const Text('Lanjut Kelompok Berikutnya'),
                    ),
                  if (stage != null || d.kind != SessionKind.latihan)
                    const SizedBox(height: Dimens.s2),
                  TextButton(
                    onPressed: () => context.pop(),
                    child: Text(stage != null ? 'Keluar' : 'Selesai'),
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
