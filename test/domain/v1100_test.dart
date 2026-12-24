import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/match_round.dart';
import 'package:hafalin/domain/sentence_order.dart';
import 'package:hafalin/domain/text_utils.dart';
import 'package:hafalin/domain/word_search.dart';
import 'package:hafalin/domain/word_view.dart';

WordData w(int id, String indo, String foreign, [String example = '']) =>
    WordData(id: id, indonesian: indo, foreign: foreign, example: example);

void main() {
  group('Bantuan bertahap', () {
    test('satu huruf setiap langkah, sisanya titik', () {
      expect(revealLetters('Haus', 1), 'H•••');
      expect(revealLetters('Haus', 3), 'Hau•');
      expect(revealLetters('guten Tag', 2), 'gu••• •••');
    });

    test('artikel langsung dibuka', () {
      expect(revealLetters('der Hund', 1), 'der H•••');
    });

    test('huruf terakhir tidak pernah dibuka', () {
      expect(maxRevealSteps('der Hund'), 3);
      expect(revealLetters('der Hund', maxRevealSteps('der Hund')), 'der Hun•');
      expect(maxRevealSteps('水'), 1);
      expect(maxRevealSteps('café'), 3);
    });
  });

  group('Cocokkan', () {
    test('semua kata terpakai, tidak ada arti kembar dalam satu ronde', () {
      final words = [
        for (var i = 0; i < 12; i++) w(i, 'arti $i', 'kata $i'),
        w(20, 'rumah', 'das Haus'),
        w(21, 'rumah; gedung', 'das Gebäude'),
      ];
      for (var seed = 0; seed < 30; seed++) {
        final rounds = buildMatchRounds(words, Random(seed));
        expect({for (final r in rounds) ...r.map((e) => e.id)}, hasLength(14));
        for (final r in rounds) {
          expect(r.length, inInclusiveRange(matchMinPairs, matchRoundSize));
          final ids = r.map((e) => e.id).toSet();
          expect(ids, hasLength(r.length));
          expect(ids.containsAll([20, 21]), isFalse);
        }
      }
    });

    test('kurang dari 3 kata berbeda tidak bisa dimainkan', () {
      expect(
        buildMatchRounds([w(1, 'a', 'x'), w(2, 'b', 'y')], Random(1)),
        isEmpty,
      );
    });
  });

  group('Susun Kalimat', () {
    test('tanda baca akhir dipisah, urutan acak selalu berbeda', () {
      final o = sentenceOrder(w(1, 'mobil', 'das Auto', 'Das Auto ist rot.'))!;
      expect(o.tokens, ['Das', 'Auto', 'ist', 'rot']);
      expect(o.ending, '.');
      for (var i = 0; i < 50; i++) {
        expect(o.isCorrect(o.scrambled(Random(i))), isFalse);
      }
      expect(o.wrongAt(['Das', 'ist', 'Auto', 'rot']), {1, 2});
      expect(o.isCorrect(['Das', 'Auto', 'ist']), isFalse);
    });

    test('kata kembar boleh tertukar', () {
      final o = sentenceOrder(w(1, 'x', 'y', 'je mehr je besser'))!;
      expect(o.isCorrect(['je', 'mehr', 'je', 'besser']), isTrue);
    });

    test('kalimat pendek dan bahasa tanpa spasi dilewati', () {
      expect(sentenceOrder(w(1, 'x', 'y', 'Der Hund.')), isNull);
      expect(sentenceOrder(w(1, 'x', 'y', '私は 学生 です。')), isNull);
      expect(sentenceOrder(w(1, 'x', 'y', 'ha ha ha')), isNull);
    });
  });

  group('Cari kata', () {
    test('urutan kecocokan', () {
      expect(searchRank('hund', ['der Hund', 'anjing']), 0);
      expect(searchRank('hu', ['der Hund', 'anjing']), 1);
      expect(searchRank('tag', ['guten Tag', 'halo']), 2);
      expect(searchRank('jin', ['der Hund', 'anjing']), 3);
      expect(searchRank('kucing', ['der Hund', 'anjing']), isNull);
      expect(searchRank('  ', ['der Hund']), isNull);
    });

    test('aksen tidak perlu diketik', () {
      expect(searchRank('tur', ['die Tür']), 0);
      expect(searchRank('strasse', ['die Straße']), 0);
    });
  });
}
