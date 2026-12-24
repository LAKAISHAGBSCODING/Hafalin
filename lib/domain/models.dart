/// Enum dan model yang dipakai bersama oleh aturan, data, dan UI.
library;

/// Mode kartu (bagian 6).
enum CardMode {
  ketik('ketik', 'Ketik Jawaban'),
  pilihan('pilihan', '4 Pilihan'),
  bolak('bolak', 'Kartu Bolak-Balik'),
  dengar('dengar', 'Dengar dan Ketik'),
  artikel('artikel', 'der / die / das'),
  kalimat('kalimat', 'Lengkapi Kalimat');

  const CardMode(this.id, this.label);
  final String id;
  final String label;

  static CardMode fromId(String id) =>
      values.firstWhere((m) => m.id == id, orElse: () => ketik);

  /// Mode yang jawabannya dinilai sendiri oleh pengguna. Tidak dihitung
  /// untuk Kata Bandel dan Ketepatan per latihan.
  bool get selfGraded => this == bolak;
}

/// Arah tebakan.
enum Direction {
  idToForeign('id_asing', 'Indonesia ke Bahasa Asing'),
  foreignToId('asing_id', 'Bahasa Asing ke Indonesia');

  const Direction(this.id, this.label);
  final String id;
  final String label;

  static Direction fromId(String id) =>
      values.firstWhere((d) => d.id == id, orElse: () => idToForeign);
}

/// Jenis sesi (bagian 3).
enum SessionKind {
  hafalin('hafalin'),
  ulas('ulas'),
  today('hari_ini'),
  latihan('latihan');

  const SessionKind(this.id);
  final String id;

  static SessionKind fromId(String id) =>
      values.firstWhere((k) => k.id == id, orElse: () => latihan);
}

/// Jenis latihan (halaman F).
enum PracticeType {
  kilat('kilat', 'Kilat 60 Detik'),
  artikel('artikel', 'der / die / das'),
  dengar('dengar', 'Dengar dan Ketik'),
  bandel('bandel', 'Kata Bandel'),
  kalimat('kalimat', 'Lengkapi Kalimat'),
  bebas('bebas', 'Latihan Bebas');

  const PracticeType(this.id, this.label);
  final String id;
  final String label;

  static PracticeType? fromId(String? id) {
    for (final p in values) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Hasil akhir satu kartu.
enum AnswerResult {
  benar('benar'),
  hampir('hampir'),
  salah('salah'),
  nyerah('nyerah');

  const AnswerResult(this.id);
  final String id;

  static AnswerResult fromId(String id) =>
      values.firstWhere((r) => r.id == id, orElse: () => salah);

  bool get isMiss => this == salah || this == nyerah;
}

/// Konteks sebuah jawaban, menentukan aturan status mana yang dipakai.
enum AnswerContext {
  hafalin('hafalin'),
  ulas('ulas'),
  todayReview('hari_ini_ulas'),
  todayNew('hari_ini_baru'),
  kilat('kilat'),
  artikel('artikel'),
  dengar('dengar'),
  bandel('bandel'),
  kalimat('kalimat'),
  bebas('bebas');

  const AnswerContext(this.id);
  final String id;

  static AnswerContext fromId(String id) =>
      values.firstWhere((c) => c.id == id, orElse: () => bebas);

  /// Ulas Ulang, termasuk bagian ulasan di Belajar Hari Ini.
  bool get isReview => this == ulas || this == todayReview;

  /// Konteks yang boleh menaikkan status ke Sudah Hafal.
  bool get canPromote =>
      this == hafalin || this == todayNew || this == bebas || this == bandel;
}

/// Progres hafalan satu kata.
class WordProgress {
  const WordProgress({
    this.memorized = false,
    this.level = 0,
    this.memorizedAt,
    this.lastReviewedAt,
    this.nextReviewAt,
  });

  final bool memorized;
  final int level;
  final DateTime? memorizedAt;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;

  WordProgress copyWith({
    bool? memorized,
    int? level,
    DateTime? Function()? memorizedAt,
    DateTime? Function()? lastReviewedAt,
    DateTime? Function()? nextReviewAt,
  }) => WordProgress(
    memorized: memorized ?? this.memorized,
    level: level ?? this.level,
    memorizedAt: memorizedAt != null ? memorizedAt() : this.memorizedAt,
    lastReviewedAt: lastReviewedAt != null
        ? lastReviewedAt()
        : this.lastReviewedAt,
    nextReviewAt: nextReviewAt != null ? nextReviewAt() : this.nextReviewAt,
  );

  @override
  bool operator ==(Object other) =>
      other is WordProgress &&
      other.memorized == memorized &&
      other.level == level &&
      other.memorizedAt == memorizedAt &&
      other.lastReviewedAt == lastReviewedAt &&
      other.nextReviewAt == nextReviewAt;

  @override
  int get hashCode =>
      Object.hash(memorized, level, memorizedAt, lastReviewedAt, nextReviewAt);

  @override
  String toString() =>
      'WordProgress(memorized: $memorized, level: $level, '
      'next: $nextReviewAt, last: $lastReviewedAt)';
}
