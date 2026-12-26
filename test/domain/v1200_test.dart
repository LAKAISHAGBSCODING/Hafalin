import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/spreadsheet.dart';
import 'package:hafalin/domain/ai_prompt.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/domain/stages.dart';
import 'package:hafalin/domain/word_view.dart';

void main() {
  group('Kategori', () {
    // Hewan 1-5 (5 kata), Makanan 6-7, tanpa kategori 8.
    StagePlan plan({Set<int> done = const {}, String? focus}) =>
        StagePlan.build(
          [for (var i = 1; i <= 8; i++) (i, i, done.contains(i))],
          2,
          categories: {
            1: 'Hewan',
            2: 'hewan ',
            3: 'Hewan',
            4: 'Hewan',
            5: 'HEWAN',
            6: 'Makanan',
            7: 'Makanan',
          },
          focus: focus,
        );

    test('kata dikelompokkan, kategori besar dibagi, sisanya di akhir', () {
      final p = plan();
      expect(p.categories.map((c) => c.name), [
        'Hewan',
        'Makanan',
        'Tanpa kategori',
      ]);
      expect(p.stages.map((s) => s.title), [
        'Hewan · Bagian 1',
        'Hewan · Bagian 2',
        'Hewan · Bagian 3',
        'Makanan',
        'Tanpa kategori',
      ]);
    });

    test('kunci hanya berlaku di dalam satu kategori', () {
      final p = plan();
      expect(p.stateOf(p.find('hewan', 1)!), StageState.current);
      expect(p.stateOf(p.find('hewan', 2)!), StageState.locked);
      expect(p.stateOf(p.find('makanan', 1)!), StageState.current);
      expect(p.stateOf(p.find('', 1)!), StageState.current);
    });

    test('kategori terakhir dilanjutkan, lalu berputar ke yang belum', () {
      expect(plan().current!.title, 'Hewan · Bagian 1');
      expect(plan(focus: 'makanan').current!.title, 'Makanan');
      expect(
        plan(focus: 'makanan', done: {6, 7}).current!.title,
        'Tanpa kategori',
      );
      expect(
        plan(focus: '', done: {1, 2, 8}).current!.title,
        'Hewan · Bagian 2',
      );
      // Kategori yang sudah tidak ada diabaikan.
      expect(plan(focus: 'hilang').current!.title, 'Hewan · Bagian 1');
    });

    test('sisa yang sangat sedikit ikut bagian terakhir', () {
      List<int> sizes(int n) => [
        for (final s in StagePlan.build([
          for (var i = 0; i < n; i++) (i, i, false),
        ], 20).stages)
          s.total,
      ];
      expect(sizes(21), [21]);
      expect(sizes(44), [20, 24]);
      expect(sizes(45), [20, 20, 5]);
    });
  });

  group('Impor kategori', () {
    const old = WordData(
      id: 1,
      indonesian: 'kucing',
      foreign: 'die Katze',
      note: 'betina',
    );
    ImportPreview read(String csv, {WordData word = old}) =>
        const ImportParser().parse(
          const Spreadsheet().read('a.csv', utf8.encode(csv)),
          existing: {pairKey(word.indonesian, word.foreign): word},
        );

    test('file 3 kolom mengisi kategori kata lama tanpa menghapus isi', () {
      final u = read(
        '"Bahasa Indonesia","Bahasa Asing","Kategori"\n'
        '"kucing","die Katze"," Hewan  rumah "\n',
      ).updates.single;
      expect((u.draft.category, u.draft.note), ('Hewan rumah', 'betina'));
    });

    test('kolom kategori ikut saat dibagikan', () {
      final again = const ImportParser().parse(
        const Spreadsheet().read(
          'a.xlsx',
          const Spreadsheet().buildXlsx(const [
            WordDraft(indonesian: 'a', foreign: 'b', category: 'Hewan'),
          ]),
        ),
      );
      expect(again.ready.single.category, 'Hewan');
    });

    test('prompt pengelompokan memuat kata yang bisa dikenali lagi', () {
      const w = WordData(
        id: 2,
        indonesian: 'halo "santai"',
        foreign: 'hallo, hi',
      );
      final prompt = aiCategoryPrompt(
        [(indonesian: w.indonesian, foreign: w.foreign)],
        categories: ['Sapaan'],
      );
      expect(prompt, contains('sudah ada: Sapaan.'));
      final row = prompt.trim().split('\n').last;
      final p = read(
        '"Bahasa Indonesia","Bahasa Asing","Kategori"\n$row,"Sapaan"\n',
        word: w,
      );
      expect(p.ready, isEmpty);
      expect(p.updates.single.draft.category, 'Sapaan');
    });

    test('prompt kata mirip bisa diimpor lagi tanpa menghapus isi', () {
      final prompt = aiMnemonicPrompt(Language.of('de'), [
        (indonesian: old.indonesian, foreign: old.foreign),
      ]);
      final lines = prompt.trim().split('\n');
      final header = lines.firstWhere((l) => l.startsWith('"Bahasa'));
      final u = read('$header\n${lines.last},"kaca"\n').updates.single;
      expect((u.draft.mnemonic, u.draft.note), ('kaca', 'betina'));
    });

    test('prompt utama meminta kata mirip di setiap kata', () {
      expect(
        aiCsvPrompt(Language.of('de')),
        contains('Usahakan SETIAP kata terisi'),
      );
    });

    test('prompt utama menyebut kategori yang sudah ada', () {
      final de = Language.of('de');
      expect(aiCsvPrompt(de), isNot(contains('yang sudah ada')));
      expect(
        aiCsvPrompt(de, categories: ['Hewan', 'Makanan']),
        contains('Hewan, Makanan'),
      );
    });
  });
}
