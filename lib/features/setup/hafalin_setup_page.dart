import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../study/study_service.dart';

/// Hafalin langkah 1: pilih jumlah kata dan urutan pengambilan.
class HafalinSetupPage extends ConsumerStatefulWidget {
  const HafalinSetupPage({super.key, required this.courseId});
  final int courseId;

  @override
  ConsumerState<HafalinSetupPage> createState() => _HafalinSetupPageState();
}

class _HafalinSetupPageState extends ConsumerState<HafalinSetupPage> {
  static const _custom = -1;
  int _count = 5;
  bool _random = false;
  bool _showReading = false;
  bool _showExample = false;
  bool _busy = false;
  final _customCtrl = TextEditingController(text: '20');

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  int get _effectiveCount =>
      _count == _custom ? (int.tryParse(_customCtrl.text) ?? 0) : _count;

  Future<void> _start(int available) async {
    final n = _effectiveCount;
    if (n <= 0) {
      showMessage(context, 'Isi jumlah kata minimal 1.');
      return;
    }
    setState(() => _busy = true);
    final id = await ref
        .read(studyServiceProvider)
        .startHafalin(
          widget.courseId,
          count: n,
          random: _random,
          showReading: _showReading,
          showExample: _showExample,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) {
      showMessage(context, 'Tidak ada kata Belum Hafal.');
      return;
    }
    context.pushReplacement('/sesi/$id');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final available = ref.watch(_unlearnedProvider(widget.courseId));
    return Scaffold(
      appBar: AppBar(title: const Text('Hafalin')),
      body: AsyncView(
        value: available,
        data: (n) => ListView(
          padding: const EdgeInsets.all(Dimens.s5),
          children: [
            Text('$n kata Belum Hafal', style: t.bodySmall),
            const SizedBox(height: Dimens.s4),
            const SectionLabel('Jumlah kata'),
            ChoiceChips<int>(
              options: const [5, 10, 15, _custom],
              selected: _count,
              label: (v) => v == _custom ? 'Isi sendiri' : '$v',
              onSelected: (v) => setState(() => _count = v),
            ),
            if (_count == _custom) ...[
              const SizedBox(height: Dimens.s3),
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _customCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
            if (_effectiveCount > n && n > 0) ...[
              const SizedBox(height: Dimens.s2),
              Text('Sisa $n kata, jadi semua dipakai.', style: t.bodySmall),
            ],
            const SizedBox(height: Dimens.s5),
            const SectionLabel('Ambil kata'),
            ChoiceChips<bool>(
              options: const [false, true],
              selected: _random,
              label: (v) => v ? 'Acak' : 'Urut file',
              onSelected: (v) => setState(() => _random = v),
            ),
            const SizedBox(height: Dimens.s5),
            const SectionLabel('Di kartu'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan Cara Baca'),
              value: _showReading,
              onChanged: (v) => setState(() => _showReading = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan Contoh Kalimat'),
              value: _showExample,
              onChanged: (v) => setState(() => _showExample = v),
            ),
            if (_showReading || _showExample)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: c.warning),
                  const SizedBox(width: Dimens.s2),
                  Expanded(
                    child: Text(
                      'Bisa membocorkan jawaban, jadi dihitung sebagai '
                      'Bantuan. Kata tidak naik ke Sudah Hafal.',
                      style: t.bodySmall,
                    ),
                  ),
                ],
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
              onPressed: _busy || (available.value ?? 0) == 0
                  ? null
                  : () => _start(available.value ?? 0),
              child: const Text('Mulai'),
            ),
          ),
        ),
      ),
    );
  }
}

final _unlearnedProvider = FutureProvider.family<int, int>((ref, id) {
  ref.watch(refreshTickProvider);
  return ref.watch(wordRepoProvider).unlearnedCount(id);
});
