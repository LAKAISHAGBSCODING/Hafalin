import 'dart:math';

import 'quiz.dart';
import 'text_utils.dart';
import 'word_view.dart';

/// Kenapa beberapa kata mudah tertukar.
enum SimilarKind {
  sound('Bunyi'),
  root('Awalan'),
  meaning('Arti');

  const SimilarKind(this.label);
  final String label;
}

/// Beberapa kata yang mirip, dengan alasannya.
class SimilarGroup {
  const SimilarGroup(this.kind, this.words, this.title);
  final SimilarKind kind;
  final List<WordData> words;
  final String title;
}

/// Mencari kata yang mirip dari kata yang sudah ada. Tidak ada yang disimpan.
///
/// Aturan bunyi dan awalan hanya untuk bahasa Jerman. Bahasa lain hanya
/// dibandingkan tulisannya.
class SimilarWords {
  const SimilarWords({required this.german});
  final bool german;

  /// Paling banyak kata dalam satu kelompok bunyi.
  static const maxSound = 4;

  static const _prefixes = [
    'zurück', 'zusammen', 'weiter', 'wieder', 'herunter', 'hinunter', //
    'heraus', 'hinaus', 'herein', 'hinein', 'vorbei', 'kennen', 'unter',
    'durch', 'statt', 'über', 'nach', 'fest', 'fort', 'teil', 'miss', 'ent',
    'emp', 'ver', 'zer', 'auf', 'aus', 'bei', 'ein', 'mit', 'vor', 'los',
    'weg', 'her', 'hin', 'um', 'an', 'ab', 'zu', 'be', 'ge', 'er',
  ];

  List<SimilarGroup> groups(Iterable<WordData> words) {
    final all = [for (final w in words) _Entry(w, german)];
    return [..._sounds(all), ..._roots(all), ..._meanings(all)];
  }

  /// Kata yang mudah tertukar dengan [target], yang paling mirip dulu.
  List<WordData> of(WordData target, Iterable<WordData> words) {
    final t = _Entry(target, german);
    final root = _root(t.text);
    final sound = <(double, WordData)>[];
    final other = <WordData>[];
    for (final w in words) {
      if (w.id == target.id) continue;
      final e = _Entry(w, german);
      final d = _distance(t, e);
      if (d != null) {
        sound.add((d, w));
      } else if ((root != null && _root(e.text) == root) || _synonym(t, e)) {
        other.add(w);
      }
    }
    sound.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final s in sound) s.$2, ...other];
  }

  /// Soal memilih kata yang tepat di antara kata yang mirip. Kata yang
  /// artinya sama tidak dijadikan soal, karena jawabannya bisa lebih dari
  /// satu.
  List<QuizItem> quiz(
    Iterable<SimilarGroup> groups,
    String languageName,
    Random rng, {
    int max = 10,
  }) {
    final usable = [
      for (final g in groups)
        if (g.kind != SimilarKind.meaning) g,
    ];
    final fillers = [for (final g in usable) ...g.words];
    final out = <QuizItem>[];
    final asked = <int>{};
    for (final g in usable..shuffle(rng)) {
      for (final w in [...g.words]..shuffle(rng)) {
        if (out.length == max) return out..shuffle(rng);
        if (asked.contains(w.id)) continue;
        final meanings = _meaningsOf(w);
        final seen = {normalizeAnswer(_first(w))};
        bool fits(WordData o) =>
            _meaningsOf(o).intersection(meanings).isEmpty &&
            seen.add(normalizeAnswer(_first(o)));
        final rivals = [
          for (final o in [...g.words]..shuffle(rng))
            if (o.id != w.id && fits(o)) o,
        ].take(3).toList();
        if (rivals.isEmpty) continue;
        asked.add(w.id);
        final options = [_first(w), for (final o in rivals) _first(o)];
        for (final o in [...fillers]..shuffle(rng)) {
          if (options.length >= 4) break;
          if (fits(o)) options.add(_first(o));
        }
        options.shuffle(rng);
        out.add(
          QuizItem(
            source: g.title,
            instruction: 'Mana bahasa ${languageName}nya?',
            question: w.indonesian,
            questionForeign: false,
            options: options,
            correct: options.indexOf(_first(w)),
            sentence: _first(w),
            meaning: w.indonesian,
            reason:
                'Jangan tertukar dengan '
                '${[for (final o in rivals) '**${_first(o)}** (${o.indonesian})'].join(', ')}.',
          ),
        );
      }
    }
    return out..shuffle(rng);
  }

  // ------------------------------------------------------------------ Bunyi

  List<SimilarGroup> _sounds(List<_Entry> all) {
    // Bunyi awalnya harus sama, jadi cukup dibandingkan per huruf awal.
    final byFirst = <String, List<_Entry>>{};
    for (final e in all) {
      if (e.loose.isNotEmpty) byFirst.putIfAbsent(e.loose[0], () => []).add(e);
    }
    final out = <(double, SimilarGroup)>[];
    for (final list in byFirst.values) {
      final covered = <(int, int)>{};
      for (var i = 0; i < list.length; i++) {
        for (var j = i + 1; j < list.length; j++) {
          if (covered.contains((i, j))) continue;
          final d = _distance(list[i], list[j]);
          if (d == null) continue;
          final at = [i, j];
          var total = d;
          for (var k = j + 1; k < list.length && at.length < maxSound; k++) {
            final ds = [for (final m in at) _distance(list[m], list[k])];
            if (ds.contains(null)) continue;
            at.add(k);
            total += ds.fold<double>(0, (s, x) => s + x!);
          }
          for (final a in at) {
            for (final b in at) {
              if (a < b) covered.add((a, b));
            }
          }
          final members = [for (final m in at) list[m]];
          out.add((
            total / at.length,
            SimilarGroup(SimilarKind.sound, [
              for (final m in members) m.word,
            ], _soundTitle(members)),
          ));
        }
      }
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final g in out) g.$2];
  }

  String _soundTitle(List<_Entry> m) {
    if (!german) return 'Tulisannya mirip';
    if (m.every((e) => e.text == m.first.text)) return 'Tulisannya sama';
    return m.every((e) => e.sound == m.first.sound)
        ? 'Bunyinya sama'
        : 'Bunyinya mirip';
  }

  static final _ending = RegExp(r'^(e|er|es|em|s|in|innen)$');

  /// Bentuk lain dari kata yang sama, seperti Tag dan Tage.
  static bool _inflected(String a, String b) {
    final (s, l) = a.length < b.length ? (a, b) : (b, a);
    return l.startsWith(s) && _ending.hasMatch(l.substring(s.length));
  }

  /// Seberapa jauh bunyinya. Null kalau tidak mirip.
  double? _distance(_Entry a, _Entry b) {
    final x = a.loose, y = b.loose;
    if (x.isEmpty || y.isEmpty || x[0] != y[0]) return null;
    if ((x.length - y.length).abs() > 1) return null;
    if (a.answer == b.answer || _inflected(a.text, b.text)) return null;
    if (a.meanings.intersection(b.meanings).isNotEmpty) return null;
    if (a.sound == b.sound) return 0;
    if (x == y) return 0.25;
    final d = _edits(x, y);
    final limit = max(x.length, y.length) <= 3 ? 0.5 : 1.0;
    return d <= limit ? d : null;
  }

  /// Huruf yang sering terdengar atau terlihat sama.
  static const _near = {
    'aä', 'oö', 'uü', 'eä', 'ae', 'eö', 'iü', 'mn', 'bp', 'dt', 'gk', //
    'sz', 'fw',
    // ei dan ie: Leid dan Lied.
    '1i',
  };

  static double _swap(String a, String b) => a == b
      ? 0
      : _near.contains('$a$b') || _near.contains('$b$a')
      ? 0.5
      : 1;

  static double _edits(String a, String b) {
    var before = const <double>[];
    var prev = [for (var j = 0; j <= b.length; j++) j.toDouble()];
    for (var i = 1; i <= a.length; i++) {
      final row = [i.toDouble()];
      for (var j = 1; j <= b.length; j++) {
        // Akhiran -n yang hilang nyaris tidak terdengar bedanya.
        final drop = i == a.length && a[i - 1] == 'n' ? 0.5 : 1.0;
        final add = j == b.length && b[j - 1] == 'n' ? 0.5 : 1.0;
        row.add(
          [
            prev[j] + drop,
            row[j - 1] + add,
            prev[j - 1] + _swap(a[i - 1], b[j - 1]),
            // Dua huruf bertukar tempat: quite dan quiet.
            if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1])
              before[j - 2] + 1,
          ].reduce(min),
        );
      }
      before = prev;
      prev = row;
    }
    return prev.last;
  }

  // ----------------------------------------------------------------- Awalan

  static final _verb = RegExp(r'^[a-zäöüß]{4,}n$');

  /// Kata kerja tanpa awalannya: ankommen menjadi kommen. Kata kerja tanpa
  /// awalan adalah akarnya sendiri. Null kalau bukan kata kerja.
  String? _root(String text) {
    if (!german || !_verb.hasMatch(text)) return null;
    for (final p in _prefixes) {
      final rest = text.length > p.length ? text.substring(p.length) : '';
      if (text.startsWith(p) &&
          (rest == 'tun' || _verb.hasMatch(rest)) &&
          rest.contains(RegExp('[aeiouäöü].*e?n'))) {
        return rest;
      }
    }
    return text;
  }

  List<SimilarGroup> _roots(List<_Entry> all) {
    final by = <String, List<_Entry>>{};
    for (final e in all) {
      if (e.noun) continue;
      final r = _root(e.text);
      if (r == null) continue;
      final list = by.putIfAbsent(r, () => []);
      if (!list.any((o) => o.answer == e.answer)) list.add(e);
    }
    final out = [
      for (final MapEntry(:key, :value) in by.entries)
        if (value.length > 1)
          SimilarGroup(SimilarKind.root, [
            for (final e in value..sort(_shortFirst)) e.word,
          ], 'Dari kata $key'),
    ];
    return out..sort((a, b) => b.words.length.compareTo(a.words.length));
  }

  static int _shortFirst(_Entry a, _Entry b) =>
      a.text.length.compareTo(b.text.length);

  // ------------------------------------------------------------------- Arti

  bool _synonym(_Entry a, _Entry b) =>
      a.answer != b.answer &&
      !_inflected(a.text, b.text) &&
      a.meanings.intersection(b.meanings).isNotEmpty;

  List<SimilarGroup> _meanings(List<_Entry> all) {
    final by = <String, List<_Entry>>{};
    for (final e in all) {
      for (final m in e.meanings) {
        final list = by.putIfAbsent(m, () => []);
        if (list.every((o) => _synonym(o, e))) list.add(e);
      }
    }
    final seen = <String>{};
    return [
      for (final MapEntry(:key, :value) in by.entries)
        if (value.length > 1 &&
            seen.add(([for (final e in value) e.word.id]..sort()).join(',')))
          SimilarGroup(SimilarKind.meaning, [
            for (final e in value) e.word,
          ], 'Sama-sama berarti $key'),
    ];
  }

  static String _first(WordData w) {
    final alts = splitAlternatives(w.foreign);
    return alts.isEmpty ? w.foreign : alts.first;
  }

  static Set<String> _meaningsOf(WordData w) => {
    for (final alt in splitAlternatives(w.indonesian))
      for (final part in withoutParens(alt).split(','))
        if (normalizeAnswer(part).isNotEmpty) normalizeAnswer(part),
  };
}

/// Satu kata beserta bentuk yang dibandingkan.
class _Entry {
  factory _Entry(WordData w, bool german) {
    final first = withoutParens(SimilarWords._first(w));
    final article = german ? splitArticle(first) : null;
    final answer = normalizeAnswer(first);
    var text = article == null ? answer : normalizeAnswer(article.noun);
    if (german && text.startsWith('sich ')) text = text.substring(5);
    // Ungkapan beberapa kata tidak dibandingkan bunyinya.
    final single = !text.contains(' ');
    final sound = !single
        ? ''
        : german
        ? germanSound(text)
        : text;
    return _Entry._(
      w,
      answer,
      text,
      article != null,
      sound,
      german ? _shorten(sound) : sound,
      SimilarWords._meaningsOf(w),
    );
  }

  const _Entry._(
    this.word,
    this.answer,
    this.text,
    this.noun,
    this.sound,
    this.loose,
    this.meanings,
  );

  final WordData word;

  /// Jawaban lengkap dengan artikelnya.
  final String answer;

  /// Tanpa artikel dan sich.
  final String text;
  final bool noun;
  final String sound;

  /// Bunyi tanpa membedakan vokal panjang dan pendek.
  final String loose;
  final Set<String> meanings;

  static String _shorten(String s) {
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final at = _long.indexOf(s[i]);
      out.write(at < 0 ? s[i] : _short[at]);
    }
    return '$out';
  }
}

const _short = 'aeiouäöü';
const _long = 'āēīōūǟȫǖ';
final _lengthenH = RegExp('([aeiouäöü])h');
final _single = RegExp('([aeiouäöü])([^aeiouäöüāēīōūǟȫǖ123])'
    r'(?=[aeiouäöüāēīōūǟȫǖ123]|$)');
final _double = RegExp(r'(.)\1');

String _toLong(String v) => _long[_short.indexOf(v)];

/// Perkiraan bunyi kata Jerman, cukup untuk tahu dua kata yang terdengar
/// sama: Meer dan mehr, Stadt dan statt, seit dan seid.
String germanSound(String word) {
  var s = word.toLowerCase();
  for (final (from, to) in const [
    ('sch', 'š'), ('chs', 'x'), ('cks', 'x'), ('ch', 'ç'), ('ck', 'kk'), //
    ('tz', 'zz'), ('ph', 'f'), ('th', 't'), ('qu', 'kw'), ('dt', 'tt'),
    ('ß', 's'), ('v', 'f'), ('c', 'k'), ('ieh', 'ī'), ('ie', 'ī'),
    ('ai', '1'), ('ei', '1'), ('ey', '1'), ('au', '2'), ('äu', '3'),
    ('eu', '3'), ('y', 'ü'), ('aa', 'ā'), ('ee', 'ē'), ('oo', 'ō'),
    ('1h', '1'), ('2h', '2'),
  ]) {
    s = s.replaceAll(from, to);
  }
  // Konsonan di akhir kata: Rad terdengar seperti Rat.
  if (s.isNotEmpty && !s.endsWith('ng')) {
    final at = 'bdg'.indexOf(s[s.length - 1]);
    if (at >= 0) s = '${s.substring(0, s.length - 1)}${'ptk'[at]}';
  }
  s = s.replaceAllMapped(_lengthenH, (m) => _toLong(m[1]!));
  s = s.replaceAllMapped(_single, (m) => '${_toLong(m[1]!)}${m[2]}');
  // Vokal pendek ä sama dengan e.
  s = s.replaceAll('ä', 'e');
  return s.replaceAllMapped(_double, (m) => m[1]!);
}
