/// Alat bantu teks untuk penilaian jawaban dan impor.
library;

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

/// Memecah isian dengan beberapa jawaban yang dipisah titik koma.
List<String> splitAlternatives(String field) => field
    .split(';')
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();

/// Artikel der/die/das dan kata bendanya, atau null kalau tidak diawali
/// artikel.
({String article, String noun})? splitArticle(String text) {
  final m = _article.firstMatch(text.trim());
  if (m == null) return null;
  return (article: m.group(1)!.toLowerCase(), noun: m.group(2)!.trim());
}

/// Artikel dikenali dari jawaban pertama yang diawali der, die, atau das.
({String article, String noun})? articleOfField(String foreignField) {
  final alts = splitAlternatives(foreignField);
  if (alts.isEmpty) return null;
  return splitArticle(alts.first);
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
