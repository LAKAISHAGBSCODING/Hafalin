import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/status_rules.dart';
import '../study/study_service.dart';

/// Ulas Ulang: pilih jumlah dan urutan. Selalu Ketik, Indonesia ke Bahasa
/// Asing.
class ReviewSetupPage extends ConsumerStatefulWidget {
  const ReviewSetupPage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<ReviewSetupPage> createState() => _ReviewSetupPageState();
}

class _ReviewSetupPageState extends ConsumerState<ReviewSetupPage> {
  static const _all = 0;
  int _count = 10;
  ReviewOrder _order = ReviewOrder.due;
  bool _busy = false;

  /// Null: belum dipilih, ikut ada tidaknya kata yang waktunya diulas.
  bool? _free;

  Future<void> _start(bool free) async {
    setState(() => _busy = true);
    final id = await ref
        .read(studyServiceProvider)
        .startReview(
          widget.courseId,
          count: _count == _all ? null : _count,
          order: _order,
          free: free,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) {
      showMessage(context, 'Belum ada kata Sudah Hafal.');
      return;
    }
    context.pushReplacement('/sesi/$id');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pool = ref.watch(_poolProvider(widget.courseId));
    final due = pool.value?.due ?? 0;
    final all = pool.value?.all ?? 0;
    final free = _free ?? due == 0;
    final available = free ? all : due;
    return Scaffold(
      appBar: AppBar(title: const Text('Ulas Ulang')),
      body: AsyncView(
        value: pool,
        data: (_) => ListView(
          padding: const EdgeInsets.all(Dimens.s5),
          children: [
            const SectionLabel('Kata'),
            ChoiceChips<bool>(
              options: const [false, true],
              selected: free,
              label: (v) =>
                  v ? 'Semua yang hafal ($all)' : 'Waktunya diulas ($due)',
              onSelected: (v) => setState(() => _free = v),
            ),
            if (available == 0) ...[
              const SizedBox(height: Dimens.s2),
              Text(
                free
                    ? 'Belum ada kata Sudah Hafal.'
                    : 'Belum ada yang waktunya diulas.',
                style: t.bodyMedium,
              ),
            ],
            const SizedBox(height: Dimens.s5),
            const SectionLabel('Jumlah'),
            ChoiceChips<int>(
              options: const [5, 10, _all],
              selected: _count,
              label: (v) => v == _all ? 'Semua' : '$v',
              onSelected: (v) => setState(() => _count = v),
            ),
            const SizedBox(height: Dimens.s5),
            const SectionLabel('Urutan'),
            ChoiceChips<ReviewOrder>(
              options: ReviewOrder.values,
              selected: _order,
              label: (v) => v.label,
              onSelected: (v) => setState(() => _order = v),
            ),
            const SizedBox(height: Dimens.s5),
            Text(
              free
                  ? 'Hanya latihan. Salah atau benar, kata tetap Sudah Hafal '
                        'dan jadwal ulasnya tidak berubah.'
                  : 'Ketik jawaban dalam bahasa asing. Salah, pakai Bantuan, '
                        'atau Nyerah memakai 1 dari $reviewChances '
                        'kesempatan. Kata kembali ke Belum Hafal kalau gagal '
                        '$reviewChances kali berturut-turut.',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s4),
            child: FilledButton(
              onPressed: _busy || available == 0 ? null : () => _start(free),
              child: const Text('Mulai'),
            ),
          ),
        ),
      ),
    );
  }
}

final _poolProvider = FutureProvider.family<({int due, int all}), int>((
  ref,
  id,
) async {
  ref.watch(refreshTickProvider);
  final p = await ref.read(studyServiceProvider).reviewPool(id);
  return (due: p.due.length, all: p.all.length);
});
