/// Tahap belajar: kata dalam satu pembelajaran dibagi per [size] kata
/// sesuai urutan di file. Tahap berikutnya terbuka setelah semua kata di
/// tahap sebelumnya hafal. Tidak ada batas harian.
class Stage {
  const Stage({
    required this.number,
    required this.wordIds,
    required this.unlearnedIds,
  });

  /// Mulai dari 1.
  final int number;
  final List<int> wordIds;

  /// Kata yang belum hafal, dalam urutan file.
  final List<int> unlearnedIds;

  int get total => wordIds.length;
  int get memorized => total - unlearnedIds.length;
  bool get done => unlearnedIds.isEmpty;
  double get progress => total == 0 ? 0 : memorized / total;
}

enum StageState { done, current, locked }

class StagePlan {
  const StagePlan(this.stages, {this.unlocked = 1});
  final List<Stage> stages;

  /// Jumlah tahap yang sudah pernah terbuka.
  final int unlocked;

  /// Tahap pertama yang belum selesai; null kalau semua selesai.
  Stage? get current {
    for (final s in stages) {
      if (!s.done) return s;
    }
    return null;
  }

  StageState stateOf(Stage s) {
    if (s.done) return StageState.done;
    return identical(s, current) || s.number <= unlocked
        ? StageState.current
        : StageState.locked;
  }

  bool get allDone => stages.isNotEmpty && current == null;

  /// [words]: (id, urutan file, sudah hafal). [lapsed] adalah kata yang pernah
  /// hafal lalu kembali ke Belum Hafal: tahapnya perlu dilengkapi lagi, tapi
  /// tahap sesudahnya tidak ikut terkunci.
  static StagePlan build(
    List<(int, int, bool)> words,
    int size, {
    Set<int> lapsed = const {},
  }) {
    final n = size < 1 ? 1 : size;
    final sorted = [...words]
      ..sort((a, b) {
        final c = a.$2.compareTo(b.$2);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    final stages = <Stage>[];
    for (var i = 0; i < sorted.length; i += n) {
      final chunk = sorted.sublist(
        i,
        i + n > sorted.length ? sorted.length : i + n,
      );
      stages.add(
        Stage(
          number: stages.length + 1,
          wordIds: [for (final w in chunk) w.$1],
          unlearnedIds: [
            for (final w in chunk)
              if (!w.$3) w.$1,
          ],
        ),
      );
    }
    var unlocked = 1;
    for (final s in stages) {
      if (!s.unlearnedIds.every(lapsed.contains)) break;
      unlocked = s.number + 1;
    }
    return StagePlan(stages, unlocked: unlocked);
  }
}
