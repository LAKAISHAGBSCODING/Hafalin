import 'categories.dart';
import 'text_utils.dart';
import 'word_view.dart';

/// Kata yang siap disimpan dari file.
class WordDraft {
  const WordDraft({
    required this.indonesian,
    required this.foreign,
    this.reading = '',
    this.example = '',
    this.exampleMeaning = '',
    this.mnemonic = '',
    this.note = '',
    this.category = '',
  });

  final String indonesian;
  final String foreign;
  final String reading;
  final String example;
  final String exampleMeaning;
  final String mnemonic;

  /// Penjelasan singkat, tampil setelah menjawab dan tidak ikut dinilai.
  final String note;

  /// Kelompok kata, misalnya "Hewan". Boleh kosong.
  final String category;
}

/// Isi baru untuk kata yang sudah ada. Progres kata tidak ikut berubah.
class WordUpdate {
  const WordUpdate(this.wordId, this.draft);
  final int wordId;
  final WordDraft draft;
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
    this.updates = const [],
    this.issues = const [],
    this.fatalError,
  });

  final List<WordDraft> ready;

  /// Kata yang sudah ada dan isinya di file berbeda.
  final List<WordUpdate> updates;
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
  static const exampleMeaning = 'Arti Contoh Kalimat';
  static const mnemonic = 'Bahasa Indonesia yang Mirip';

  static const note = 'Catatan';
  static const category = 'Kategori';

  static const all = [
    indonesian,
    foreign,
    reading,
    example,
    exampleMeaning,
    mnemonic,
    note,
    category,
  ];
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
    ImportColumns.exampleMeaning: [
      'articontohkalimat',
      'articontoh',
      'artikalimat',
      'terjemahancontohkalimat',
      'terjemahankalimat',
    ],
    ImportColumns.mnemonic: [
      'bahasaindonesiayangmirip',
      'katabahasaindonesiayangmirip',
      'kataindonesiayangmirip',
      'katamirip',
      'yangmirip',
    ],
    ImportColumns.note: ['catatan', 'penjelasan', 'keterangan'],
    ImportColumns.category: ['kategori', 'tema', 'topik', 'kelompok'],
  };

  /// [rows] berisi isi file mentah, baris pertama adalah judul kolom.
  /// [existing] berisi kata yang sudah ada di pembelajaran, per [pairKey].
  ImportPreview parse(
    List<List<String>> rows, {
    Map<String, WordData> existing = const {},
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
        fatalError: header.contains('materi')
            ? 'Ini file grammar. Buka lewat menu Grammar di halaman '
                  'pembelajaran.'
            : header.contains('pembicara')
            ? 'Ini file percakapan. Buka lewat menu Percakapan di halaman '
                  'pembelajaran.'
            : 'Kolom ${missing.join(' dan ')} tidak ditemukan di baris pertama. '
                  'Pakai template supaya judul kolomnya sesuai.',
      );
    }

    String cell(List<String> row, String col) {
      final i = index[col];
      if (i == null || i >= row.length) return '';
      return row[i].trim();
    }

    final ready = <WordDraft>[];
    final updates = <WordUpdate>[];
    final issues = <ImportIssue>[];
    final seen = <String, int>{};
    for (var r = 1; r < rows.length; r++) {
      final row = rows[r];
      final rowNo = r + 1;
      if (row.every((c) => c.trim().isEmpty)) continue;

      // Koma di dalam isi tanpa tanda kutip menggeser kolom sesudahnya.
      if (row.length > header.length &&
          row.skip(header.length).any((c) => c.trim().isNotEmpty)) {
        issues.add(
          ImportIssue(
            rowNo,
            'Kolomnya lebih banyak dari judul. Isi yang memuat koma harus '
            'diapit tanda kutip dua',
          ),
        );
        continue;
      }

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
      final firstRow = seen[key];
      if (firstRow != null) {
        issues.add(ImportIssue(rowNo, 'Duplikat dari baris $firstRow'));
        continue;
      }
      seen[key] = rowNo;
      final old = existing[key];
      if (old != null) {
        // Kolom kosong di file tidak menghapus isi yang sudah ada.
        String merged(String col, String current) {
          final v = cell(row, col);
          return v.isEmpty ? current : v;
        }

        // Arti ikut kalimatnya: kalimat baru tanpa arti tidak boleh memakai
        // arti kalimat yang lama.
        final newExample = cell(row, ImportColumns.example);
        final exampleChanged =
            newExample.isNotEmpty && newExample != old.example;

        final draft = WordDraft(
          indonesian: old.indonesian,
          foreign: old.foreign,
          reading: merged(ImportColumns.reading, old.reading),
          example: merged(ImportColumns.example, old.example),
          exampleMeaning: exampleChanged
              ? cell(row, ImportColumns.exampleMeaning)
              : merged(ImportColumns.exampleMeaning, old.exampleMeaning),
          mnemonic: merged(ImportColumns.mnemonic, old.mnemonic),
          note: merged(ImportColumns.note, old.note),
          category: cleanCategory(merged(ImportColumns.category, old.category)),
        );
        if (draft.reading == old.reading &&
            draft.example == old.example &&
            draft.exampleMeaning == old.exampleMeaning &&
            draft.mnemonic == old.mnemonic &&
            draft.note == old.note &&
            categoryKey(draft.category) == categoryKey(old.category)) {
          issues.add(ImportIssue(rowNo, 'Sudah ada di pembelajaran ini'));
        } else {
          updates.add(WordUpdate(old.id, draft));
        }
        continue;
      }
      ready.add(
        WordDraft(
          indonesian: id,
          foreign: fo,
          reading: cell(row, ImportColumns.reading),
          example: cell(row, ImportColumns.example),
          exampleMeaning: cell(row, ImportColumns.exampleMeaning),
          mnemonic: cell(row, ImportColumns.mnemonic),
          note: cell(row, ImportColumns.note),
          category: cleanCategory(cell(row, ImportColumns.category)),
        ),
      );
    }
    return ImportPreview(ready: ready, updates: updates, issues: issues);
  }
}
