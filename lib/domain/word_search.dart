import 'text_utils.dart';

// Huruf beraksen dianggap sama dengan huruf dasarnya: "tur" menemukan "Tür".
const _plain = {
  'àáâãäåāăą': 'a',
  'çćĉċč': 'c',
  'ďđ': 'd',
  'èéêëēĕėęě': 'e',
  'ğĝġģ': 'g',
  'ìíîïīĭįı': 'i',
  'ñńņň': 'n',
  'òóôõöøōŏő': 'o',
  'ŕŗř': 'r',
  'śŝşšș': 's',
  'ťţț': 't',
  'ùúûüūŭůűų': 'u',
  'ýÿ': 'y',
  'źżž': 'z',
  'ł': 'l',
};

final _map = {
  for (final e in _plain.entries)
    for (final ch in e.key.split('')) ch: e.value,
};

String searchKey(String text) {
  final n = normalizeAnswer(text);
  final out = StringBuffer();
  for (final ch in n.split('')) {
    out.write(ch == 'ß' ? 'ss' : _map[ch] ?? ch);
  }
  return '$out';
}

/// Seberapa cocok: 0 sama persis, 1 awalan, 2 awalan salah satu kata, 3 ada
/// di tengah, null tidak cocok. Artikel der/die/das tidak ikut dihitung.
int? searchRank(String query, Iterable<String> fields) {
  final q = searchKey(query);
  if (q.isEmpty) return null;
  int? best;
  for (final field in fields) {
    for (final alt in splitAlternatives(field)) {
      final whole = searchKey(alt);
      final noun = searchKey(splitArticle(alt)?.noun ?? alt);
      final rank = whole == q || noun == q
          ? 0
          : whole.startsWith(q) || noun.startsWith(q)
          ? 1
          : whole.contains(' $q')
          ? 2
          : whole.contains(q)
          ? 3
          : null;
      if (rank != null && (best == null || rank < best)) best = rank;
    }
  }
  return best;
}
