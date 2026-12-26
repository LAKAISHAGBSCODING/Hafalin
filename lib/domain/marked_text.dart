/// Teks dengan bagian `**penting**`, dipakai di grammar dan percakapan.
library;

final _bold = RegExp(r'\*\*(.+?)\*\*');

/// Potongan teks beserta tanda tebalnya. `**den**` tampil tebal.
List<(String, bool)> boldParts(String text) {
  final out = <(String, bool)>[];
  var at = 0;
  for (final m in _bold.allMatches(text)) {
    if (m.start > at) out.add((text.substring(at, m.start), false));
    out.add((m.group(1)!, true));
    at = m.end;
  }
  if (at < text.length) out.add((text.substring(at), false));
  return out;
}

/// Teks tanpa tanda tebal, untuk suara, pencarian, dan daftar.
String plainText(String text) =>
    text.replaceAllMapped(_bold, (m) => m.group(1)!);

final _bullet = RegExp(r'^\s*[-*•]\s+');

/// Baris penjelasan. Yang diawali "- " adalah butir daftar.
List<({String text, bool bullet})> explanationLines(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty)
      (
        text: line.replaceFirst(_bullet, '').trim(),
        bullet: _bullet.hasMatch(line),
      ),
];
