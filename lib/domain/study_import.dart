import 'import_parser.dart' show ImportIssue;

/// Hasil membaca file grammar atau percakapan.
class StudyImport<T> {
  const StudyImport({
    this.ready = const [],
    this.updates = const [],
    this.issues = const [],
    this.fatalError,
  });
  final List<T> ready;

  /// Yang sudah ada dan isinya di file berbeda.
  final List<({int id, T draft})> updates;
  final List<ImportIssue> issues;
  final String? fatalError;

  bool get ok => fatalError == null;
}

typedef CellReader = String Function(String column);

/// Pembaca baris file dengan judul kolom yang longgar.
class StudySheet {
  StudySheet(this.rows, Map<String, List<String>> aliases)
    : _header = [
        for (final h in rows.isEmpty ? const <String>[] : rows.first)
          h.toLowerCase().replaceAll(RegExp(r'[^a-z]'), ''),
      ] {
    for (final e in aliases.entries) {
      _index[e.key] = _header.indexWhere(e.value.contains);
    }
  }

  final List<List<String>> rows;
  final List<String> _header;
  final _index = <String, int>{};

  bool has(String column) => (_index[column] ?? -1) >= 0;

  bool get looksLikeWords => _header.contains('bahasaasing');
  bool get looksLikeConversation => _header.contains('pembicara');
  bool get looksLikeGrammar => _header.contains('materi');

  /// Sebagian AI menulis pindah baris sebagai huruf `\n`.
  static String _clean(String s) =>
      s.replaceAll(r'\n', '\n').replaceAll('\r\n', '\n').trim();

  /// Panggil [onRow] untuk tiap baris berisi. Baris dengan kolom berlebih
  /// dicatat di [issues], lalu [onSkip] dipanggil supaya baris lanjutannya
  /// tidak ikut ke judul sebelumnya.
  void each(
    List<ImportIssue> issues, {
    required void Function(int rowNo, CellReader cell) onRow,
    required void Function() onSkip,
  }) {
    for (var r = 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.every((c) => c.trim().isEmpty)) continue;
      if (row.skip(_header.length).any((c) => c.trim().isNotEmpty)) {
        issues.add(
          ImportIssue(
            r + 1,
            'Kolomnya lebih banyak dari judul. Isi yang memuat koma harus '
            'diapit tanda kutip dua',
          ),
        );
        onSkip();
        continue;
      }
      onRow(r + 1, (col) {
        final i = _index[col] ?? -1;
        return i < 0 || i >= row.length ? '' : _clean(row[i]);
      });
    }
  }
}
