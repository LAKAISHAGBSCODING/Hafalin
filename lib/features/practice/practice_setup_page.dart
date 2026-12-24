import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/choice_builder.dart';
import '../../domain/models.dart';
import '../study/study_service.dart';
import 'practice_providers.dart';

enum WordSource {
  belum('Belum Hafal'),
  sudah('Sudah Hafal'),
  semua('Semua');

  const WordSource(this.label);
  final String label;
}

/// Pilihan latihan yang diingat.
class PracticeConfig {
  const PracticeConfig({
    this.count = 10,
    this.mode = CardMode.ketik,
    this.direction = Direction.idToForeign,
    this.source = WordSource.semua,
    this.random = true,
    this.showReading = false,
    this.showExample = false,
  });

  /// 0 berarti semua.
  final int count;
  final CardMode mode;
  final Direction direction;
  final WordSource source;
  final bool random;
  final bool showReading;
  final bool showExample;

  PracticeConfig copyWith({
    int? count,
    CardMode? mode,
    Direction? direction,
    WordSource? source,
    bool? random,
    bool? showReading,
    bool? showExample,
  }) => PracticeConfig(
    count: count ?? this.count,
    mode: mode ?? this.mode,
    direction: direction ?? this.direction,
    source: source ?? this.source,
    random: random ?? this.random,
    showReading: showReading ?? this.showReading,
    showExample: showExample ?? this.showExample,
  );

  String encode() => jsonEncode({
    'count': count,
    'mode': mode.id,
    'direction': direction.id,
    'source': source.name,
    'random': random,
    'reading': showReading,
    'example': showExample,
  });

  static PracticeConfig? decode(String? s) {
    if (s == null) return null;
    try {
      final j = jsonDecode(s) as Map;
      return PracticeConfig(
        count: j['count'] as int? ?? 10,
        mode: CardMode.fromId(j['mode'] as String? ?? 'ketik'),
        direction: Direction.fromId(j['direction'] as String? ?? 'id_asing'),
        source: WordSource.values.firstWhere(
          (w) => w.name == j['source'],
          orElse: () => WordSource.semua,
        ),
        random: j['random'] as bool? ?? true,
        showReading: j['reading'] as bool? ?? false,
        showExample: j['example'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  static String key(PracticeType t) => 'latihan_${t.id}';
}

/// Mode yang bisa dipilih di Latihan Bebas.
const bebasModes = [
  CardMode.ketik,
  CardMode.pilihan,
  CardMode.bolak,
  CardMode.dengar,
];

/// Pilih kata dan mode untuk sebuah latihan.
({List<int> ids, CardMode mode, Direction direction, String? error})
selectPractice(
  PracticeType type,
  PracticeConfig cfg,
  PracticeAvailability a, {
  List<int>? preset,
  Random? rng,
}) {
  final r = rng ?? Random();
  List<Word> pool;
  CardMode mode;
  Direction direction;
  switch (type) {
    case PracticeType.artikel:
      pool = a.words
          .where((w) => const ArticleRule().of(w.data) != null)
          .toList();
      mode = CardMode.artikel;
      direction = Direction.idToForeign;
    case PracticeType.dengar:
      pool = [...a.words];
      mode = CardMode.dengar;
      direction = Direction.foreignToId;
    case PracticeType.bandel:
      final set = a.stubborn.toSet();
      pool = a.words.where((w) => set.contains(w.id)).toList();
      mode = CardMode.ketik;
      direction = Direction.idToForeign;
    case PracticeType.bebas:
    case PracticeType.kilat:
      pool = switch (cfg.source) {
        WordSource.belum => a.words.where((w) => !w.memorized).toList(),
        WordSource.sudah => a.words.where((w) => w.memorized).toList(),
        WordSource.semua => [...a.words],
      };
      mode = cfg.mode;
      direction = cfg.mode == CardMode.dengar
          ? Direction.foreignToId
          : cfg.direction;
  }
  if (preset != null) {
    final set = preset.toSet();
    pool = a.words.where((w) => set.contains(w.id)).toList();
  }
  if (pool.isEmpty) {
    return (
      ids: [],
      mode: mode,
      direction: direction,
      error: 'Tidak ada kata untuk sumber ini.',
    );
  }
  if (mode == CardMode.pilihan &&
      !const ChoiceBuilder().canBuild(a.words.map((w) => w.data), direction)) {
    return (
      ids: [],
      mode: mode,
      direction: direction,
      error: '4 Pilihan butuh minimal 4 jawaban berbeda di pembelajaran ini.',
    );
  }
  if (cfg.random || type == PracticeType.bandel) {
    pool.shuffle(r);
  }
  final n = preset != null || cfg.count == 0 ? pool.length : cfg.count;
  return (
    ids: pool.take(n).map((w) => w.id).toList(),
    mode: mode,
    direction: direction,
    error: null,
  );
}

/// Mulai latihan dengan pilihan terakhir (satu ketukan).
Future<void> quickStartPractice(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  PracticeType type,
) async {
  final settings = await ref.read(settingsProvider.future);
  final cfg =
      PracticeConfig.decode(settings.values[PracticeConfig.key(type)]) ??
      const PracticeConfig();
  final a = await ref.read(practiceAvailabilityProvider(courseId).future);
  final sel = selectPractice(type, cfg, a);
  if (!context.mounted) return;
  if (sel.error != null) {
    showMessage(context, sel.error!);
    return;
  }
  final id = await ref
      .read(studyServiceProvider)
      .startPractice(
        courseId: courseId,
        type: type,
        mode: sel.mode,
        direction: sel.direction,
        wordIds: sel.ids,
        showReading: cfg.showReading,
        showExample: cfg.showExample,
      );
  if (id != null && context.mounted) context.push('/sesi/$id');
}

class PracticeSetupPage extends ConsumerStatefulWidget {
  const PracticeSetupPage({
    super.key,
    required this.courseId,
    required this.type,
    this.presetWordIds,
  });

  final int courseId;
  final PracticeType type;

  /// Kata yang sudah dipilih (misalnya dari Kata tersulit).
  final List<int>? presetWordIds;

  @override
  ConsumerState<PracticeSetupPage> createState() => _PracticeSetupPageState();
}

class _PracticeSetupPageState extends ConsumerState<PracticeSetupPage> {
  PracticeConfig? _cfg;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final s = await ref.read(settingsProvider.future);
      setState(() {
        _cfg =
            PracticeConfig.decode(s.values[PracticeConfig.key(widget.type)]) ??
            const PracticeConfig();
      });
    });
  }

  Future<void> _start(PracticeAvailability a) async {
    final cfg = _cfg!;
    final sel = selectPractice(
      widget.type,
      cfg,
      a,
      preset: widget.presetWordIds,
    );
    if (sel.error != null) {
      showMessage(context, sel.error!);
      return;
    }
    setState(() => _busy = true);
    if (widget.presetWordIds == null) {
      await ref
          .read(settingsProvider.notifier)
          .set(PracticeConfig.key(widget.type), cfg.encode());
    }
    final id = await ref
        .read(studyServiceProvider)
        .startPractice(
          courseId: widget.courseId,
          type: widget.type,
          mode: sel.mode,
          direction: sel.direction,
          wordIds: sel.ids,
          showReading: cfg.showReading,
          showExample: cfg.showExample,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (id != null) context.pushReplacement('/sesi/$id');
  }

  @override
  Widget build(BuildContext context) {
    final avail = ref.watch(practiceAvailabilityProvider(widget.courseId));
    final cfg = _cfg;
    final t = Theme.of(context).textTheme;
    final type = widget.type;
    final preset = widget.presetWordIds;
    return Scaffold(
      appBar: AppBar(title: Text(type.label)),
      body: cfg == null
          ? const LoadingView()
          : AsyncView(
              value: avail,
              data: (a) {
                final reason = a.reasons[type];
                final choiceOk = const ChoiceBuilder().canBuild(
                  a.words.map((w) => w.data),
                  cfg.direction,
                );
                return ListView(
                  padding: const EdgeInsets.all(Dimens.s5),
                  children: [
                    if (reason != null && preset == null)
                      Text(reason, style: t.bodyMedium)
                    else ...[
                      if (preset != null)
                        Text(
                          '${preset.length} kata tersulit dipilih.',
                          style: t.bodyMedium,
                        )
                      else ...[
                        const SectionLabel('Jumlah kata'),
                        ChoiceChips<int>(
                          options: const [10, 20, 0],
                          selected: cfg.count,
                          label: (v) => v == 0 ? 'Semua' : '$v',
                          onSelected: (v) =>
                              setState(() => _cfg = cfg.copyWith(count: v)),
                        ),
                      ],
                      if (type == PracticeType.bebas) ...[
                        const SizedBox(height: Dimens.s5),
                        const SectionLabel('Mode'),
                        ChoiceChips<CardMode>(
                          options: bebasModes,
                          selected: cfg.mode,
                          label: (m) => m.label,
                          onSelected: (m) =>
                              setState(() => _cfg = cfg.copyWith(mode: m)),
                        ),
                        if (cfg.mode == CardMode.pilihan && !choiceOk)
                          Padding(
                            padding: const EdgeInsets.only(top: Dimens.s2),
                            child: Text(
                              '4 Pilihan nonaktif: butuh minimal 4 jawaban '
                              'berbeda di pembelajaran ini.',
                              style: t.bodySmall?.copyWith(
                                color: context.colors.error,
                              ),
                            ),
                          ),
                        if (cfg.mode == CardMode.dengar &&
                            a.reasons[PracticeType.dengar] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: Dimens.s2),
                            child: Text(
                              a.reasons[PracticeType.dengar]!,
                              style: t.bodySmall?.copyWith(
                                color: context.colors.error,
                              ),
                            ),
                          ),
                        if (cfg.mode != CardMode.dengar) ...[
                          const SizedBox(height: Dimens.s5),
                          const SectionLabel('Arah tebakan'),
                          ChoiceChips<Direction>(
                            options: Direction.values,
                            selected: cfg.direction,
                            label: (d) => d.label,
                            onSelected: (d) => setState(
                              () => _cfg = cfg.copyWith(direction: d),
                            ),
                          ),
                        ],
                        if (preset == null) ...[
                          const SizedBox(height: Dimens.s5),
                          const SectionLabel('Sumber kata'),
                          ChoiceChips<WordSource>(
                            options: WordSource.values,
                            selected: cfg.source,
                            label: (s) => s.label,
                            onSelected: (s) =>
                                setState(() => _cfg = cfg.copyWith(source: s)),
                          ),
                          const SizedBox(height: Dimens.s5),
                          const SectionLabel('Urutan'),
                          ChoiceChips<bool>(
                            options: const [true, false],
                            selected: cfg.random,
                            label: (v) => v ? 'Acak' : 'Urut file',
                            onSelected: (v) =>
                                setState(() => _cfg = cfg.copyWith(random: v)),
                          ),
                        ],
                        if (cfg.mode == CardMode.ketik ||
                            cfg.mode == CardMode.pilihan ||
                            cfg.mode == CardMode.bolak) ...[
                          const SizedBox(height: Dimens.s4),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Tampilkan Cara Baca'),
                            value: cfg.showReading,
                            onChanged: (v) => setState(
                              () => _cfg = cfg.copyWith(showReading: v),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Tampilkan Contoh Kalimat'),
                            value: cfg.showExample,
                            onChanged: (v) => setState(
                              () => _cfg = cfg.copyWith(showExample: v),
                            ),
                          ),
                          if (cfg.mode == CardMode.ketik &&
                              cfg.direction == Direction.idToForeign &&
                              (cfg.showReading || cfg.showExample))
                            Text(
                              'Bisa membocorkan jawaban, jadi dihitung sebagai '
                              'Bantuan.',
                              style: t.bodySmall,
                            ),
                        ],
                      ],
                    ],
                  ],
                );
              },
            ),
      bottomNavigationBar: Glass(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(Dimens.s4),
            child: FilledButton(
              onPressed:
                  _busy ||
                      cfg == null ||
                      avail.value == null ||
                      (avail.value!.reasons[type] != null && preset == null)
                  ? null
                  : () => _start(avail.value!),
              child: const Text('Mulai'),
            ),
          ),
        ),
      ),
    );
  }
}
