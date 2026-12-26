import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

import '../domain/conversation.dart';
import '../domain/grammar.dart';
import '../domain/import_parser.dart';

/// Membaca dan membuat file .xlsx / .csv.
class Spreadsheet {
  const Spreadsheet();

  /// Baris mentah dari file. Melempar [FormatException] kalau tidak terbaca.
  List<List<String>> read(String fileName, Uint8List bytes) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.csv')) return _readCsv(bytes);
    if (lower.endsWith('.xlsx')) return _readXlsx(bytes);
    throw const FormatException('Format file harus .xlsx atau .csv.');
  }

  List<List<String>> _readCsv(Uint8List bytes) {
    final rows = csv.decode(_stripFence(decodeText(bytes).text));
    return [
      for (final r in rows) [for (final c in r) c?.toString() ?? ''],
    ];
  }

  /// Teks dari file CSV. Excel sering menyimpan CSV sebagai UTF-16 atau
  /// Windows-1252, bukan UTF-8. [guessed] true kalau jenisnya hanya tebakan,
  /// jadi pengguna perlu mengecek huruf khususnya.
  static ({String text, bool guessed}) decodeText(Uint8List b) {
    if (b.length >= 2 &&
        ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF))) {
      final little = b[0] == 0xFF;
      return (
        text: String.fromCharCodes([
          for (var i = 2; i + 1 < b.length; i += 2)
            little ? b[i] | b[i + 1] << 8 : b[i] << 8 | b[i + 1],
        ]),
        guessed: false,
      );
    }
    try {
      final t = utf8.decode(b);
      return (
        text: t.startsWith('\uFEFF') ? t.substring(1) : t,
        guessed: false,
      );
    } on FormatException {
      return (
        text: String.fromCharCodes([
          for (final c in b) c >= 0x80 && c < 0xA0 ? _windows1252[c - 0x80] : c,
        ]),
        guessed: true,
      );
    }
  }

  /// Huruf Windows-1252 di 0x80-0x9F, yang berbeda dari Latin-1.
  static const _windows1252 = [
    0x20AC, 0x81, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, //
    0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x8D, 0x017D, 0x8F,
    0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
    0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x9D, 0x017E, 0x0178,
  ];

  /// Buang pembatas blok kode (```) yang ikut tersalin dari jawaban AI.
  static String _stripFence(String text) {
    final t = text.trim();
    if (!t.startsWith('```')) return text;
    final lines = t.split('\n')..removeAt(0);
    if (lines.isNotEmpty && lines.last.trim() == '```') lines.removeLast();
    return lines.join('\n');
  }

  List<List<String>> _readXlsx(Uint8List bytes) {
    final Excel book;
    try {
      book = Excel.decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('File Excel tidak bisa dibuka.');
    }
    final sheetName = book.getDefaultSheet() ?? book.tables.keys.firstOrNull;
    final sheet = sheetName == null ? null : book.tables[sheetName];
    if (sheet == null) return [];
    return [
      for (final row in sheet.rows)
        [for (final cell in row) _cellText(cell?.value)],
    ];
  }

  String _cellText(CellValue? v) {
    if (v == null) return '';
    if (v is TextCellValue) return v.value.text ?? '';
    if (v is IntCellValue) return v.value.toString();
    if (v is DoubleCellValue) {
      final d = v.value;
      return d == d.roundToDouble() ? d.toInt().toString() : d.toString();
    }
    return v.toString();
  }

  /// File .xlsx dengan semua kolom di [ImportColumns.all].
  Uint8List buildXlsx(List<WordDraft> words) => _build(
    'Kosakata',
    [
      ImportColumns.all,
      for (final w in words)
        [
          w.indonesian,
          w.foreign,
          w.reading,
          w.example,
          w.exampleMeaning,
          w.mnemonic,
          w.note,
          w.category,
        ],
    ],
    wide: const {3, 4, 6},
  );

  /// Contoh template grammar: satu baris berisi satu contoh dan satu soal.
  Uint8List grammarTemplate() => _build(
    'Grammar',
    const [
      GrammarColumns.all,
      [
        'Akkusativ',
        'A1',
        'Kasus',
        'Dipakai untuk objek.\n- der menjadi **den**\n- die dan das tetap',
        'Ich trinke **den** Kaffee.',
        'Saya minum kopi itu.',
        'Er kauft ___ Tisch.',
        'der; den; dem',
        'den',
        'Tisch adalah kata der dan menjadi objek.',
      ],
      [
        'Akkusativ',
        'A1',
        'Kasus',
        '',
        'Wir kaufen **das** Brot.',
        'Kami membeli roti itu.',
        'Wir lesen ___ Buch.',
        'den; das; dem',
        'das',
        'Kata das tidak berubah.',
      ],
      [
        'Kalimat tanya',
        'A1',
        'Susunan kalimat',
        'Kata kerja pindah ke depan kalau tidak ada kata tanya.',
        '**Trinkst** du Kaffee?',
        'Kamu minum kopi?',
        '',
        '',
        '',
        '',
      ],
    ],
    wide: const {3, 4, 5, 6, 9},
  );

  /// Contoh template percakapan: satu baris berisi satu kalimat.
  Uint8List conversationTemplate() => _build(
    'Percakapan',
    const [
      ConversationColumns.all,
      [
        'Memesan kopi',
        'A1',
        'Makan dan minum',
        'Lena memesan minuman di kafe.',
        'Pelayan',
        'Guten Tag! Was **möchten** Sie?',
        'Selamat siang! Mau pesan apa?',
      ],
      [
        'Memesan kopi',
        'A1',
        'Makan dan minum',
        '',
        'Lena',
        'Ich nehme einen **Kaffee**, bitte.',
        'Saya pesan kopi.',
      ],
      [
        'Memesan kopi',
        'A1',
        'Makan dan minum',
        '',
        'Pelayan',
        'Mit **Milch** und Zucker?',
        'Pakai susu dan gula?',
      ],
    ],
    wide: const {3, 5, 6},
  );

  /// Lebar kolom di [wide] lebih besar.
  Uint8List _build(
    String name,
    List<List<String>> rows, {
    required Set<int> wide,
  }) {
    final book = Excel.createExcel();
    final defaultName = book.getDefaultSheet();
    if (defaultName != null && defaultName != name) {
      book.rename(defaultName, name);
    }
    final sheet = book[name];
    for (final row in rows) {
      sheet.appendRow([for (final v in row) TextCellValue(v)]);
    }
    for (var i = 0; i < rows.first.length; i++) {
      sheet.setColumnWidth(i, wide.contains(i) ? 40 : 24);
    }
    book.setDefaultSheet(name);
    final bytes = book.encode();
    if (bytes == null) throw StateError('Gagal membuat file Excel.');
    return Uint8List.fromList(bytes);
  }

  /// Contoh template.
  Uint8List template() => buildXlsx(const [
    WordDraft(
      indonesian: 'mobil',
      foreign: 'das Auto; der Wagen',
      reading: 'das AU-to',
      example: 'Das Auto ist rot.',
      exampleMeaning: 'Mobil itu merah.',
      mnemonic: 'otomotif',
      category: 'Kendaraan',
    ),
    WordDraft(
      indonesian: 'rumah',
      foreign: 'das Haus',
      reading: 'das haus',
      example: 'Mein Haus ist klein.',
      exampleMeaning: 'Rumahku kecil.',
      mnemonic: 'house',
      category: 'Rumah',
    ),
    WordDraft(
      indonesian: 'apel',
      foreign: 'der Apfel',
      reading: 'der AP-fel',
      example: 'Ich esse einen Apfel.',
      exampleMeaning: 'Aku makan sebuah apel.',
      mnemonic: 'apel',
      category: 'Makanan',
    ),
    WordDraft(
      indonesian: 'ini',
      foreign: 'dieser; diese; dieses',
      reading: 'DI-zer / DI-ze / DI-zes',
      example: 'Dieser Kaffee ist gut.',
      exampleMeaning: 'Kopi ini enak.',
      note: 'dieser untuk kata der, diese untuk die, dieses untuk das',
      category: 'Kata tunjuk',
    ),
  ]);
}
