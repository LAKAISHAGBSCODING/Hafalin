import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/domain/pronunciation.dart';

void main() {
  final de = Language.of('de');
  PronunciationScore? score(
    String foreign,
    List<String> heard, {
    Language? lang,
    String reading = '',
  }) => scorePronunciation(
    foreign,
    heard,
    lang ?? de,
    reading: reading,
  );

  test('dikenali persis bernilai 100', () {
    final s = score('das Haus', ['Das Haus.'])!;
    expect(s.percent, 100);
    expect(s.grade, PronunciationGrade.good);
    expect(s.parts, [(text: 'das', percent: 100), (text: 'Haus', percent: 100)]);
  });

  test('umlaut, tanda baca, dan bagian dalam kurung tidak mengurangi', () {
    expect(score('die Tür', ['die Tuer'])!.percent, 100);
    expect(score('schließen', ['schliessen'])!.percent, 100);
    expect(score('gehen (ging)', ['gehen'])!.percent, 100);
  });

  test('artikel salah: hanya artikelnya yang ditandai', () {
    final s = score('das Haus', ['der Haus'])!;
    expect(s.grade, isNot(PronunciationGrade.good));
    expect(s.parts.first.percent, lessThan(70));
    expect(s.parts.last.percent, 100);
  });

  test('kata lain bernilai rendah', () {
    final s = score('das Fenster', ['guten Morgen'])!;
    expect(s.grade, PronunciationGrade.poor);
  });

  test('tebakan kedua yang cocok dinilai sedikit lebih rendah', () {
    final s = score('die Tür', ['die Tour', 'die Tür'])!;
    expect(s.percent, 93);
  });

  test('kata yang diulang dan kata majemuk yang terpisah tetap penuh', () {
    expect(score('das Haus', ['das Haus das Haus'])!.percent, 100);
    final s = score('die Krankenversicherung', ['die Kranken Versicherung'])!;
    expect(s.percent, 100);
    expect(s.parts.last.percent, 100);
  });

  test('angka ditulis sebagai angka', () {
    expect(score('zwei', ['2'])!.percent, 100);
    expect(score('einundzwanzig', ['21'])!.percent, 100);
    expect(germanNumber(0), 'null');
    expect(germanNumber(99), 'neunundneunzig');
    expect(germanNumber(101), isNull);
  });

  test('beberapa jawaban: yang paling cocok dipakai', () {
    final s = score('das Auto; der Wagen', ['der Wagen'])!;
    expect(s.percent, 100);
    expect(s.parts.last.text, 'Wagen');
  });

  test('bahasa Jepang boleh cocok dengan cara bacanya', () {
    final s = score('猫', ['ねこ'], lang: Language.of('ja'), reading: 'ねこ')!;
    expect(s.percent, 100);
  });

  test('kalimat: tanda baca diabaikan dan yang salah ditandai per kata', () {
    PronunciationScore say(String heard) => scorePronunciation(
      'Einen Kaffee, bitte; um 8 Uhr.',
      [heard],
      de,
      sentence: true,
    )!;
    expect(say('einen Kaffee bitte um acht Uhr').percent, 100);
    final s = say('einen Tee bitte um 8 Uhr');
    expect(s.percent, inInclusiveRange(70, 95));
    expect(s.parts[1].text, 'Kaffee,');
    expect(s.parts[1].percent, lessThan(70));
    expect(s.parts.first.percent, 100);
  });

  test('tidak terdengar apa-apa', () {
    expect(score('das Haus', []), isNull);
    expect(score('das Haus', [' ', '...']), isNull);
  });
}
