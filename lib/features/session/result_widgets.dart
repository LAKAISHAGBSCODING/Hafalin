import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/language.dart';
import '../../domain/word_view.dart';
import 'word_info.dart' show SpeakButton;

/// Satu angka di [ResultSummary].
class ResultStat {
  const ResultStat(this.icon, this.color, this.count, this.label);
  final IconData icon;
  final Color color;
  final int count;
  final String label;
}

/// Kotak ringkasan di layar akhir: satu baris per hasil, angkanya di kanan.
class ResultSummary extends StatelessWidget {
  const ResultSummary({super.key, required this.stats});
  final List<ResultStat> stats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return ListGroup(
      children: [
        for (final s in stats)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimens.s4,
              vertical: Dimens.s3,
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.tint(s.color),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(s.icon, size: 20, color: s.color),
                ),
                const SizedBox(width: Dimens.s3),
                Expanded(child: Text(s.label, style: t.bodyLarge)),
                const SizedBox(width: Dimens.s3),
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: s.count),
                  duration: Motion.of(context, Motion.page),
                  builder: (_, v, _) => Text(
                    '$v',
                    style: t.titleLarge?.copyWith(
                      color: s.color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Satu baris hasil: teks asing, artinya, dan tombol suara.
class ResultRow extends StatelessWidget {
  const ResultRow({
    super.key,
    required this.foreign,
    required this.meaning,
    required this.language,
  });

  final String foreign;
  final String meaning;
  final Language language;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s4,
        Dimens.s2,
        Dimens.s1,
        Dimens.s2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  foreign,
                  style: t.titleSmall,
                  textDirection: language.rtl
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                ),
                if (meaning.isNotEmpty)
                  Text(
                    meaning,
                    style: t.bodyMedium?.copyWith(color: c.textSecondary),
                  ),
              ],
            ),
          ),
          SpeakButton(text: foreign, language: language, size: 22),
        ],
      ),
    );
  }
}

/// Judul dan kotak berisi baris hasil, untuk disebar ke dalam ListView supaya
/// baris di luar layar tidak ikut dibangun. Kosong kalau tidak ada isinya.
List<Widget> resultSection({
  required String title,
  required List<(String foreign, String meaning)> items,
  required Language language,
}) => [
  if (items.isNotEmpty) ...[
    const SizedBox(height: Dimens.s6),
    SectionLabel('$title · ${items.length}'),
    for (final (i, item) in items.indexed)
      GroupedItem(
        index: i,
        count: items.length,
        child: ResultRow(
          foreign: item.$1,
          meaning: item.$2,
          language: language,
        ),
      ),
  ],
];

/// Isi baris hasil dari daftar kata. Kata yang sudah terhapus dilewati.
List<(String, String)> resultItems(Iterable<WordData?> words) => [
  for (final w in words)
    if (w != null) (w.foreign, w.indonesian),
];
