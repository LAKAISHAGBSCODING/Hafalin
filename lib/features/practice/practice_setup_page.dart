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
import '../../domain/language.dart';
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
    // Latihan Bebas dan Kilat memakai semua kata terpilih. Latihan lain
    // tetap menyaring sesuai jenisnya (misalnya hanya kata benda berartikel).
    final set = preset.toSet();
    final base = type == PracticeType.bebas || type == PracticeType.kilat
        ? a.words
        : pool;
    pool = base.where((w) => set.contains(w.id)).toList();
  }
  if (pool.isEmpty) {
    return (
      ids: [],
      mode: mode,
      direction: direction,
      error: preset != null
          ? 'Tidak ada kata yang cocok untuk latihan ini di kata terpilih. '
                'Coba pilih Semua kata.'
          : 'Tidak ada kata untuk sumber ini.',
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

  Future<void> _start(
    PracticeAvailability a, {
    PracticeConfig? using,
    bool remember = true,
  }) async {
    final cfg = using ?? _cfg!;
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
    if (widget.presetWordIds == null && remember) {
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

  /// Template rekomendasi Latihan Bebas, disusun dari yang paling ringan.
  List<_Template> _templates(PracticeAvailability a) {
    final lang = Language.of(a.course.language).name;
    final hasUnlearned = a.words.any((w) => !w.memorized);
    final hasMemorized = a.words.any((w) => w.memorized);
    final fresh = hasUnlearned ? WordSource.belum : WordSource.semua;
    return [
      _Template(
        icon: Icons.grid_view_rounded,
        title: 'Pemanasan',
        detail:
            'Pilih kata yang benar dari 4 pilihan. Cocok untuk kenalan '
            'dengan kata baru.',
        tags: ['4 Pilihan', 'Indonesia → $lang', '10 kata'],
        cfg: PracticeConfig(
          mode: CardMode.pilihan,
          direction: Direction.idToForeign,
          source: fresh,
        ),
      ),
      _Template(
        icon: Icons.flip_rounded,
        title: 'Kartu Bolak-Balik',
        detail: 'Tebak dalam hati, balik kartunya, lalu nilai sendiri.',
        tags: ['Bolak-Balik', '$lang → Indonesia', '10 kata'],
        cfg: PracticeConfig(
          mode: CardMode.bolak,
          direction: Direction.foreignToId,
          source: fresh,
        ),
      ),
      _Template(
        icon: Icons.keyboard_alt_outlined,
        title: 'Latihan Ketik',
        detail:
            'Persiapan sebelum Uji Hafalan. Jawaban benar tanpa Bantuan '
            'juga menaikkan kata ke Sudah Hafal.',
        tags: ['Ketik', 'Indonesia → $lang', '10 kata'],
        cfg: PracticeConfig(
          mode: CardMode.ketik,
          direction: Direction.idToForeign,
          source: fresh,
        ),
      ),
      if (hasMemorized)
        const _Template(
          icon: Icons.refresh_rounded,
          title: 'Segarkan Hafalan',
          detail: 'Ulang cepat kata yang sudah hafal supaya tetap ingat.',
          tags: ['4 Pilihan', 'Sudah Hafal', '20 kata'],
          cfg: PracticeConfig(
            count: 20,
            mode: CardMode.pilihan,
            direction: Direction.foreignToId,
            source: WordSource.sudah,
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final avail = ref.watch(practiceAvailabilityProvider(widget.courseId));
    final cfg = _cfg;
    final t = Theme.of(context).textTheme;
    final type = widget.type;
    final preset = widget.presetWordIds;
    final isBebas = type == PracticeType.bebas && preset == null;
    return Scaffold(
      appBar: AppBar(title: Text(type.label)),
      body: cfg == null
          ? const LoadingView()
          : AsyncView(
              value: avail,
              data: (a) {
                final reason = a.reasons[type];
                if (reason != null && preset == null) {
                  return EmptyView(
                    icon: Icons.hourglass_empty_rounded,
                    title: 'Belum bisa dimulai',
                    message: reason,
                  );
                }
                final lang = Language.of(a.course.language).name;
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    Dimens.s5,
                    Dimens.s2,
                    Dimens.s5,
                    MediaQuery.paddingOf(context).bottom + Dimens.s8,
                  ),
                  children: [
                    if (isBebas) ...[
                      Text('Rekomendasi', style: t.titleMedium),
                      Text(
                        'Ketuk salah satu untuk langsung mulai.',
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: Dimens.s3),
                      for (final tpl in _templates(a)) ...[
                        _TemplateCard(
                          tpl: tpl,
                          busy: _busy,
                          onTap: () =>
                              _start(a, using: tpl.cfg, remember: false),
                        ),
                        const SizedBox(height: Dimens.s3),
                      ],
                      const SizedBox(height: Dimens.s3),
                      Text('Atur sendiri', style: t.titleMedium),
                      const SizedBox(height: Dimens.s3),
                    ],
                    if (preset != null) ...[
                      Text(
                        'Memakai ${preset.length} kata terpilih.',
                        style: t.bodyMedium,
                      ),
                      const SizedBox(height: Dimens.s4),
                    ],
                    _SettingsCard(
                      children: [
                        if (type == PracticeType.bebas)
                          _Field(
                            label: 'Mode',
                            child: _ModeGrid(
                              disabled: {
                                if (!const ChoiceBuilder().canBuild(
                                  a.words.map((w) => w.data),
                                  cfg.direction,
                                ))
                                  CardMode.pilihan:
                                      'Butuh minimal 4 jawaban berbeda di '
                                      'pembelajaran ini.',
                                if (a.reasons[PracticeType.dengar] != null)
                                  CardMode.dengar:
                                      a.reasons[PracticeType.dengar]!,
                              },
                              selected: cfg.mode,
                              onSelected: (m) =>
                                  setState(() => _cfg = cfg.copyWith(mode: m)),
                            ),
                          ),
                        if (type == PracticeType.bebas &&
                            cfg.mode != CardMode.dengar)
                          _Field(
                            label: 'Arah',
                            child: _Segments<Direction>(
                              values: Direction.values,
                              selected: cfg.direction,
                              label: (d) => d == Direction.idToForeign
                                  ? 'Indonesia → $lang'
                                  : '$lang → Indonesia',
                              onSelected: (d) => setState(
                                () => _cfg = cfg.copyWith(direction: d),
                              ),
                            ),
                          ),
                        if (type == PracticeType.bebas && preset == null)
                          _Field(
                            label: 'Kata dari',
                            child: _Segments<WordSource>(
                              values: WordSource.values,
                              selected: cfg.source,
                              label: (s) => s.label,
                              onSelected: (s) => setState(
                                () => _cfg = cfg.copyWith(source: s),
                              ),
                            ),
                          ),
                        if (preset == null)
                          _Field(
                            label: 'Jumlah',
                            child: _Segments<int>(
                              values: const [10, 20, 0],
                              selected: cfg.count,
                              label: (v) => v == 0 ? 'Semua' : '$v kata',
                              onSelected: (v) =>
                                  setState(() => _cfg = cfg.copyWith(count: v)),
                            ),
                          ),
                        if (preset == null && type == PracticeType.bebas)
                          _SwitchRow(
                            label: 'Urutan acak',
                            value: cfg.random,
                            onChanged: (v) =>
                                setState(() => _cfg = cfg.copyWith(random: v)),
                          ),
                        // Hanya mode Ketik yang memakai pilihan ini.
                        if (cfg.mode == CardMode.ketik &&
                            type == PracticeType.bebas) ...[
                          _SwitchRow(
                            label: 'Cara Baca setelah menjawab',
                            value: cfg.showReading,
                            onChanged: (v) => setState(
                              () => _cfg = cfg.copyWith(showReading: v),
                            ),
                          ),
                          _SwitchRow(
                            label: 'Contoh Kalimat setelah menjawab',
                            value: cfg.showExample,
                            onChanged: (v) => setState(
                              () => _cfg = cfg.copyWith(showExample: v),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: Dimens.s4),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _start(a),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        isBebas ? 'Mulai dengan pengaturan ini' : 'Mulai',
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _Template {
  const _Template({
    required this.icon,
    required this.title,
    required this.detail,
    required this.tags,
    required this.cfg,
  });
  final IconData icon;
  final String title;
  final String detail;
  final List<String> tags;
  final PracticeConfig cfg;
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.tpl,
    required this.onTap,
    required this.busy,
  });
  final _Template tpl;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return SurfaceBox(
      radius: Dimens.cardRadius - 4,
      onTap: busy ? null : onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.primary.withValues(alpha: 0.12),
            ),
            child: Icon(tpl.icon, color: c.primary),
          ),
          const SizedBox(width: Dimens.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tpl.title,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimens.s3 + 2,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Mulai',
                        style: TextStyle(
                          color: c.onPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(tpl.detail, style: t.bodySmall),
                const SizedBox(height: Dimens.s2),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tag in tpl.tags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimens.s2,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: c.textSecondary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: t.labelSmall?.copyWith(color: c.textSecondary),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Wadah pengaturan: setiap bagian dipisah garis tipis.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      ListGroup(indent: Dimens.s4, children: children);
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(Dimens.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: t.labelMedium),
          const SizedBox(height: Dimens.s2),
          child,
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: Dimens.s4),
    title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
    value: value,
    onChanged: onChanged,
  );
}

/// Pilihan berderet sama lebar, seperti tombol segmen.
class _Segments<T> extends StatelessWidget {
  const _Segments({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.textSecondary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Dimens.controlRadius),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(v),
                child: AnimatedContainer(
                  duration: Motion.of(context, Motion.appear),
                  curve: Curves.easeOut,
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: v == selected ? c.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      Dimens.controlRadius - 3,
                    ),
                    boxShadow: v == selected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    label(v),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: v == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: v == selected ? c.primary : c.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Empat mode dalam kisi 2×2 dengan ikon.
class _ModeGrid extends StatelessWidget {
  const _ModeGrid({
    required this.selected,
    required this.onSelected,
    this.disabled = const {},
  });
  final CardMode selected;

  /// Mode yang tidak bisa dipakai, dengan alasannya.
  final Map<CardMode, String> disabled;
  final ValueChanged<CardMode> onSelected;

  static const _short = {
    CardMode.ketik: 'Ketik',
    CardMode.pilihan: '4 Pilihan',
    CardMode.bolak: 'Bolak-Balik',
    CardMode.dengar: 'Dengar',
  };

  static const _icons = {
    CardMode.ketik: Icons.keyboard_alt_outlined,
    CardMode.pilihan: Icons.grid_view_rounded,
    CardMode.bolak: Icons.flip_rounded,
    CardMode.dengar: Icons.hearing_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - Dimens.s2) / 2;
        return Wrap(
          spacing: Dimens.s2,
          runSpacing: Dimens.s2,
          children: [
            for (final m in bebasModes)
              SizedBox(
                width: w,
                child: Opacity(
                  opacity: disabled[m] != null ? 0.45 : 1,
                  child: Material(
                    color: m == selected
                        ? c.primary.withValues(alpha: 0.12)
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Dimens.controlRadius),
                      side: BorderSide(
                        color: m == selected ? c.primary : c.border,
                        width: m == selected ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: disabled[m] != null
                          ? () => showMessage(context, disabled[m]!)
                          : () => onSelected(m),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimens.s3,
                          vertical: Dimens.s3,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _icons[m],
                              size: 20,
                              color: m == selected
                                  ? c.primary
                                  : c.textSecondary,
                            ),
                            const SizedBox(width: Dimens.s2),
                            Expanded(
                              child: Text(
                                _short[m]!,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: m == selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: m == selected ? c.primary : c.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
