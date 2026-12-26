import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/backup_format.dart';
import 'database.dart';

/// Cadangkan dan pulihkan semua data ke satu file JSON.
class BackupService {
  BackupService(this.db);
  final AppDatabase db;

  static String? _d(DateTime? d) => d?.toIso8601String();
  static DateTime? _p(Object? s) =>
      s == null ? null : DateTime.parse(s as String);

  Future<String> export(DateTime now) async {
    final courses = await db.select(db.courses).get();
    final words = await db.select(db.words).get();
    final sessions = await db.select(db.studySessions).get();
    final answers = await db.select(db.answerLogs).get();
    final statuses = await db.select(db.statusLogs).get();
    final kilat = await db.select(db.kilatRecords).get();
    final grammar = await db.select(db.grammarTopics).get();
    final talks = await db.select(db.conversations).get();
    final settings = await db.select(db.appSettings).get();

    final json = {
      'format': backupFormatId,
      'version': backupFormatVersion,
      'createdAt': now.toIso8601String(),
      'data': {
        'courses': [
          for (final c in courses)
            {
              'id': c.id,
              'name': c.name,
              'language': c.language,
              'customChars': c.customChars,
              'createdAt': _d(c.createdAt),
              'lastOpenedAt': _d(c.lastOpenedAt),
            },
        ],
        'words': [
          for (final w in words)
            {
              'id': w.id,
              'courseId': w.courseId,
              'fileOrder': w.fileOrder,
              'indonesian': w.indonesian,
              'foreign': w.foreign,
              'reading': w.reading,
              'example': w.example,
              'exampleMeaning': w.exampleMeaning,
              'mnemonic': w.mnemonic,
              'note': w.note,
              'category': w.category,
              'starred': w.starred,
              'memorized': w.memorized,
              'level': w.level,
              'memorizedAt': _d(w.memorizedAt),
              'lastReviewedAt': _d(w.lastReviewedAt),
              'nextReviewAt': _d(w.nextReviewAt),
            },
        ],
        'sessions': [
          for (final s in sessions)
            {
              'id': s.id,
              'courseId': s.courseId,
              'kind': s.kind,
              'mode': s.mode,
              'direction': s.direction,
              'options': s.options,
              'state': s.state,
              'startedAt': _d(s.startedAt),
              'endedAt': _d(s.endedAt),
              'activeMs': s.activeMs,
              'status': s.status,
            },
        ],
        'answerLogs': [
          for (final l in answers)
            {
              'id': l.id,
              'wordId': l.wordId,
              'courseId': l.courseId,
              'sessionId': l.sessionId,
              'at': _d(l.at),
              'context': l.context,
              'mode': l.mode,
              'direction': l.direction,
              'firstAttempt': l.firstAttempt,
              'result': l.result,
              'usedHint': l.usedHint,
              'wasDue': l.wasDue,
              'confusedWith': l.confusedWith,
              'activeMs': l.activeMs,
            },
        ],
        'statusLogs': [
          for (final l in statuses)
            {
              'id': l.id,
              'wordId': l.wordId,
              'courseId': l.courseId,
              'at': _d(l.at),
              'up': l.up,
            },
        ],
        'kilatRecords': [
          for (final k in kilat)
            {
              'courseId': k.courseId,
              'bestScore': k.bestScore,
              'achievedAt': _d(k.achievedAt),
            },
        ],
        'grammarTopics': [
          for (final g in grammar)
            {
              'id': g.id,
              'courseId': g.courseId,
              'fileOrder': g.fileOrder,
              'title': g.title,
              'explanation': g.explanation,
              'examples': g.examples,
              'level': g.level,
              'category': g.category,
              'questions': g.questions,
            },
        ],
        'conversations': [
          for (final x in talks)
            {
              'id': x.id,
              'courseId': x.courseId,
              'fileOrder': x.fileOrder,
              'title': x.title,
              'situation': x.situation,
              'level': x.level,
              'category': x.category,
              'lines': x.lines,
            },
        ],
        'settings': [
          for (final s in settings) {'key': s.key, 'value': s.value},
        ],
      },
    };
    return jsonEncode(json);
  }

  /// Baca dan periksa isi file. Tidak mengubah data.
  BackupCheck check(String content) {
    Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException {
      return BackupCheck.fail('File tidak bisa dibaca sebagai cadangan.');
    }
    return const BackupValidator().validate(decoded);
  }

  /// Ganti semua data dengan isi cadangan yang sudah diperiksa. Dijalankan
  /// dalam satu transaksi: kalau gagal, data lama tetap utuh.
  Future<void> restore(BackupCheck checked) async {
    final data = checked.data!;
    await db.transaction(() async {
      await db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final t in <TableInfo<Table, dynamic>>[
        db.answerLogs,
        db.statusLogs,
        db.kilatRecords,
        db.grammarTopics,
        db.conversations,
        db.studySessions,
        db.words,
        db.courses,
        db.appSettings,
      ]) {
        await db.delete(t).go();
      }
      await db.batch((b) {
        for (final c in data['courses']!) {
          b.insert(
            db.courses,
            CoursesCompanion.insert(
              id: Value(c['id']! as int),
              name: c['name']! as String,
              language: c['language']! as String,
              customChars: Value(c['customChars']! as String),
              createdAt: _p(c['createdAt'])!,
              lastOpenedAt: Value(_p(c['lastOpenedAt'])),
            ),
          );
        }
        for (final w in data['words']!) {
          b.insert(
            db.words,
            WordsCompanion.insert(
              id: Value(w['id']! as int),
              courseId: w['courseId']! as int,
              fileOrder: w['fileOrder']! as int,
              indonesian: w['indonesian']! as String,
              foreign: w['foreign']! as String,
              reading: Value(w['reading']! as String),
              example: Value(w['example']! as String),
              exampleMeaning: Value(w['exampleMeaning']! as String),
              mnemonic: Value(w['mnemonic']! as String),
              note: Value(w['note']! as String),
              category: Value(w['category']! as String),
              starred: Value(w['starred']! as bool),
              memorized: Value(w['memorized']! as bool),
              level: Value(w['level']! as int),
              memorizedAt: Value(_p(w['memorizedAt'])),
              lastReviewedAt: Value(_p(w['lastReviewedAt'])),
              nextReviewAt: Value(_p(w['nextReviewAt'])),
            ),
          );
        }
        for (final s in data['sessions']!) {
          b.insert(
            db.studySessions,
            StudySessionsCompanion.insert(
              id: Value(s['id']! as int),
              courseId: Value(s['courseId'] as int?),
              kind: s['kind']! as String,
              mode: s['mode']! as String,
              direction: s['direction']! as String,
              options: Value(s['options']! as String),
              state: s['state']! as String,
              startedAt: _p(s['startedAt'])!,
              endedAt: Value(_p(s['endedAt'])),
              activeMs: Value(s['activeMs']! as int),
              status: Value(s['status']! as String),
            ),
          );
        }
        for (final l in data['answerLogs']!) {
          b.insert(
            db.answerLogs,
            AnswerLogsCompanion.insert(
              id: Value(l['id']! as int),
              wordId: l['wordId']! as int,
              courseId: l['courseId']! as int,
              sessionId: Value(l['sessionId'] as int?),
              at: _p(l['at'])!,
              context: l['context']! as String,
              mode: l['mode']! as String,
              direction: l['direction']! as String,
              firstAttempt: l['firstAttempt']! as bool,
              result: l['result']! as String,
              usedHint: l['usedHint']! as bool,
              wasDue: Value(l['wasDue']! as bool),
              confusedWith: Value(l['confusedWith'] as int?),
              activeMs: Value(l['activeMs']! as int),
            ),
          );
        }
        for (final l in data['statusLogs']!) {
          b.insert(
            db.statusLogs,
            StatusLogsCompanion.insert(
              id: Value(l['id']! as int),
              wordId: l['wordId']! as int,
              courseId: l['courseId']! as int,
              at: _p(l['at'])!,
              up: l['up']! as bool,
            ),
          );
        }
        for (final k in data['kilatRecords']!) {
          b.insert(
            db.kilatRecords,
            KilatRecordsCompanion.insert(
              courseId: Value(k['courseId']! as int),
              bestScore: k['bestScore']! as int,
              achievedAt: _p(k['achievedAt'])!,
            ),
          );
        }
        for (final g in data['grammarTopics']!) {
          b.insert(
            db.grammarTopics,
            GrammarTopicsCompanion.insert(
              id: Value(g['id']! as int),
              courseId: g['courseId']! as int,
              fileOrder: g['fileOrder']! as int,
              title: g['title']! as String,
              explanation: Value(g['explanation']! as String),
              examples: Value(g['examples']! as String),
              level: Value(g['level']! as String),
              category: Value(g['category']! as String),
              questions: Value(g['questions']! as String),
            ),
          );
        }
        for (final x in data['conversations']!) {
          b.insert(
            db.conversations,
            ConversationsCompanion.insert(
              id: Value(x['id']! as int),
              courseId: x['courseId']! as int,
              fileOrder: x['fileOrder']! as int,
              title: x['title']! as String,
              situation: Value(x['situation']! as String),
              level: Value(x['level']! as String),
              category: Value(x['category']! as String),
              lines: Value(x['lines']! as String),
            ),
          );
        }
        for (final s in data['settings']!) {
          b.insert(
            db.appSettings,
            AppSettingsCompanion.insert(
              key: s['key']! as String,
              value: s['value']! as String,
            ),
          );
        }
      });
    });
  }
}
