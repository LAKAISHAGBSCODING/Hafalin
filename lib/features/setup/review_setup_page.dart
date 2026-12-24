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

  Future<void> _start() async {
    setState(() => _busy = true);
    final id = await ref
        .read(studyServiceProvider)
        .startReview(
          widget.courseId,
          count: _count == _all ? null : _count,
          order: _order,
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
    return Scaffold(
      appBar: AppBar(title: const Text('Ulas Ulang')),
      body: AsyncView(
        value: pool,
        data: (p) => ListView(
          padding: const EdgeInsets.all(Dimens.s5),
          children: [
            if (p.count == 0)
              Text('Belum ada kata Sudah Hafal.', style: t.bodyMedium)
            else if (p.early)
              Text(
                'Belum ada yang waktunya diulas. Kamu tetap boleh mengulas '
                '${p.count} kata lebih awal. Kalau benar, level dan '
                'jadwalnya tidak berubah.',
                style: t.bodyMedium,
              )
            else
              Text('${p.count} kata waktunya diulas', style: t.titleMedium),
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
              'Ketik jawaban dalam bahasa asing. Salah, pakai Bantuan, atau '
              'Nyerah memakai 1 dari $reviewChances kesempatan. Kata kembali '
              'ke Belum Hafal kalau gagal $reviewChances kali '
              'berturut-turut.',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Glass(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s4),
            child: FilledButton(
              onPressed: _busy || (pool.value?.count ?? 0) == 0 ? null : _start,
              child: const Text('Mulai'),
            ),
          ),
        ),
      ),
    );
  }
}

final _poolProvider = FutureProvider.family<({int count, bool early}), int>((
  ref,
  id,
) async {
  ref.watch(refreshTickProvider);
  final p = await ref.read(studyServiceProvider).reviewPool(id);
  return (count: p.words.length, early: p.early);
});
