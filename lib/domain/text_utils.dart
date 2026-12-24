/// Alat bantu teks untuk penilaian jawaban dan impor.
library;

import 'package:characters/characters.dart';

final _spaces = RegExp(r'\s+');
final _trailingPunct = RegExp(r'''[\s.,!?;:…。、！？؟،"'»«)\]]+$''');
final _article = RegExp(r'^(der|die|das)\s+(.+)$', caseSensitive: false);

/// Aturan 8.1: abaikan huruf besar/kecil, spasi berlebih, dan tanda baca di
/// akhir.
String normalizeAnswer(String input) {
  var t = input.toLowerCase().replaceAll(_spaces, ' ').trim();
  t = t.replaceAll(_trailingPunct, '');
  return t.trim();
}

/// Aturan 8.3: untuk bahasa Jerman, ae/oe/ue/ss diterima sebagai ä/ö/ü/ß.
/// Dua teks dianggap sama kalau bentuk lipatannya sama.
String foldGerman(String normalized) => normalized
    .replaceAll('ä', 'ae')
    .replaceAll('ö', 'oe')
    .replaceAll('ü', 'ue')
    .replaceAll('ß', 'ss');

final _bareArticle = RegExp(r'^(der|die|das)$', caseSensitive: false);
final _parenthesized = RegExp(r'\s*[(（][^()（）]*[)）]');
final _parenMarks = RegExp(r'[()（）]');

/// Memecah isian dengan beberapa jawaban yang dipisah titik koma atau garis
/// miring. Pemisah di dalam tanda kurung tidak dihitung, dan
/// "der/die Angestellte" dibaca sebagai "der Angestellte; die Angestellte".
List<String> splitAlternatives(String field) {
  final parts = <String>[];
  var depth = 0;
  var start = 0;
  for (var i = 0; i < field.length; i++) {
    final ch = field[i];
    if (ch == '(' || ch == '（') {
      depth++;
    } else if (ch == ')' || ch == '）') {
      if (depth > 0) depth--;
    } else if (depth == 0 && ';/；／'.contains(ch)) {
      parts.add(field.substring(start, i));
      start = i + 1;
    }
  }
  parts.add(field.substring(start));

  final out = [
    for (final p in parts)
      if (p.trim().isNotEmpty) p.trim(),
  ];
  // Artikel yang berdiri sendiri memakai kata benda dari bagian sesudahnya.
  for (var i = out.length - 2; i >= 0; i--) {
    if (!_bareArticle.hasMatch(out[i])) continue;
    final next = splitArticle(out[i + 1]);
    if (next != null) out[i] = '${out[i]} ${next.noun}';
  }
  return out;
}

/// Teks tanpa isi tanda kurung. Kalau seluruhnya di dalam kurung, teks asli
/// dikembalikan.
String withoutParens(String text) {
  final t = text
      .replaceAll(_parenthesized, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return t.isEmpty ? text.trim() : t;
}

/// Semua ketikan yang diterima untuk sebuah isian. Isi tanda kurung tidak
/// wajib: "ini (yang ini)" menerima "ini (yang ini)", "ini", dan
/// "ini yang ini".
List<String> acceptedForms(String field) {
  final out = <String>{};
  for (final alt in splitAlternatives(field)) {
    out.add(alt);
    if (!alt.contains(_parenMarks)) continue;
    out.add(withoutParens(alt));
    out.add(alt.replaceAll(_parenMarks, ''));
  }
  return out.toList();
}

/// Teks untuk dibacakan: tanpa isi kurung, dan pemisah jawaban jadi jeda.
String speakableText(String text) =>
    withoutParens(text).replaceAll(RegExp(r'\s*[;/；／]\s*'), ', ');

/// Artikel der/die/das dan kata bendanya, atau null kalau tidak diawali
/// artikel.
({String article, String noun})? splitArticle(String text) {
  final m = _article.firstMatch(text.trim());
  if (m == null) return null;
  return (article: m.group(1)!.toLowerCase(), noun: m.group(2)!.trim());
}

/// Artikel dikenali dari jawaban pertama yang diawali der, die, atau das.
/// Null kalau kata benda yang sama boleh memakai artikel lain
/// (der/die Angestellte), karena tidak ada satu artikel yang benar.
({String article, String noun})? articleOfField(String foreignField) {
  final alts = splitAlternatives(foreignField);
  if (alts.isEmpty) return null;
  final first = splitArticle(alts.first);
  if (first == null) return null;
  for (final alt in alts.skip(1)) {
    final other = splitArticle(alt);
    if (other != null &&
        other.article != first.article &&
        normalizeAnswer(other.noun) == normalizeAnswer(first.noun)) {
      return null;
    }
  }
  return first;
}

/// Benar kalau kedua teks berbeda tepat satu huruf (ganti, tambah, atau
/// hapus satu huruf).
bool isOneEditApart(String a, String b) {
  if (a == b) return false;
  final la = a.length, lb = b.length;
  if ((la - lb).abs() > 1) return false;
  if (la == lb) {
    var diff = 0;
    for (var i = 0; i < la; i++) {
      if (a.codeUnitAt(i) != b.codeUnitAt(i) && ++diff > 1) return false;
    }
    return diff == 1;
  }
  final s = la < lb ? a : b;
  final l = la < lb ? b : a;
  var i = 0, j = 0;
  var skipped = false;
  while (i < s.length && j < l.length) {
    if (s.codeUnitAt(i) == l.codeUnitAt(j)) {
      i++;
      j++;
    } else {
      if (skipped) return false;
      skipped = true;
      j++;
    }
  }
  return true;
}

/// Jumlah huruf (tanpa spasi).
int letterCount(String s) => s.replaceAll(' ', '').runes.length;

final _letter = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Jumlah langkah Bantuan huruf untuk [text]. Huruf terakhir tidak pernah
/// dibuka, kecuali katanya hanya satu huruf.
int maxRevealSteps(String text) {
  final body = splitArticle(text)?.noun ?? text;
  final n = body.characters.where(_letter.hasMatch).length;
  return n <= 1 ? n : n - 1;
}

/// Buka [steps] huruf pertama, sisanya titik. Artikel der/die/das langsung
/// dibuka: "der Hund" dengan 1 langkah menjadi "der H•••".
String revealLetters(String text, int steps) {
  final parts = splitArticle(text);
  var left = steps;
  final body = StringBuffer();
  for (final ch in (parts?.noun ?? text).characters) {
    if (!_letter.hasMatch(ch)) {
      body.write(ch);
    } else {
      body.write(left > 0 ? ch : '•');
      left--;
    }
  }
  return parts == null ? '$body' : '${parts.article} $body';
}
