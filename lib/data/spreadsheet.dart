import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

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
    var text = utf8.decode(bytes, allowMalformed: true);
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    final rows = csv.decode(text);
    return [
      for (final r in rows) [for (final c in r) c?.toString() ?? ''],
    ];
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

  /// File .xlsx 6 kolom.
  Uint8List buildXlsx(List<WordDraft> words) {
    final book = Excel.createExcel();
    const name = 'Kosakata';
    final defaultName = book.getDefaultSheet();
    if (defaultName != null && defaultName != name) {
      book.rename(defaultName, name);
    }
    final sheet = book[name];
    sheet.appendRow([for (final c in ImportColumns.all) TextCellValue(c)]);
    for (final w in words) {
      sheet.appendRow([
        TextCellValue(w.indonesian),
        TextCellValue(w.foreign),
        TextCellValue(w.reading),
        TextCellValue(w.example),
        TextCellValue(w.mnemonic),
        TextCellValue(w.note),
      ]);
    }
    for (var i = 0; i < ImportColumns.all.length; i++) {
      sheet.setColumnWidth(i, i == 3 || i == 5 ? 40 : 24);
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
      mnemonic: 'otomotif',
    ),
    WordDraft(
      indonesian: 'rumah',
      foreign: 'das Haus',
      reading: 'das haus',
      example: 'Mein Haus ist klein.',
      mnemonic: 'house',
    ),
    WordDraft(
      indonesian: 'apel',
      foreign: 'der Apfel',
      reading: 'der AP-fel',
      example: 'Ich esse einen Apfel.',
      mnemonic: 'apel',
    ),
    WordDraft(
      indonesian: 'ini',
      foreign: 'dieser; diese; dieses',
      reading: 'DI-zer / DI-ze / DI-zes',
      example: 'Dieser Kaffee ist gut.',
      note: 'dieser untuk kata der, diese untuk die, dieses untuk das',
    ),
  ]);
}
