/// Format file cadangan HAFALIN (JSON, berversi).
library;

import 'conversation.dart';
import 'grammar.dart';

const backupFormatId = 'hafalin-backup';

/// Versi 2 menambah kolom Catatan (note) pada kata, versi 3 menambah arti
/// contoh kalimat (exampleMeaning), versi 4 menambah bintang (starred) dan
/// kata yang tertukar (confusedWith, boleh tidak ada), versi 5 menambah
/// kategori (category), versi 6 menambah tabel grammar (grammarTopics),
/// versi 7 menambah level, kategori, dan soal grammar serta tabel percakapan
/// (conversations).
const backupFormatVersion = 7;

/// Kolom wajib dan tipenya per tabel. 'int', 'str', 'bool', 'date' (ISO
/// string), dan akhiran '?' berarti boleh null.
const backupSchema = <String, Map<String, String>>{
  'courses': {
    'id': 'int',
    'name': 'str',
    'language': 'str',
    'customChars': 'str',
    'createdAt': 'date',
    'lastOpenedAt': 'date?',
  },
  'words': {
    'id': 'int',
    'courseId': 'int',
    'fileOrder': 'int',
    'indonesian': 'str',
    'foreign': 'str',
    'reading': 'str',
    'example': 'str',
    'exampleMeaning': 'str',
    'mnemonic': 'str',
    'note': 'str',
    'category': 'str',
    'starred': 'bool',
    'memorized': 'bool',
    'level': 'int',
    'memorizedAt': 'date?',
    'lastReviewedAt': 'date?',
    'nextReviewAt': 'date?',
  },
  'sessions': {
    'id': 'int',
    'courseId': 'int?',
    'kind': 'str',
    'mode': 'str',
    'direction': 'str',
    'options': 'str',
    'state': 'str',
    'startedAt': 'date',
    'endedAt': 'date?',
    'activeMs': 'int',
    'status': 'str',
  },
  'answerLogs': {
    'id': 'int',
    'wordId': 'int',
    'courseId': 'int',
    'sessionId': 'int?',
    'at': 'date',
    'context': 'str',
    'mode': 'str',
    'direction': 'str',
    'firstAttempt': 'bool',
    'result': 'str',
    'usedHint': 'bool',
    'wasDue': 'bool',
    'confusedWith': 'int?',
    'activeMs': 'int',
  },
  'statusLogs': {
    'id': 'int',
    'wordId': 'int',
    'courseId': 'int',
    'at': 'date',
    'up': 'bool',
  },
  'kilatRecords': {'courseId': 'int', 'bestScore': 'int', 'achievedAt': 'date'},
  'grammarTopics': {
    'id': 'int',
    'courseId': 'int',
    'fileOrder': 'int',
    'title': 'str',
    'explanation': 'str',
    'examples': 'str',
    'level': 'str',
    'category': 'str',
    'questions': 'str',
  },
  'conversations': {
    'id': 'int',
    'courseId': 'int',
    'fileOrder': 'int',
    'title': 'str',
    'situation': 'str',
    'level': 'str',
    'category': 'str',
    'lines': 'str',
  },
  'settings': {'key': 'str', 'value': 'str'},
};

class BackupCheck {
  const BackupCheck._(this.error, this.data, this.counts);

  factory BackupCheck.fail(String error) =>
      BackupCheck._(error, null, const {});

  final String? error;

  /// Isi tabel yang sudah diperiksa.
  final Map<String, List<Map<String, Object?>>>? data;
  final Map<String, int> counts;

  bool get ok => error == null;
}

class BackupValidator {
  const BackupValidator();

  bool _typeOk(Object? v, String type) {
    final nullable = type.endsWith('?');
    final t = nullable ? type.substring(0, type.length - 1) : type;
    if (v == null) return nullable;
    switch (t) {
      case 'int':
        return v is int;
      case 'str':
        return v is String;
      case 'bool':
        return v is bool;
      case 'date':
        return v is String && DateTime.tryParse(v) != null;
    }
    return false;
  }

  /// Periksa isi file sebelum menimpa data. Tidak mengubah apa pun.
  BackupCheck validate(Object? decoded) {
    if (decoded is! Map) {
      return BackupCheck.fail('Isi file bukan cadangan HAFALIN.');
    }
    if (decoded['format'] != backupFormatId) {
      return BackupCheck.fail('File ini bukan cadangan HAFALIN.');
    }
    final version = decoded['version'];
    if (version is! int) {
      return BackupCheck.fail('Nomor versi format tidak ada.');
    }
    if (version > backupFormatVersion) {
      return BackupCheck.fail(
        'Cadangan ini dibuat oleh versi HAFALIN yang lebih baru '
        '(format $version). Perbarui aplikasi dulu.',
      );
    }
    final data = decoded['data'];
    if (data is! Map) return BackupCheck.fail('Bagian data tidak ada.');

    final out = <String, List<Map<String, Object?>>>{};
    for (final table in backupSchema.entries) {
      // Tabel yang belum ada di cadangan versi lama.
      final since = switch (table.key) {
        'grammarTopics' => 6,
        'conversations' => 7,
        _ => 1,
      };
      final rows = version < since ? const <Object?>[] : data[table.key];
      if (rows is! List) {
        return BackupCheck.fail('Tabel ${table.key} tidak ada.');
      }
      final list = <Map<String, Object?>>[];
      for (var i = 0; i < rows.length; i++) {
        final raw = rows[i];
        if (raw is! Map) {
          return BackupCheck.fail('Baris ${i + 1} di ${table.key} rusak.');
        }
        final row = {...raw};
        // Kolom yang belum ada di cadangan versi lama.
        if (table.key == 'words') {
          if (version < 2) row.putIfAbsent('note', () => '');
          if (version < 3) row.putIfAbsent('exampleMeaning', () => '');
          if (version < 4) row.putIfAbsent('starred', () => false);
          if (version < 5) row.putIfAbsent('category', () => '');
        }
        if (table.key == 'grammarTopics' && version < 7) {
          row.putIfAbsent('level', () => '');
          row.putIfAbsent('category', () => '');
          row.putIfAbsent('questions', () => '[]');
        }
        for (final col in table.value.entries) {
          if (!_typeOk(row[col.key], col.value)) {
            return BackupCheck.fail(
              'Kolom ${col.key} di ${table.key} baris ${i + 1} tidak valid.',
            );
          }
        }
        list.add(row.cast<String, Object?>());
      }
      out[table.key] = list;
    }

    // Periksa keterkaitan antartabel.
    final courseIds = {for (final c in out['courses']!) c['id']};
    final wordIds = {for (final w in out['words']!) w['id']};
    final grammarIds = {for (final g in out['grammarTopics']!) g['id']};
    final talkIds = {for (final x in out['conversations']!) x['id']};
    final sessionIds = {for (final s in out['sessions']!) s['id']};
    if (courseIds.length != out['courses']!.length ||
        wordIds.length != out['words']!.length ||
        grammarIds.length != out['grammarTopics']!.length ||
        talkIds.length != out['conversations']!.length) {
      return BackupCheck.fail('Ada id ganda di dalam cadangan.');
    }
    for (final w in out['words']!) {
      if (!courseIds.contains(w['courseId'])) {
        return BackupCheck.fail('Ada kata tanpa pembelajaran.');
      }
      final level = w['level']! as int;
      if (level < 0 || level > 5) {
        return BackupCheck.fail('Level ulasan di luar 0-5.');
      }
    }
    for (final s in out['sessions']!) {
      final c = s['courseId'];
      if (c != null && !courseIds.contains(c)) {
        return BackupCheck.fail('Ada sesi tanpa pembelajaran.');
      }
    }
    for (final t in ['answerLogs', 'statusLogs']) {
      for (final l in out[t]!) {
        if (!wordIds.contains(l['wordId']) ||
            !courseIds.contains(l['courseId'])) {
          return BackupCheck.fail('Ada riwayat tanpa kata.');
        }
        final sid = l['sessionId'];
        if (sid != null && !sessionIds.contains(sid)) {
          return BackupCheck.fail('Ada riwayat tanpa sesi.');
        }
      }
    }
    for (final k in out['kilatRecords']!) {
      if (!courseIds.contains(k['courseId'])) {
        return BackupCheck.fail('Ada rekor tanpa pembelajaran.');
      }
    }

    for (final g in out['grammarTopics']!) {
      if (!courseIds.contains(g['courseId'])) {
        return BackupCheck.fail('Ada materi grammar tanpa pembelajaran.');
      }
      if (tryDecodeExamples(g['examples']! as String) == null) {
        return BackupCheck.fail('Ada contoh kalimat grammar yang rusak.');
      }
      if (tryDecodeQuestions(g['questions']! as String) == null) {
        return BackupCheck.fail('Ada soal grammar yang rusak.');
      }
    }
    for (final x in out['conversations']!) {
      if (!courseIds.contains(x['courseId'])) {
        return BackupCheck.fail('Ada percakapan tanpa pembelajaran.');
      }
      if (tryDecodeLines(x['lines']! as String) == null) {
        return BackupCheck.fail('Ada percakapan yang rusak.');
      }
    }

    return BackupCheck._(null, out, {
      for (final e in out.entries) e.key: e.value.length,
    });
  }
}
