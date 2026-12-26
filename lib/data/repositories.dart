import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../domain/categories.dart';
import '../domain/confusion.dart';
import '../domain/conversation.dart';
import '../domain/grammar.dart';
import '../domain/import_parser.dart';
import '../domain/levels.dart';
import '../domain/models.dart';
import '../domain/session_engine.dart';
import '../domain/stats_calc.dart';
import '../domain/status_rules.dart';
import '../domain/word_view.dart';
import 'database.dart';

/// Kata yang waktunya diulas.
class DueWord {
  const DueWord(this.wordId, this.courseId, this.nextReviewAt);
  final int wordId;
  final int courseId;
  final DateTime nextReviewAt;
}

/// Ringkasan pembelajaran untuk Beranda.
class CourseSummary {
  const CourseSummary(this.course, this.total, this.memorized, this.due);
  final Course course;
  final int total;
  final int memorized;
  final int due;

  int get unlearned => total - memorized;
  double get progress => total == 0 ? 0 : memorized / total;
}

extension WordX on Word {
  WordData get data => WordData(
    id: id,
    indonesian: indonesian,
    foreign: foreign,
    reading: reading,
    example: example,
    exampleMeaning: exampleMeaning,
    mnemonic: mnemonic,
    note: note,
    category: category,
  );

  WordProgress get progress => WordProgress(
    memorized: memorized,
    level: level,
    memorizedAt: memorizedAt,
    lastReviewedAt: lastReviewedAt,
    nextReviewAt: nextReviewAt,
  );
}

class CourseRepository {
  CourseRepository(this.db);
  final AppDatabase db;

  Stream<List<CourseSummary>> watchSummaries(DateTime now) {
    return db
        .customSelect(
          'SELECT c.*, '
          '(SELECT COUNT(*) FROM words w WHERE w.course_id = c.id) AS total, '
          '(SELECT COUNT(*) FROM words w WHERE w.course_id = c.id '
          'AND w.memorized = 1) AS hafal, '
          '(SELECT COUNT(*) FROM words w WHERE w.course_id = c.id '
          'AND w.memorized = 1 AND w.next_review_at <= ?) AS due '
          'FROM courses c '
          'ORDER BY COALESCE(c.last_opened_at, c.created_at) DESC, c.id DESC',
          variables: [Variable.withDateTime(now)],
          readsFrom: {db.courses, db.words},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              CourseSummary(
                db.courses.map(r.data),
                r.read<int>('total'),
                r.read<int>('hafal'),
                r.read<int>('due'),
              ),
          ],
        );
  }

  Stream<Course?> watch(int id) => (db.select(
    db.courses,
  )..where((c) => c.id.equals(id))).watchSingleOrNull();

  Future<Course?> get(int id) =>
      (db.select(db.courses)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<List<Course>> all() => db.select(db.courses).get();

  Future<int> create({
    required String name,
    required String language,
    String customChars = '',
    required DateTime now,
  }) => db
      .into(db.courses)
      .insert(
        CoursesCompanion.insert(
          name: name.trim(),
          language: language,
          customChars: Value(customChars.trim()),
          createdAt: now,
          lastOpenedAt: Value(now),
        ),
      );

  Future<void> rename(int id, String name) =>
      (db.update(db.courses)..where((c) => c.id.equals(id))).write(
        CoursesCompanion(name: Value(name.trim())),
      );

  Future<void> setCustomChars(int id, String chars) =>
      (db.update(db.courses)..where((c) => c.id.equals(id))).write(
        CoursesCompanion(customChars: Value(chars.trim())),
      );

  Future<void> markOpened(int id, DateTime now) =>
      (db.update(db.courses)..where((c) => c.id.equals(id))).write(
        CoursesCompanion(lastOpenedAt: Value(now)),
      );

  /// Menghapus pembelajaran ikut menghapus kata, sesi, dan riwayatnya
  /// (lewat foreign key cascade).
  Future<void> delete(int id) =>
      (db.delete(db.courses)..where((c) => c.id.equals(id))).go();

  Future<KilatRecord?> kilatRecord(int courseId) => (db.select(
    db.kilatRecords,
  )..where((k) => k.courseId.equals(courseId))).getSingleOrNull();

  /// Simpan skor Kilat. Mengembalikan true kalau ini rekor baru.
  Future<bool> saveKilatScore(int courseId, int score, DateTime now) async {
    final current = await kilatRecord(courseId);
    if (current != null && current.bestScore >= score) return false;
    await db
        .into(db.kilatRecords)
        .insertOnConflictUpdate(
          KilatRecordsCompanion.insert(
            courseId: Value(courseId),
            bestScore: score,
            achievedAt: now,
          ),
        );
    return score > 0;
  }
}

class WordRepository {
  WordRepository(this.db);
  final AppDatabase db;

  Stream<List<Word>> watchByCourse(int courseId) =>
      (db.select(db.words)
            ..where((w) => w.courseId.equals(courseId))
            ..orderBy([(w) => OrderingTerm.asc(w.fileOrder)]))
          .watch();

  Stream<Word?> watch(int id) =>
      (db.select(db.words)..where((w) => w.id.equals(id))).watchSingleOrNull();

  /// Kata dari semua pembelajaran, untuk pencarian.
  Stream<List<Word>> watchAll() => (db.select(
    db.words,
  )..orderBy([(w) => OrderingTerm.asc(w.fileOrder)])).watch();

  Future<List<Word>> byCourse(int courseId) =>
      (db.select(db.words)
            ..where((w) => w.courseId.equals(courseId))
            ..orderBy([(w) => OrderingTerm.asc(w.fileOrder)]))
          .get();

  Future<Word?> get(int id) =>
      (db.select(db.words)..where((w) => w.id.equals(id))).getSingleOrNull();

  Future<List<Word>> byIds(List<int> ids) async {
    if (ids.isEmpty) return [];
    final rows = await (db.select(
      db.words,
    )..where((w) => w.id.isIn(ids))).get();
    final map = {for (final w in rows) w.id: w};
    return [
      for (final id in ids)
        if (map[id] != null) map[id]!,
    ];
  }

  Future<int> _nextOrder(int courseId) async {
    final max = db.words.fileOrder.max();
    final q = db.selectOnly(db.words)
      ..addColumns([max])
      ..where(db.words.courseId.equals(courseId));
    final v = await q.map((r) => r.read(max)).getSingle();
    return (v ?? 0) + 1;
  }

  /// Kata yang sudah ada, per pasangan Indonesia–asing.
  Future<Map<String, WordData>> existingPairs(int courseId) async {
    final rows = await byCourse(courseId);
    return {for (final w in rows) pairKey(w.indonesian, w.foreign): w.data};
  }

  /// Nama kategori yang sudah dipakai, sesuai urutan kemunculannya.
  Future<List<String>> categories(int courseId) async => [
    for (final g in groupByCategory(
      await byCourse(courseId),
      (w) => w.category,
    ))
      if (g.name.isNotEmpty) g.name,
  ];

  Future<int> add(int courseId, WordDraft d) async {
    final order = await _nextOrder(courseId);
    return db
        .into(db.words)
        .insert(
          WordsCompanion.insert(
            courseId: courseId,
            fileOrder: order,
            indonesian: d.indonesian.trim(),
            foreign: d.foreign.trim(),
            reading: Value(d.reading.trim()),
            example: Value(d.example.trim()),
            exampleMeaning: Value(d.exampleMeaning.trim()),
            mnemonic: Value(d.mnemonic.trim()),
            note: Value(d.note.trim()),
            category: Value(cleanCategory(d.category)),
          ),
        );
  }

  /// Menambahkan banyak kata ke akhir. Kata lama dan progresnya tetap.
  Future<void> addAll(int courseId, List<WordDraft> drafts) async {
    await db.transaction(() async {
      var order = await _nextOrder(courseId);
      await db.batch((b) {
        for (final d in drafts) {
          b.insert(
            db.words,
            WordsCompanion.insert(
              courseId: courseId,
              fileOrder: order++,
              indonesian: d.indonesian.trim(),
              foreign: d.foreign.trim(),
              reading: Value(d.reading.trim()),
              example: Value(d.example.trim()),
              exampleMeaning: Value(d.exampleMeaning.trim()),
              mnemonic: Value(d.mnemonic.trim()),
              note: Value(d.note.trim()),
              category: Value(cleanCategory(d.category)),
            ),
          );
        }
      });
    });
  }

  /// Simpan hasil impor sekaligus: kata baru dan pembaruan kata lama.
  Future<void> applyImport(
    int courseId,
    List<WordDraft> added,
    List<WordUpdate> updates,
  ) => db.transaction(() async {
    for (final u in updates) {
      await updateContent(u.wordId, u.draft);
    }
    if (added.isNotEmpty) await addAll(courseId, added);
  });

  Future<void> updateContent(int id, WordDraft d) =>
      (db.update(db.words)..where((w) => w.id.equals(id))).write(
        WordsCompanion(
          indonesian: Value(d.indonesian.trim()),
          foreign: Value(d.foreign.trim()),
          reading: Value(d.reading.trim()),
          example: Value(d.example.trim()),
          exampleMeaning: Value(d.exampleMeaning.trim()),
          mnemonic: Value(d.mnemonic.trim()),
          note: Value(d.note.trim()),
          category: Value(cleanCategory(d.category)),
        ),
      );

  Future<void> setMnemonic(int id, String text) =>
      (db.update(db.words)..where((w) => w.id.equals(id))).write(
        WordsCompanion(mnemonic: Value(text.trim())),
      );

  Future<void> setStarred(int id, bool on) => (db.update(
    db.words,
  )..where((w) => w.id.equals(id))).write(WordsCompanion(starred: Value(on)));

  /// Id semua kata berbintang, dari semua pembelajaran.
  Stream<Set<int>> watchStarred() {
    final q = db.selectOnly(db.words)
      ..addColumns([db.words.id])
      ..where(db.words.starred.equals(true));
    return q.map((r) => r.read(db.words.id)!).watch().map((ids) => ids.toSet());
  }

  Future<void> delete(int id) =>
      (db.delete(db.words)..where((w) => w.id.equals(id))).go();

  Future<void> saveProgress(int id, WordProgress p) =>
      (db.update(db.words)..where((w) => w.id.equals(id))).write(
        WordsCompanion(
          memorized: Value(p.memorized),
          level: Value(p.level),
          memorizedAt: Value(p.memorizedAt),
          lastReviewedAt: Value(p.lastReviewedAt),
          nextReviewAt: Value(p.nextReviewAt),
        ),
      );

  /// Kata Belum Hafal untuk Hafalin: acak atau urut file.
  Future<List<int>> pickUnlearned(
    int courseId,
    int count, {
    required bool random,
    Random? rng,
    Set<int> exclude = const {},
  }) async {
    final rows =
        await (db.select(db.words)
              ..where(
                (w) => w.courseId.equals(courseId) & w.memorized.equals(false),
              )
              ..orderBy([(w) => OrderingTerm.asc(w.fileOrder)]))
            .get();
    final ids = rows
        .map((w) => w.id)
        .where((i) => !exclude.contains(i))
        .toList();
    if (random) ids.shuffle(rng ?? Random());
    return ids.take(count).toList();
  }

  Future<int> unlearnedCount(int courseId) async {
    final c = db.words.id.count();
    final q = db.selectOnly(db.words)
      ..addColumns([c])
      ..where(
        db.words.courseId.equals(courseId) & db.words.memorized.equals(false),
      );
    return q.map((r) => r.read(c) ?? 0).getSingle();
  }

  Future<List<Word>> memorized({int? courseId}) {
    final q = db.select(db.words)..where((w) => w.memorized.equals(true));
    if (courseId != null) q.where((w) => w.courseId.equals(courseId));
    return q.get();
  }

  /// Jumlah kata hafal dan jumlah semua kata.
  Future<({int memorized, int total})> counts({int? courseId}) async {
    final total = db.words.id.count();
    final memorized = db.words.id.count(
      filter: db.words.memorized.equals(true),
    );
    final q = db.selectOnly(db.words)..addColumns([total, memorized]);
    if (courseId != null) q.where(db.words.courseId.equals(courseId));
    final row = await q.getSingle();
    return (memorized: row.read(memorized) ?? 0, total: row.read(total) ?? 0);
  }

  /// Kata yang waktunya diulas.
  Future<List<DueWord>> due(DateTime now, {int? courseId}) async {
    final q = db.select(db.words)
      ..where(
        (w) =>
            w.memorized.equals(true) &
            w.nextReviewAt.isSmallerOrEqualValue(now),
      );
    if (courseId != null) q.where((w) => w.courseId.equals(courseId));
    final rows = await q.get();
    return [for (final w in rows) DueWord(w.id, w.courseId, w.nextReviewAt!)];
  }
}

extension GrammarTopicX on GrammarTopic {
  GrammarDraft get draft => GrammarDraft(
    title: title,
    explanation: explanation,
    examples: tryDecodeExamples(examples) ?? const [],
    level: level,
    category: category,
    questions: tryDecodeQuestions(questions) ?? const [],
  );
}

/// Materi grammar. Tidak berhubungan dengan status hafal.
class GrammarRepository {
  GrammarRepository(this.db);
  final AppDatabase db;

  SimpleSelectStatement<$GrammarTopicsTable, GrammarTopic> _of(int courseId) =>
      db.select(db.grammarTopics)
        ..where((g) => g.courseId.equals(courseId))
        ..orderBy([
          (g) => OrderingTerm.asc(g.fileOrder),
          (g) => OrderingTerm.asc(g.id),
        ]);

  Stream<List<GrammarTopic>> watchByCourse(int courseId) =>
      _of(courseId).watch();

  Future<List<GrammarTopic>> byCourse(int courseId) => _of(courseId).get();

  GrammarTopicsCompanion _content(GrammarDraft d) => GrammarTopicsCompanion(
    title: Value(cleanCategory(d.title)),
    explanation: Value(d.explanation.trim()),
    examples: Value(encodeExamples(d.examples)),
    level: Value(cleanLevel(d.level)),
    category: Value(cleanCategory(d.category)),
    questions: Value(encodeQuestions(d.questions)),
  );

  /// Menambahkan materi ke akhir daftar.
  Future<void> addAll(int courseId, List<GrammarDraft> drafts) =>
      db.transaction(() async {
        final last = (await byCourse(courseId)).lastOrNull?.fileOrder ?? 0;
        await db.batch((b) {
          for (final (i, d) in drafts.indexed) {
            b.insert(
              db.grammarTopics,
              _content(d).copyWith(
                courseId: Value(courseId),
                fileOrder: Value(last + 1 + i),
              ),
            );
          }
        });
      });

  Future<void> update(int id, GrammarDraft d) => (db.update(
    db.grammarTopics,
  )..where((g) => g.id.equals(id))).write(_content(d));

  Future<void> delete(int id) =>
      (db.delete(db.grammarTopics)..where((g) => g.id.equals(id))).go();

  /// Simpan hasil impor sekaligus: materi baru dan pembaruan materi lama.
  Future<void> applyImport(
    int courseId,
    List<GrammarDraft> added,
    List<({int id, GrammarDraft draft})> updates,
  ) => db.transaction(() async {
    for (final u in updates) {
      await update(u.id, u.draft);
    }
    if (added.isNotEmpty) await addAll(courseId, added);
  });
}

extension ConversationX on Conversation {
  ConversationDraft get draft => ConversationDraft(
    title: title,
    situation: situation,
    level: level,
    category: category,
    lines: tryDecodeLines(lines) ?? const [],
  );
}

/// Contoh percakapan. Tidak berhubungan dengan status hafal.
class ConversationRepository {
  ConversationRepository(this.db);
  final AppDatabase db;

  SimpleSelectStatement<$ConversationsTable, Conversation> _of(int courseId) =>
      db.select(db.conversations)
        ..where((x) => x.courseId.equals(courseId))
        ..orderBy([
          (x) => OrderingTerm.asc(x.fileOrder),
          (x) => OrderingTerm.asc(x.id),
        ]);

  Stream<List<Conversation>> watchByCourse(int courseId) =>
      _of(courseId).watch();

  Future<List<Conversation>> byCourse(int courseId) => _of(courseId).get();

  ConversationsCompanion _content(ConversationDraft d) =>
      ConversationsCompanion(
        title: Value(cleanCategory(d.title)),
        situation: Value(d.situation.trim()),
        level: Value(cleanLevel(d.level)),
        category: Value(cleanCategory(d.category)),
        lines: Value(encodeLines(d.lines)),
      );

  /// Menambahkan percakapan ke akhir daftar.
  Future<void> addAll(int courseId, List<ConversationDraft> drafts) =>
      db.transaction(() async {
        final last = (await byCourse(courseId)).lastOrNull?.fileOrder ?? 0;
        await db.batch((b) {
          for (final (i, d) in drafts.indexed) {
            b.insert(
              db.conversations,
              _content(d).copyWith(
                courseId: Value(courseId),
                fileOrder: Value(last + 1 + i),
              ),
            );
          }
        });
      });

  Future<void> update(int id, ConversationDraft d) => (db.update(
    db.conversations,
  )..where((x) => x.id.equals(id))).write(_content(d));

  Future<void> delete(int id) =>
      (db.delete(db.conversations)..where((x) => x.id.equals(id))).go();

  Future<void> applyImport(
    int courseId,
    List<ConversationDraft> added,
    List<({int id, ConversationDraft draft})> updates,
  ) => db.transaction(() async {
    for (final u in updates) {
      await update(u.id, u.draft);
    }
    if (added.isNotEmpty) await addAll(courseId, added);
  });
}

class SessionRepository {
  SessionRepository(this.db);
  final AppDatabase db;

  Future<StudySession?> get(int id) => (db.select(
    db.studySessions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  /// Mulai sesi baru. Sesi aktif sejenis di pembelajaran yang sama ditinggal;
  /// jenis lain tetap bisa dilanjutkan. Sesi yang tidak [resumable] (Kilat)
  /// tidak pernah ditawarkan untuk dilanjutkan.
  Future<int> create({
    required int? courseId,
    required SessionKind kind,
    required CardMode mode,
    required Direction direction,
    required SessionOptions options,
    required SessionState state,
    required DateTime now,
    bool resumable = true,
  }) async {
    return db.transaction(() async {
      if (courseId != null && resumable) {
        await (db.update(db.studySessions)..where(
              (s) =>
                  s.courseId.equals(courseId) &
                  s.kind.equals(kind.id) &
                  s.status.equals('aktif'),
            ))
            .write(const StudySessionsCompanion(status: Value('ditinggal')));
      }
      return db
          .into(db.studySessions)
          .insert(
            StudySessionsCompanion.insert(
              courseId: Value(courseId),
              kind: kind.id,
              mode: mode.id,
              direction: direction.id,
              options: Value(jsonEncode(options.toJson())),
              state: jsonEncode(state.toJson()),
              startedAt: now,
              status: Value(
                state.phase == SessionPhase.done
                    ? 'selesai'
                    : (resumable ? 'aktif' : 'ditinggal'),
              ),
            ),
          );
    });
  }

  /// Simpan otomatis setiap selesai satu kartu.
  Future<void> saveState(
    int id,
    SessionState state, {
    int addActiveMs = 0,
    DateTime? now,
  }) async {
    final done = state.phase == SessionPhase.done;
    await db.customUpdate(
      'UPDATE study_sessions SET state = ?, active_ms = active_ms + ?, '
      'status = CASE WHEN ? THEN \'selesai\' ELSE status END, '
      'ended_at = CASE WHEN ? THEN ? ELSE ended_at END WHERE id = ?',
      variables: [
        Variable.withString(jsonEncode(state.toJson())),
        Variable.withInt(addActiveMs),
        Variable.withBool(done),
        Variable.withBool(done),
        Variable.withDateTime(now ?? DateTime.now()),
        Variable.withInt(id),
      ],
      updates: {db.studySessions},
    );
  }

  /// Sesi yang belum selesai untuk sebuah pembelajaran, terbaru dulu. Sesi
  /// Kilat dari versi lama dilewati karena tidak bisa dilanjutkan.
  Stream<List<StudySession>> watchActive(int courseId) =>
      (db.select(db.studySessions)
            ..where(
              (s) =>
                  s.courseId.equals(courseId) &
                  s.status.equals('aktif') &
                  s.options.like('%"practice":"kilat"%').not(),
            )
            ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]))
          .watch();
}

class LogRepository {
  LogRepository(this.db);
  final AppDatabase db;

  Future<void> addAnswer({
    required int wordId,
    required int courseId,
    required int? sessionId,
    required DateTime at,
    required AnswerContext context,
    required CardMode mode,
    required Direction direction,
    required bool firstAttempt,
    required AnswerResult result,
    required bool usedHint,
    bool wasDue = false,
    int? confusedWith,
    int activeMs = 0,
  }) => db
      .into(db.answerLogs)
      .insert(
        AnswerLogsCompanion.insert(
          wordId: wordId,
          courseId: courseId,
          sessionId: Value(sessionId),
          at: at,
          context: context.id,
          mode: mode.id,
          direction: direction.id,
          firstAttempt: firstAttempt,
          result: result.id,
          usedHint: usedHint,
          wasDue: Value(wasDue),
          confusedWith: Value(confusedWith),
          activeMs: Value(activeMs),
        ),
      );

  Future<void> addStatus({
    required int wordId,
    required int courseId,
    required DateTime at,
    required bool up,
  }) => db
      .into(db.statusLogs)
      .insert(
        StatusLogsCompanion.insert(
          wordId: wordId,
          courseId: courseId,
          at: at,
          up: up,
        ),
      );

  LogEntry _entry(AnswerLog l) => LogEntry(
    wordId: l.wordId,
    at: l.at,
    context: AnswerContext.fromId(l.context),
    mode: CardMode.fromId(l.mode),
    firstAttempt: l.firstAttempt,
    result: AnswerResult.fromId(l.result),
    usedHint: l.usedHint,
    wasDue: l.wasDue,
  );

  Future<List<LogEntry>> answers({int? courseId, DateTime? since}) async {
    final q = db.select(db.answerLogs);
    if (courseId != null) q.where((l) => l.courseId.equals(courseId));
    if (since != null) q.where((l) => l.at.isBiggerOrEqualValue(since));
    q.orderBy([(l) => OrderingTerm.asc(l.at)]);
    return (await q.get()).map(_entry).toList();
  }

  /// Jawaban percobaan pertama (tanpa Kartu Bolak-Balik), urut dari yang
  /// terlama, untuk mencari kata yang tertukar.
  Future<List<ConfusionLog>> confusionLogs(int courseId) async {
    final rows =
        await (db.select(db.answerLogs)
              ..where(
                (l) =>
                    l.courseId.equals(courseId) &
                    l.firstAttempt.equals(true) &
                    l.mode.equals(CardMode.bolak.id).not(),
              )
              ..orderBy([
                (l) => OrderingTerm.asc(l.at),
                (l) => OrderingTerm.asc(l.id),
              ]))
            .get();
    return [
      for (final l in rows)
        ConfusionLog(l.wordId, AnswerResult.fromId(l.result), l.confusedWith),
    ];
  }

  Future<List<StatusEntry>> statuses({int? courseId}) async {
    final q = db.select(db.statusLogs);
    if (courseId != null) q.where((l) => l.courseId.equals(courseId));
    q.orderBy([(l) => OrderingTerm.asc(l.at)]);
    return [for (final s in await q.get()) StatusEntry(s.wordId, s.at, s.up)];
  }

  /// Jawaban percobaan pertama terbaru per kata (tanpa Kartu Bolak-Balik),
  /// urut dari yang terbaru, maksimal [perWord].
  Future<Map<int, List<AnswerResult>>> recentFirstAttempts(
    int courseId, {
    int perWord = 10,
  }) async {
    final rows =
        await (db.select(db.answerLogs)
              ..where(
                (l) =>
                    l.courseId.equals(courseId) &
                    l.firstAttempt.equals(true) &
                    l.mode.equals(CardMode.bolak.id).not(),
              )
              ..orderBy([
                (l) => OrderingTerm.desc(l.at),
                (l) => OrderingTerm.desc(l.id),
              ]))
            .get();
    final out = <int, List<AnswerResult>>{};
    for (final r in rows) {
      final list = out.putIfAbsent(r.wordId, () => []);
      if (list.length < perWord) list.add(AnswerResult.fromId(r.result));
    }
    return out;
  }

  /// Berapa kali kata ini gagal diulas berturut-turut sejak [since] (saat
  /// terakhir masuk Sudah Hafal). Jawaban benar mengulang hitungan dari nol;
  /// "hampir" tidak dihitung ke mana pun.
  Future<int> consecutiveReviewMisses(int wordId, {DateTime? since}) async {
    final reviewIds = [
      for (final c in AnswerContext.values)
        if (c.isReview) c.id,
    ];
    final q = db.select(db.answerLogs)
      ..where(
        (l) =>
            l.wordId.equals(wordId) &
            l.firstAttempt.equals(true) &
            l.context.isIn(reviewIds),
      )
      ..orderBy([
        (l) => OrderingTerm.desc(l.at),
        (l) => OrderingTerm.desc(l.id),
      ]);
    if (since != null) q.where((l) => l.at.isBiggerOrEqualValue(since));
    var misses = 0;
    for (final l in await q.get()) {
      final result = AnswerResult.fromId(l.result);
      if (StatusRules.isReviewMiss(result, usedHint: l.usedHint)) {
        misses++;
      } else if (result == AnswerResult.benar) {
        break;
      }
    }
    return misses;
  }
}

class SettingsRepository {
  SettingsRepository(this.db);
  final AppDatabase db;

  Future<Map<String, String>> all() async => {
    for (final s in await db.select(db.appSettings).get()) s.key: s.value,
  };

  Future<void> set(String key, String value) => db
      .into(db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );
}
