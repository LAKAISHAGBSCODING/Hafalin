import 'categories.dart';

/// Satu bagian belajar: seluruh kata sebuah kategori, atau potongannya kalau
/// kategorinya besar.
class Stage {
  const Stage({
    required this.category,
    required this.number,
    required this.title,
    required this.wordIds,
    required this.unlearnedIds,
  });

  /// Kunci kategori (lihat [categoryKey]). Kosong untuk tanpa kategori.
  final String category;

  /// Nomor bagian di dalam kategorinya, mulai dari 1.
  final int number;

  /// Misalnya "Hewan" atau "Hewan · Bagian 2".
  final String title;
  final List<int> wordIds;

  /// Kata yang belum hafal, dalam urutan file.
  final List<int> unlearnedIds;

  int get total => wordIds.length;
  int get memorized => total - unlearnedIds.length;
  bool get done => unlearnedIds.isEmpty;
  double get progress => total == 0 ? 0 : memorized / total;
}

enum StageState { done, current, locked }

/// Satu kategori beserta bagian-bagiannya.
class StageCategory {
  const StageCategory({
    required this.key,
    required this.name,
    required this.stages,
    required this.unlocked,
  });

  final String key;

  /// Nama yang tampil.
  final String name;
  final List<Stage> stages;

  /// Jumlah bagian yang sudah pernah terbuka.
  final int unlocked;

  int get total => stages.fold(0, (n, s) => n + s.total);
  int get memorized => stages.fold(0, (n, s) => n + s.memorized);
  bool get done => current == null;
  double get progress => total == 0 ? 0 : memorized / total;

  /// Bagian pertama yang belum selesai; null kalau semua selesai.
  Stage? get current => stages.where((s) => !s.done).firstOrNull;
}

/// Kata satu pembelajaran dibagi per kategori. Semua kategori terbuka dan
/// boleh dipelajari dalam urutan apa pun. Kategori besar dibagi menjadi
/// beberapa bagian yang terbuka berurutan. Tidak ada batas harian.
class StagePlan {
  const StagePlan(this.categories, {this.focus, this.categorized = false});
  final List<StageCategory> categories;

  /// Kunci kategori yang terakhir dipelajari.
  final String? focus;

  /// True kalau ada kata yang punya kategori.
  final bool categorized;

  List<Stage> get stages => [for (final c in categories) ...c.stages];

  StageCategory categoryOf(Stage s) =>
      categories.firstWhere((c) => c.key == s.category);

  Stage? find(String category, int number) => stages
      .where((s) => s.category == category && s.number == number)
      .firstOrNull;

  /// Bagian yang sedang berjalan: dari kategori yang terakhir dipelajari,
  /// atau kategori sesudahnya yang belum selesai. Null kalau semua selesai.
  Stage? get current {
    final at = categories.indexWhere((c) => c.key == focus);
    final start = at < 0 ? 0 : at;
    for (var i = 0; i < categories.length; i++) {
      final s = categories[(start + i) % categories.length].current;
      if (s != null) return s;
    }
    return null;
  }

  StageState stateOf(Stage s) {
    if (s.done) return StageState.done;
    final c = categoryOf(s);
    return s.number == c.current?.number || s.number <= c.unlocked
        ? StageState.current
        : StageState.locked;
  }

  bool get allDone => categories.isNotEmpty && current == null;

  /// [words]: (id, urutan file, sudah hafal). [categories]: nama kategori per
  /// id kata. [lapsed] adalah kata yang pernah hafal lalu kembali ke Belum
  /// Hafal: bagiannya perlu dilengkapi lagi, tapi bagian sesudahnya tidak
  /// ikut terkunci.
  static StagePlan build(
    List<(int, int, bool)> words,
    int size, {
    Set<int> lapsed = const {},
    Map<int, String> categories = const {},
    String? focus,
  }) {
    final n = size < 1 ? 1 : size;
    final sorted = [...words]
      ..sort((a, b) {
        final c = a.$2.compareTo(b.$2);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    final groups = groupByCategory(sorted, (w) => categories[w.$1] ?? '');
    final categorized = groups.any((g) => g.key.isNotEmpty);
    return StagePlan(
      [
        for (final g in groups)
          _category(g, n, lapsed, categorized ? g.label : 'Semua kata'),
      ],
      focus: focus,
      categorized: categorized,
    );
  }

  static StageCategory _category(
    CategoryGroup<(int, int, bool)> group,
    int size,
    Set<int> lapsed,
    String name,
  ) {
    final items = group.items;
    var parts = (items.length / size).ceil();
    // Sisa yang sangat sedikit ikut bagian terakhir, jadi 21 kata tidak
    // menjadi 20 + 1.
    final rest = items.length % size;
    if (parts > 1 && rest > 0 && rest < size / 4) parts--;
    final stages = <Stage>[];
    for (var p = 0; p < parts; p++) {
      final chunk = items.sublist(
        p * size,
        p == parts - 1 ? items.length : (p + 1) * size,
      );
      stages.add(
        Stage(
          category: group.key,
          number: p + 1,
          title: parts == 1 ? name : '$name · Bagian ${p + 1}',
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
    return StageCategory(
      key: group.key,
      name: name,
      stages: stages,
      unlocked: unlocked,
    );
  }
}
