final _spaces = RegExp(r'\s+');

/// Nama kategori yang rapi: tanpa spasi berlebih.
String cleanCategory(String s) => s.trim().replaceAll(_spaces, ' ');

/// Kunci kategori: "Hewan" dan "hewan " adalah kategori yang sama.
String categoryKey(String s) => cleanCategory(s).toLowerCase();

/// Nama yang tampil untuk kata tanpa kategori.
const noCategoryLabel = 'Tanpa kategori';

class CategoryGroup<T> {
  const CategoryGroup(this.key, this.name, this.items);
  final String key;

  /// Kosong untuk kata tanpa kategori.
  final String name;
  final List<T> items;

  String get label => name.isEmpty ? noCategoryLabel : name;
}

/// Kelompokkan [items] per kategori. Urutan kategori mengikuti kemunculan
/// pertamanya, dan kata tanpa kategori selalu di akhir.
List<CategoryGroup<T>> groupByCategory<T>(
  Iterable<T> items,
  String Function(T) categoryOf,
) {
  final groups = <String, CategoryGroup<T>>{};
  for (final item in items) {
    final name = cleanCategory(categoryOf(item));
    final key = categoryKey(name);
    groups.putIfAbsent(key, () => CategoryGroup(key, name, [])).items.add(item);
  }
  final none = groups.remove('');
  return [...groups.values, ?none];
}
