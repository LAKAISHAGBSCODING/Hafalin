import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/similar_words.dart';
import 'package:hafalin/domain/word_view.dart';

var _id = 0;
WordData w(String foreign, String indonesian) =>
    WordData(id: ++_id, foreign: foreign, indonesian: indonesian);

const finder = SimilarWords(german: true);

List<String> foreign(SimilarGroup g) => [for (final w in g.words) w.foreign];

void main() {
  test('Bunyi sama walau tulisannya beda', () {
    for (final (a, b) in const [
      ('Meer', 'mehr'),
      ('Stadt', 'statt'),
      ('seit', 'seid'),
      ('Wahl', 'Wal'),
      ('viel', 'fiel'),
      ('Rad', 'Rat'),
      ('Lied', 'Lid'),
      ('malen', 'mahlen'),
      ('wieder', 'wider'),
      ('Lerche', 'Lärche'),
      ('Häute', 'heute'),
      ('ist', 'isst'),
      ('lehren', 'leeren'),
    ]) {
      expect(germanSound(a), germanSound(b), reason: '$a / $b');
    }
    for (final (a, b) in const [
      ('Wal', 'Wall'),
      ('schon', 'schön'),
      ('Staat', 'Stadt'),
      ('Miete', 'Mitte'),
    ]) {
      expect(germanSound(a), isNot(germanSound(b)), reason: '$a / $b');
    }
  });

  test('Kelompok bunyi', () {
    final groups = finder.groups([
      w('die Wahl', 'pilihan'),
      w('der Wal', 'paus'),
      w('der Wall', 'tembok pertahanan'),
      w('das Meer', 'laut'),
      w('mehr', 'lebih banyak'),
      w('die Kirche', 'gereja'),
      w('die Kirsche', 'ceri'),
      w('schon', 'sudah'),
      w('schön', 'indah'),
      w('das Brot', 'roti'),
      w('das Leid', 'penderitaan'),
      w('das Lied', 'lagu'),
    ]);
    expect(groups.every((g) => g.kind == SimilarKind.sound), isTrue);
    expect(
      {for (final g in groups) foreign(g).join('|'): g.title},
      {
        'die Wahl|der Wal|der Wall': 'Bunyinya mirip',
        'das Meer|mehr': 'Bunyinya sama',
        'die Kirche|die Kirsche': 'Bunyinya mirip',
        'schon|schön': 'Bunyinya mirip',
        'das Leid|das Lied': 'Bunyinya mirip',
      },
    );
  });

  test('Yang tidak dianggap mirip', () {
    final groups = finder.groups([
      w('das Haus', 'rumah'),
      w('die Maus', 'tikus'),
      w('der Tag', 'hari'),
      w('die Tage', 'hari-hari'),
      w('der Lehrer', 'guru'),
      w('die Lehrerin', 'guru'),
      w('Guten Tag', 'selamat siang'),
      w('Guten Abend', 'selamat malam'),
    ]);
    expect(groups, isEmpty);
  });

  test('Awalan dari akar yang sama', () {
    final groups = finder.groups([
      w('bekommen', 'mendapat'),
      w('kommen', 'datang'),
      w('ankommen', 'tiba'),
      w('gehen', 'pergi'),
      w('sich anziehen', 'berpakaian'),
      w('umziehen', 'pindah rumah'),
      w('geben', 'memberi'),
    ]).where((g) => g.kind == SimilarKind.root).toList();
    expect([for (final g in groups) g.title], [
      'Dari kata kommen',
      'Dari kata ziehen',
    ]);
    expect(foreign(groups.first), ['kommen', 'bekommen', 'ankommen']);
  });

  test('Arti sama', () {
    final groups = finder.groups([
      w('sehen', 'melihat, menonton'),
      w('schauen', 'melihat'),
      w('das Auto', 'mobil'),
      w('der Wagen', 'mobil; gerobak'),
    ]);
    expect([for (final g in groups) g.title], [
      'Sama-sama berarti melihat',
      'Sama-sama berarti mobil',
    ]);
  });

  test('Bahasa lain dibandingkan tulisannya saja', () {
    final groups = const SimilarWords(german: false).groups([
      w('quite', 'cukup'),
      w('quiet', 'tenang'),
      w('desert', 'gurun'),
      w('dessert', 'pencuci mulut'),
      w('水', 'air'),
      w('木', 'pohon'),
    ]);
    expect(
      {for (final g in groups) foreign(g).join('|')},
      {'desert|dessert', 'quite|quiet'},
    );
    expect(groups.first.title, 'Tulisannya mirip');
  });

  test('Kata yang mirip untuk detail kata', () {
    final wal = w('der Wal', 'paus');
    final list = [
      wal,
      w('der Wall', 'tembok'),
      w('die Wahl', 'pilihan'),
      w('das Brot', 'roti'),
    ];
    expect([for (final x in finder.of(wal, list)) x.foreign], [
      'die Wahl',
      'der Wall',
    ]);
  });

  test('Soal: hanya satu jawaban benar, arti sama tidak ditanyakan', () {
    final groups = finder.groups([
      w('die Wahl', 'pilihan'),
      w('der Wal', 'paus'),
      w('kommen', 'datang'),
      w('ankommen', 'tiba, datang'),
      w('bekommen', 'mendapat'),
      w('sehen', 'melihat'),
      w('schauen', 'melihat'),
    ]);
    for (var seed = 0; seed < 20; seed++) {
      final quiz = finder.quiz(groups, 'Jerman', Random(seed));
      expect(quiz.length, 5);
      for (final q in quiz) {
        expect(q.answer, q.sentence);
        expect(q.options.toSet().length, q.options.length);
        expect(q.question, isNot('melihat'));
        if (q.question == 'datang') {
          expect(q.options, isNot(contains('ankommen')));
        }
      }
    }
    expect(finder.quiz(const [], 'Jerman', Random(1)), isEmpty);
  });

  test('Ribuan kata tetap cepat', () {
    final rng = Random(3);
    const letters = 'aeioubdfghklmnrst';
    final words = [
      for (var i = 0; i < 3000; i++)
        w([
          for (var k = 0; k < 4 + rng.nextInt(5); k++)
            letters[rng.nextInt(letters.length)],
        ].join(), 'arti $i'),
    ];
    final watch = Stopwatch()..start();
    finder.groups(words);
    expect(watch.elapsedMilliseconds, lessThan(5000));
  });
}
