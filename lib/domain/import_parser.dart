import 'text_utils.dart';

/// Kata yang siap disimpan dari file.
class WordDraft {
  const WordDraft({
    required this.indonesian,
    required this.foreign,
    this.reading = '',
    this.example = '',
    this.mnemonic = '',
    this.note = '',
  });

  final String indonesian;
  final String foreign;
  final String reading;
  final String example;
  final String mnemonic;

  /// Penjelasan singkat, tampil setelah menjawab dan tidak ikut dinilai.
  final String note;
}

class ImportIssue {
  const ImportIssue(this.row, this.reason);

  /// Nomor baris di file (baris 1 = judul kolom).
  final int row;
  final String reason;
}

class ImportPreview {
  const ImportPreview({
    this.ready = const [],
    this.issues = const [],
    this.fatalError,
  });

  final List<WordDraft> ready;
  final List<ImportIssue> issues;

  /// Masalah yang membuat seluruh file tidak bisa dibaca.
  final String? fatalError;

  bool get ok => fatalError == null;
}

/// Nama kolom pada file masukan (bagian 4).
class ImportColumns {
  static const indonesian = 'Bahasa Indonesia';
  static const foreign = 'Bahasa Asing';
  static const reading = 'Cara Baca';
  static const example = 'Contoh Kalimat';
  static const mnemonic = 'Bahasa Indonesia yang Mirip';

  static const note = 'Catatan';

  static const all = [indonesian, foreign, reading, example, mnemonic, note];
}

/// Kunci pasangan Indonesia–asing untuk mendeteksi duplikat.
String pairKey(String indonesian, String foreign) =>
    '${normalizeAnswer(indonesian)}\u0000${normalizeAnswer(foreign)}';

class ImportParser {
  const ImportParser();

  static String _headerKey(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  static const _aliases = <String, List<String>>{
    ImportColumns.indonesian: ['bahasaindonesia', 'indonesia'],
    ImportColumns.foreign: ['bahasaasing', 'asing'],
    ImportColumns.reading: ['carabaca'],
    ImportColumns.example: ['contohkalimat', 'contoh'],
    ImportColumns.mnemonic: [
      'bahasaindonesiayangmirip',
      'katabahasaindonesiayangmirip',
      'kataindonesiayangmirip',
      'katamirip',
      'yangmirip',
    ],
    ImportColumns.note: ['catatan', 'penjelasan', 'keterangan'],
  };

  /// [rows] berisi isi file mentah, baris pertama adalah judul kolom.
  /// [existingPairs] berisi [pairKey] kata yang sudah ada di pembelajaran.
  ImportPreview parse(
    List<List<String>> rows, {
    Set<String> existingPairs = const {},
  }) {
    if (rows.isEmpty) {
      return const ImportPreview(fatalError: 'File kosong.');
    }

    final header = rows.first.map(_headerKey).toList();
    final index = <String, int>{};
    for (final entry in _aliases.entries) {
      for (var i = 0; i < header.length; i++) {
        if (entry.value.contains(header[i])) {
          index[entry.key] = i;
          break;
        }
      }
    }
    final missing = [
      ImportColumns.indonesian,
      ImportColumns.foreign,
    ].where((c) => !index.containsKey(c)).toList();
    if (missing.isNotEmpty) {
      return ImportPreview(
        fatalError:
            'Kolom ${missing.join(' dan ')} tidak ditemukan di baris pertama. '
            'Pakai template supaya judul kolomnya sesuai.',
      );
    }

    String cell(List<String> row, String col) {
      final i = index[col];
      if (i == null || i >= row.length) return '';
      return row[i].trim();
    }

    final ready = <WordDraft>[];
    final issues = <ImportIssue>[];
    final seen = <String, int>{};
    for (var r = 1; r < rows.length; r++) {
      final row = rows[r];
      final rowNo = r + 1;
      if (row.every((c) => c.trim().isEmpty)) continue;

      final id = cell(row, ImportColumns.indonesian);
      final fo = cell(row, ImportColumns.foreign);
      if (id.isEmpty && fo.isEmpty) {
        issues.add(
          ImportIssue(rowNo, 'Bahasa Indonesia dan Bahasa Asing kosong'),
        );
        continue;
      }
      if (id.isEmpty) {
        issues.add(ImportIssue(rowNo, 'Bahasa Indonesia kosong'));
        continue;
      }
      if (fo.isEmpty) {
        issues.add(ImportIssue(rowNo, 'Bahasa Asing kosong'));
        continue;
      }
      final key = pairKey(id, fo);
      if (existingPairs.contains(key)) {
        issues.add(ImportIssue(rowNo, 'Sudah ada di pembelajaran ini'));
        continue;
      }
      final firstRow = seen[key];
      if (firstRow != null) {
        issues.add(ImportIssue(rowNo, 'Duplikat dari baris $firstRow'));
        continue;
      }
      seen[key] = rowNo;
      ready.add(
        WordDraft(
          indonesian: id,
          foreign: fo,
          reading: cell(row, ImportColumns.reading),
          example: cell(row, ImportColumns.example),
          mnemonic: cell(row, ImportColumns.mnemonic),
          note: cell(row, ImportColumns.note),
        ),
      );
    }
    return ImportPreview(ready: ready, issues: issues);
  }
}
