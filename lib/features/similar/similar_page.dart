import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart' show WordX;
import '../../domain/language.dart';
import '../../domain/similar_words.dart';
import '../../domain/word_view.dart';
import '../course/course_providers.dart';
import '../library/quiz_page.dart';
import '../search/word_sheet.dart';
import '../session/word_info.dart';

final similarGroupsProvider = FutureProvider.autoDispose
    .family<List<SimilarGroup>, int>((ref, courseId) async {
      final course = await ref.watch(courseProvider(courseId).future);
      final words = await ref.watch(courseWordsProvider(courseId).future);
      if (course == null) return const [];
      return SimilarWords(
        german: Language.of(course.language).isGerman,
      ).groups([for (final w in words) w.data]);
    });

/// Kata yang mudah tertukar, dikelompokkan supaya bedanya terlihat.
class SimilarPage extends ConsumerStatefulWidget {
  const SimilarPage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<SimilarPage> createState() => _SimilarPageState();
}

class _SimilarPageState extends ConsumerState<SimilarPage> {
  SimilarKind? _picked;

  static String _intro(SimilarKind kind) => switch (kind) {
    SimilarKind.sound =>
      'Bunyi atau tulisannya hampir sama, tapi artinya beda.',
    SimilarKind.root => 'Akarnya sama. Awalannya yang mengubah arti.',
    SimilarKind.meaning =>
      'Artinya sama. Lihat contoh kalimatnya untuk tahu kapan dipakai.',
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final groups = ref.watch(similarGroupsProvider(widget.courseId));
    final all = groups.value ?? const <SimilarGroup>[];
    final kinds = [
      for (final k in SimilarKind.values)
        if (all.any((g) => g.kind == k)) k,
    ];
    final kind = kinds.contains(_picked) ? _picked : kinds.firstOrNull;
    final shown = [
      for (final g in all)
        if (g.kind == kind) g,
    ];
    final language = course == null ? null : Language.of(course.language);
    return Scaffold(
      appBar: AppBar(title: const Text('Mirip tapi Beda')),
      body: AsyncView(
        value: groups,
        data: (_) => language == null || kind == null
            ? const EmptyView(
                icon: Icons.compare_rounded,
                title: 'Belum ada kata yang mirip',
                message: 'Kelompoknya muncul sendiri kalau katanya bertambah.',
              )
            : ListView.builder(
                padding: const EdgeInsets.all(Dimens.s5),
                itemCount: shown.length + 1,
                itemBuilder: (context, i) => i == 0
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (kinds.length > 1) ...[
                            Segments<SimilarKind>(
                              values: kinds,
                              selected: kind,
                              label: (k) => k.label,
                              onSelected: (k) => setState(() => _picked = k),
                            ),
                            const SizedBox(height: Dimens.s4),
                          ],
                          Text(_intro(kind), style: t.bodyMedium),
                        ],
                      )
                    : Padding(
                        padding: const EdgeInsets.only(top: Dimens.s5),
                        child: _GroupBox(shown[i - 1], language),
                      ),
              ),
      ),
      bottomNavigationBar:
          language == null || kind == null || kind == SimilarKind.meaning
          ? null
          : BottomBar(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.s4),
                  child: FilledButton(
                    onPressed: () => startQuiz(
                      context,
                      title: 'Mirip tapi Beda',
                      language: language,
                      build: (rng) => SimilarWords(
                        german: language.isGerman,
                      ).quiz(shown, language.name, rng),
                    ),
                    child: const Text('Latih kata-kata ini'),
                  ),
                ),
              ),
            ),
    );
  }
}

class _GroupBox extends StatelessWidget {
  const _GroupBox(this.group, this.language);
  final SimilarGroup group;
  final Language language;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(group.title),
      ListGroup(
        indent: Dimens.s4,
        children: [for (final w in group.words) _row(context, w)],
      ),
    ],
  );

  Widget _row(BuildContext context, WordData w) {
    final t = Theme.of(context).textTheme;
    final muted = t.bodyMedium?.copyWith(color: context.colors.textSecondary);
    final dir = language.rtl ? TextDirection.rtl : TextDirection.ltr;
    return InkWell(
      onTap: () => showWordSheet(context, w.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Dimens.s4,
          Dimens.s3,
          Dimens.s1,
          Dimens.s3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.foreign, style: t.titleMedium, textDirection: dir),
                  Text(w.indonesian, style: t.bodyLarge),
                  if (w.example.isNotEmpty) ...[
                    const SizedBox(height: Dimens.s1),
                    Text(w.example, style: muted, textDirection: dir),
                  ],
                ],
              ),
            ),
            SpeakButton(text: w.foreign, language: language, size: 20),
          ],
        ),
      ),
    );
  }
}
