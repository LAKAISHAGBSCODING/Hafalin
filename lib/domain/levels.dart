import 'categories.dart';

/// Level belajar dan artinya. Dipakai di grammar dan percakapan.
const levels = {
  'A1': 'Pemula',
  'A2': 'Dasar',
  'B1': 'Menengah',
  'B2': 'Menengah atas',
  'C1': 'Mahir',
};

String levelLabel(String level) =>
    levels[level] == null ? level : '$level · ${levels[level]}';

final _code = RegExp(r'\b[ABC][12]\b');

/// "a1", "A1 (pemula)", dan "pemula" dibaca sebagai A1. Level lain, misalnya
/// "N5", disimpan apa adanya.
String cleanLevel(String text) {
  final t = cleanCategory(text);
  final code = _code.firstMatch(t.toUpperCase())?.group(0);
  if (code != null) return code;
  for (final e in levels.entries) {
    if (e.value.toLowerCase() == t.toLowerCase()) return e.key;
  }
  return t;
}
