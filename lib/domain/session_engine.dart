import 'models.dart';

/// Tahap dalam satu sesi.
enum SessionPhase {
  /// Layar Hafalan (info lengkap) sebelum kartu.
  study('hafalan'),
  cards('kartu'),
  done('selesai');

  const SessionPhase(this.id);
  final String id;

  static SessionPhase fromId(String id) =>
      values.firstWhere((p) => p.id == id, orElse: () => cards);
}

class SessionItem {
  const SessionItem(this.wordId, {this.repeat = false});
  final int wordId;

  /// Pengulangan di akhir sesi (bukan percobaan pertama).
  final bool repeat;

  Map<String, Object?> toJson() => {'w': wordId, 'r': repeat};
  factory SessionItem.fromJson(Map<String, Object?> j) =>
      SessionItem(j['w']! as int, repeat: j['r'] as bool? ?? false);
}

/// Hasil per kata dalam sesi.
class WordOutcome {
  WordOutcome({
    this.first,
    this.promoted = false,
    this.demoted = false,
    this.lastResult,
  });

  /// Hasil pada percobaan pertama.
  AnswerResult? first;
  AnswerResult? lastResult;
  bool promoted;
  bool demoted;

  bool get missedFirst => first != null && first != AnswerResult.benar;

  Map<String, Object?> toJson() => {
    'f': first?.id,
    'l': lastResult?.id,
    'p': promoted,
    'd': demoted,
  };

  factory WordOutcome.fromJson(Map<String, Object?> j) => WordOutcome(
    first: j['f'] == null ? null : AnswerResult.fromId(j['f']! as String),
    lastResult: j['l'] == null ? null : AnswerResult.fromId(j['l']! as String),
    promoted: j['p'] as bool? ?? false,
    demoted: j['d'] as bool? ?? false,
  );
}

/// Pengaturan sesi yang dipilih sebelum main.
class SessionOptions {
  const SessionOptions({
    required this.context,
    this.showReading = false,
    this.showExample = false,
    this.practice,
    this.stage,
    this.category = '',
  });

  final AnswerContext context;
  final bool showReading;
  final bool showExample;
  final PracticeType? practice;

  /// Nomor bagian di [category] kalau sesi ini langkah belajar kategori.
  final int? stage;

  /// Kunci kategori untuk [stage]. Kosong untuk kata tanpa kategori.
  final String category;

  Map<String, Object?> toJson() => {
    'context': context.id,
    'showReading': showReading,
    'showExample': showExample,
    'practice': practice?.id,
    if (stage != null) 'stage': stage,
    if (category.isNotEmpty) 'category': category,
  };

  factory SessionOptions.fromJson(Map<String, Object?> j) => SessionOptions(
    context: AnswerContext.fromId(j['context'] as String? ?? 'bebas'),
    showReading: j['showReading'] as bool? ?? false,
    showExample: j['showExample'] as bool? ?? false,
    practice: PracticeType.fromId(j['practice'] as String?),
    stage: (j['stage'] as num?)?.toInt(),
    category: j['category'] as String? ?? '',
  );
}

/// Keadaan sesi yang disimpan setiap selesai satu kartu.
class SessionState {
  SessionState({
    required this.phase,
    required this.queue,
    this.position = 0,
    Map<int, WordOutcome>? outcomes,
  }) : outcomes = outcomes ?? {};

  factory SessionState.start(List<int> wordIds, {required bool withStudy}) =>
      SessionState(
        phase: wordIds.isEmpty
            ? SessionPhase.done
            : (withStudy ? SessionPhase.study : SessionPhase.cards),
        queue: [for (final id in wordIds) SessionItem(id)],
      );

  SessionPhase phase;
  final List<SessionItem> queue;
  int position;
  final Map<int, WordOutcome> outcomes;

  SessionItem? get current =>
      phase == SessionPhase.cards && position < queue.length
      ? queue[position]
      : null;

  /// Jumlah kartu percobaan pertama.
  int get firstCount => queue.where((i) => !i.repeat).length;

  int get answeredFirst => queue.take(position).where((i) => !i.repeat).length;

  void startCards() {
    if (phase == SessionPhase.study) phase = SessionPhase.cards;
  }

  /// Catat jawaban akhir untuk kartu saat ini lalu maju ke kartu berikutnya.
  /// Kata yang salah atau Lupa diulang di akhir sesi kalau [repeatOnMiss].
  void record(
    AnswerResult result, {
    bool repeatOnMiss = true,
    bool promoted = false,
    bool demoted = false,
  }) {
    final item = current;
    if (item == null) return;
    final o = outcomes.putIfAbsent(item.wordId, WordOutcome.new);
    if (!item.repeat) o.first ??= result;
    o.lastResult = result;
    o.promoted |= promoted;
    o.demoted |= demoted;
    if (repeatOnMiss && result.isMiss) {
      queue.add(SessionItem(item.wordId, repeat: true));
    }
    position++;
    if (position >= queue.length) phase = SessionPhase.done;
  }

  /// Akhiri sesi lebih awal (misalnya waktu Kilat habis).
  void finish() => phase = SessionPhase.done;

  List<int> get wordIds => [
    for (final i in queue)
      if (!i.repeat) i.wordId,
  ];

  List<int> get missedWordIds => [
    for (final id in wordIds)
      if (outcomes[id]?.missedFirst ?? false) id,
  ];

  Map<String, Object?> toJson() => {
    'phase': phase.id,
    'queue': [for (final i in queue) i.toJson()],
    'pos': position,
    'outcomes': {
      for (final e in outcomes.entries) '${e.key}': e.value.toJson(),
    },
  };

  factory SessionState.fromJson(Map<String, Object?> j) => SessionState(
    phase: SessionPhase.fromId(j['phase'] as String? ?? 'kartu'),
    queue: [
      for (final i in (j['queue'] as List? ?? const []))
        SessionItem.fromJson((i as Map).cast<String, Object?>()),
    ],
    position: j['pos'] as int? ?? 0,
    outcomes: {
      for (final e in ((j['outcomes'] as Map?) ?? const {}).entries)
        int.parse(e.key as String): WordOutcome.fromJson(
          (e.value as Map).cast<String, Object?>(),
        ),
    },
  );
}
