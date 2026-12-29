import 'dart:math';

import 'package:drift/drift.dart';

import '../domain/import_parser.dart';
import '../domain/sync_record.dart';
import '../domain/text_utils.dart';
import 'database.dart';

/// Isi yang siap dikirim, beserta catatan untuk menandainya terkirim.
class SyncOutgoing {
  const SyncOutgoing(this.record, {this.rev, this.logIds = const []});
  final SyncRecord record;

  /// Nomor perubahan saat dibaca. Kalau berubah lagi selagi dikirim, isinya
  /// dikirim ulang.
  final int? rev;
  final List<int> logIds;
}

class _Entry {
  _Entry(this.uid, this.id, this.ct, this.pt, this.gone);
  final String uid;
  int? id;
  int ct;
  int pt;
  bool gone;
}

/// Catatan sinkron di samping data. Tabelnya baru dibuat saat perangkat
/// disambungkan dan dibuang saat diputus; tabel data tidak pernah diubah.
///
/// Perubahan dicatat oleh trigger, jadi semua cara mengubah data ikut
/// terkirim tanpa kode tambahan di halaman.
class SyncStore {
  SyncStore(this.db);
  final AppDatabase db;

  /// Jawaban per kiriman riwayat.
  static const logChunk = 100;

  static const _now =
      "CAST((julianday('now') - 2440587.5) * 86400000 AS INTEGER)";
  static const _local =
      "NOT EXISTS (SELECT 1 FROM sync_state WHERE k = 'apply')";

  static String _onUpdate(String name, String table, String t, String columns,
          String time) =>
      'CREATE TRIGGER IF NOT EXISTS sync_$name AFTER UPDATE OF $columns '
      'ON $table WHEN $_local BEGIN '
      'UPDATE sync_map SET $time = $_now, rev = rev + 1 '
      "WHERE t = '$t' AND id = NEW.id; END";

  static String _onDelete(String table, String t) =>
      'CREATE TRIGGER IF NOT EXISTS sync_${t}_hapus AFTER DELETE ON $table '
      'BEGIN UPDATE sync_map SET gone = 1, id = NULL, '
      'rev = rev + (CASE WHEN $_local THEN 1 ELSE 0 END) '
      "WHERE t = '$t' AND id = OLD.id; END";

  static String _onRecord(String event) =>
      'CREATE TRIGGER IF NOT EXISTS sync_kilat_${event.toLowerCase()} '
      'AFTER $event ON kilat_records WHEN $_local BEGIN '
      'UPDATE sync_map SET rev = rev + 1 '
      "WHERE t = 'c' AND id = NEW.course_id; END";

  static final schema = <String>[
    'CREATE TABLE IF NOT EXISTS sync_state '
        '(k TEXT NOT NULL PRIMARY KEY, v TEXT NOT NULL)',
    // ct = waktu isi diubah, pt = waktu progres diubah. Belum terkirim kalau
    // sent < rev. Yang dihapus tetap dicatat supaya tidak muncul lagi.
    'CREATE TABLE IF NOT EXISTS sync_map (t TEXT NOT NULL, id INTEGER, '
        'uid TEXT NOT NULL, parent TEXT, ct INTEGER NOT NULL DEFAULT 0, '
        'pt INTEGER NOT NULL DEFAULT 0, rev INTEGER NOT NULL DEFAULT 1, '
        'sent INTEGER NOT NULL DEFAULT 0, gone INTEGER NOT NULL DEFAULT 0, '
        'PRIMARY KEY (t, uid))',
    'CREATE UNIQUE INDEX IF NOT EXISTS sync_map_id ON sync_map (t, id)',
    'CREATE TABLE IF NOT EXISTS sync_logs '
        '(t TEXT NOT NULL, id INTEGER NOT NULL, PRIMARY KEY (t, id))',
    _onUpdate('c_isi', 'courses', 'c', 'name, language, custom_chars', 'ct'),
    _onUpdate(
      'w_isi',
      'words',
      'w',
      'file_order, indonesian, foreign_word, reading, example, '
          'example_meaning, mnemonic, note, category, starred',
      'ct',
    ),
    _onUpdate(
      'w_progres',
      'words',
      'w',
      'memorized, level, memorized_at, last_reviewed_at, next_review_at',
      'pt',
    ),
    _onUpdate(
      'g_isi',
      'grammar_topics',
      'g',
      'file_order, title, explanation, examples, level, category, questions',
      'ct',
    ),
    _onUpdate(
      't_isi',
      'conversations',
      't',
      'file_order, title, situation, level, category, lines',
      'ct',
    ),
    _onDelete('courses', 'c'),
    _onDelete('words', 'w'),
    _onDelete('grammar_topics', 'g'),
    _onDelete('conversations', 't'),
    _onRecord('INSERT'),
    _onRecord('UPDATE'),
  ];

  // ------------------------------------------------------------ Sambungan

  Future<List<QueryRow>> _rows(String sql, [List<Object?> args = const []]) =>
      db
          .customSelect(sql, variables: [for (final a in args) Variable(a)])
          .get();

  Future<bool> get connected async => (await _rows(
    "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'sync_state'",
  )).isNotEmpty;

  Future<String?> read(String key) async => (await _rows(
    'SELECT v FROM sync_state WHERE k = ?',
    [key],
  )).firstOrNull?.read<String>('v');

  Future<void> write(String key, String value) => db.customStatement(
    'INSERT INTO sync_state (k, v) VALUES (?, ?) '
    'ON CONFLICT (k) DO UPDATE SET v = excluded.v',
    [key, value],
  );

  Future<void> connect(String link) => db.transaction(() async {
    for (final s in schema) {
      await db.customStatement(s);
    }
    await write('link', link);
    await write('n', '0');
  });

  /// Buang semua catatan sinkron. Data belajar tidak disentuh.
  Future<void> disconnect() => db.transaction(() async {
    final triggers = await _rows(
      "SELECT name FROM sqlite_master WHERE type = 'trigger' "
      "AND name LIKE 'sync\\_%' ESCAPE '\\'",
    );
    for (final r in triggers) {
      await db.customStatement('DROP TRIGGER ${r.read<String>('name')}');
    }
    for (final t in ['sync_logs', 'sync_map', 'sync_state']) {
      await db.customStatement('DROP TABLE IF EXISTS $t');
    }
  });

  Future<int> get position async => int.parse(await read('n') ?? '0');

  /// Server dipasang ulang dari kosong: kirim semuanya lagi.
  Future<void> resend() => db.transaction(() async {
    await db.customStatement('UPDATE sync_map SET sent = 0');
    await db.customStatement('DELETE FROM sync_logs');
    await write('n', '0');
  });

  // ---------------------------------------------------------- Catatan isi

  Future<Map<String, _Entry>> _entries(SyncType type) async => {
    for (final r in await _rows('SELECT * FROM sync_map WHERE t = ?', [
      type.id,
    ]))
      r.read<String>('uid'): _Entry(
        r.read<String>('uid'),
        r.readNullable<int>('id'),
        r.read<int>('ct'),
        r.read<int>('pt'),
        r.read<int>('gone') == 1,
      ),
  };

  Future<void> _add(
    SyncType type,
    String uid,
    int? id, {
    String? parent,
    int ct = 0,
    int pt = 0,
    bool sent = false,
    bool gone = false,
  }) => db.customStatement(
    'INSERT INTO sync_map (t, id, uid, parent, ct, pt, rev, sent, gone) '
    'VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?)',
    [type.id, id, uid, parent, ct, pt, sent ? 1 : 0, gone ? 1 : 0],
  );

  Future<void> _mark(
    SyncType type,
    String uid, {
    required int ct,
    required int pt,
    required bool sent,
  }) => db.customStatement(
    'UPDATE sync_map SET ct = ?, pt = ?, '
    '${sent ? 'sent = rev' : 'rev = rev + 1'} WHERE t = ? AND uid = ?',
    [ct, pt, type.id, uid],
  );

  static int _ms(DateTime? d) => d?.millisecondsSinceEpoch ?? 0;
  static int? _msOrNull(DateTime? d) => d?.millisecondsSinceEpoch;
  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.fromMillisecondsSinceEpoch((v as num).toInt());

  static int _progressTime(Word w) =>
      max(_ms(w.memorizedAt), _ms(w.lastReviewedAt));

  static const _tables = {
    SyncType.course: 'courses',
    SyncType.word: 'words',
    SyncType.grammar: 'grammar_topics',
    SyncType.talk: 'conversations',
  };

  /// Ada isi yang belum punya id unik.
  Future<bool> _hasNew() async {
    final parts = [
      for (final MapEntry(key: type, value: table) in _tables.entries)
        'SELECT 1 FROM $table x WHERE NOT EXISTS (SELECT 1 FROM sync_map m '
            "WHERE m.t = '${type.id}' AND m.id = x.id)",
    ];
    return (await _rows('${parts.join(' UNION ALL ')} LIMIT 1')).isNotEmpty;
  }

  /// Beri id unik pada isi yang belum punya, termasuk yang baru dibuat.
  Future<void> register() => db.transaction(() async {
    // Biasanya tidak ada yang baru, jadi tidak perlu membaca semua kata.
    if (!await _hasNew()) return;
    final courses = await _entries(SyncType.course);
    final used = courses.keys.toSet();
    final uidOf = {
      for (final e in courses.values)
        if (e.id != null) e.id!: e.uid,
    };
    for (final c in await db.select(db.courses).get()) {
      if (uidOf.containsKey(c.id)) continue;
      final uid = freeUid(courseUid(c.name, c.language), used);
      used.add(uid);
      uidOf[c.id] = uid;
      await _add(SyncType.course, uid, c.id);
    }

    Future<void> children<T>(
      SyncType type,
      Future<List<T>> Function() rows, {
      required int Function(T) id,
      required int Function(T) course,
      required String Function(T, String course) uid,
      int Function(T)? pt,
    }) async {
      final map = await _entries(type);
      final used = map.keys.toSet();
      final known = {for (final e in map.values) e.id};
      for (final x in await rows()) {
        if (known.contains(id(x))) continue;
        final parent = uidOf[course(x)]!;
        final u = freeUid(uid(x, parent), used);
        used.add(u);
        await _add(type, u, id(x), parent: parent, pt: pt?.call(x) ?? 0);
      }
    }

    await children<Word>(
      SyncType.word,
      () => (db.select(
        db.words,
      )..orderBy([(w) => OrderingTerm.asc(w.id)])).get(),
      id: (w) => w.id,
      course: (w) => w.courseId,
      uid: (w, c) => wordUid(c, w.indonesian, w.foreign),
      pt: _progressTime,
    );
    await children<GrammarTopic>(
      SyncType.grammar,
      () => (db.select(
        db.grammarTopics,
      )..orderBy([(g) => OrderingTerm.asc(g.id)])).get(),
      id: (g) => g.id,
      course: (g) => g.courseId,
      uid: (g, c) => titleUid(SyncType.grammar, c, g.title),
    );
    await children<Conversation>(
      SyncType.talk,
      () => (db.select(
        db.conversations,
      )..orderBy([(x) => OrderingTerm.asc(x.id)])).get(),
      id: (x) => x.id,
      course: (x) => x.courseId,
      uid: (x, c) => titleUid(SyncType.talk, c, x.title),
    );
  });

  // -------------------------------------------------------------- Pasang

  /// Pasang isi dari perangkat lain. Semuanya masuk atau tidak sama sekali.
  /// Mengembalikan true kalau ada data yang berubah.
  Future<bool> apply(List<SyncRecord> records, int position) =>
      db.transaction(() async {
        if (records.isNotEmpty) {
          await write('apply', '1');
          // Isi terakhir untuk nama yang sama yang berlaku.
          final latest = {for (final r in records) r.name: r};
          List<SyncRecord> of(String kind) => [
            for (final r in latest.values)
              if (r.kind == kind) r,
          ];
          await _applyCourses(of(SyncType.course.id));
          await _applyWords(of(SyncType.word.id));
          await _applyGrammar(of(SyncType.grammar.id));
          await _applyTalks(of(SyncType.talk.id));
          await _applyAnswers(of(syncAnswers));
          await _applyStatuses(of(syncStatuses));
          await db.customStatement("DELETE FROM sync_state WHERE k = 'apply'");
        }
        await write('n', '$position');
        return records.isNotEmpty;
      });

  /// Yang dihapus di satu perangkat hilang di semua perangkat.
  /// Mengembalikan isi yang masih perlu dipasang.
  Future<List<SyncRecord>> _deletions(
    SyncType type,
    List<SyncRecord> records,
    Map<String, _Entry> entries,
    Future<void> Function(int id) delete,
  ) async {
    final rest = <SyncRecord>[];
    for (final r in records) {
      final e = entries[r.uid];
      if (r.value != null) {
        // Sudah dihapus di sini: tidak dihidupkan lagi.
        if (e == null || !e.gone) rest.add(r);
        continue;
      }
      if (e == null) {
        await _add(type, r.uid, null, sent: true, gone: true);
        entries[r.uid] = _Entry(r.uid, null, 0, 0, true);
      } else {
        if (e.id != null) await delete(e.id!);
        e
          ..id = null
          ..gone = true;
        await _mark(type, r.uid, ct: e.ct, pt: e.pt, sent: true);
      }
    }
    return rest;
  }

  Future<void> _applyCourses(List<SyncRecord> records) async {
    if (records.isEmpty) return;
    final entries = await _entries(SyncType.course);
    final rest = await _deletions(
      SyncType.course,
      records,
      entries,
      (id) => (db.delete(db.courses)..where((c) => c.id.equals(id))).go(),
    );
    final known = {for (final e in entries.values) e.id};
    // Pembelajaran di sini yang belum pernah disinkronkan, untuk dicocokkan.
    final free = <String, Course>{};
    for (final c in await db.select(db.courses).get()) {
      if (!known.contains(c.id)) {
        free.putIfAbsent(courseUid(c.name, c.language), () => c);
      }
    }
    for (final r in rest) {
      final v = r.value!;
      final name = v['name']! as String;
      final language = v['lang']! as String;
      final chars = v['chars']! as String;
      final ct = (v['ct']! as num).toInt();
      var e = entries[r.uid];
      var localWins = false;
      int id;
      if (e == null) {
        final same = free.remove(courseUid(name, language));
        id =
            same?.id ??
            await db
                .into(db.courses)
                .insert(
                  CoursesCompanion.insert(
                    name: name,
                    language: language,
                    customChars: Value(chars),
                    createdAt: _date(v['at'])!,
                  ),
                );
        await _add(SyncType.course, r.uid, id, ct: ct, sent: true);
        e = entries[r.uid] = _Entry(r.uid, id, ct, 0, false);
      } else {
        id = e.id!;
        localWins = e.ct > ct;
      }
      if (!localWins) {
        await (db.update(db.courses)..where((c) => c.id.equals(id))).write(
          CoursesCompanion(
            name: Value(name),
            language: Value(language),
            customChars: Value(chars),
          ),
        );
        e.ct = ct;
      }
      // Rekor Kilat: yang tertinggi.
      final best = (v['best'] as num?)?.toInt() ?? 0;
      final mine = await (db.select(
        db.kilatRecords,
      )..where((k) => k.courseId.equals(id))).getSingleOrNull();
      if (best > (mine?.bestScore ?? 0)) {
        await db
            .into(db.kilatRecords)
            .insertOnConflictUpdate(
              KilatRecordsCompanion.insert(
                courseId: Value(id),
                bestScore: best,
                achievedAt: _date(v['bestAt'])!,
              ),
            );
      }
      await _mark(
        SyncType.course,
        r.uid,
        ct: e.ct,
        pt: 0,
        sent: !localWins && (mine?.bestScore ?? 0) <= best,
      );
    }
  }

  /// Id pembelajaran di sini per id uniknya.
  Future<Map<String, int>> _courseIds() async => {
    for (final e in (await _entries(SyncType.course)).values)
      if (e.id != null) e.uid: e.id!,
  };

  /// Kolom kosong dari perangkat lain tidak menghapus isi yang sudah ada saat
  /// dua kata yang sama pertama kali disatukan.
  static String _filled(String remote, String? local) =>
      remote.isEmpty ? local ?? '' : remote;

  Future<void> _applyWords(List<SyncRecord> records) async {
    if (records.isEmpty) return;
    final entries = await _entries(SyncType.word);
    final courseIds = await _courseIds();
    final rest = await _deletions(
      SyncType.word,
      records,
      entries,
      (id) => (db.delete(db.words)..where((w) => w.id.equals(id))).go(),
    );
    final known = {for (final e in entries.values) e.id};
    final free = <(int, String), Word>{};
    for (final w in await db.select(db.words).get()) {
      if (!known.contains(w.id)) {
        free.putIfAbsent((
          w.courseId,
          pairKey(w.indonesian, w.foreign),
        ), () => w);
      }
    }
    for (final r in rest) {
      final v = r.value!;
      final parent = v['c']! as String;
      final course = courseIds[parent];
      if (course == null) continue; // Pembelajarannya sudah dihapus.
      String s(String key) => v[key]! as String;
      final ct = (v['ct']! as num).toInt();
      final pt = (v['pt']! as num).toInt();
      final content = WordsCompanion(
        fileOrder: Value((v['order']! as num).toInt()),
        indonesian: Value(s('id')),
        foreign: Value(s('fo')),
        reading: Value(s('read')),
        example: Value(s('ex')),
        exampleMeaning: Value(s('exm')),
        mnemonic: Value(s('mn')),
        note: Value(s('note')),
        category: Value(s('cat')),
        starred: Value(v['star']! as bool),
      );
      final progress = WordsCompanion(
        memorized: Value(v['mem']! as bool),
        level: Value((v['lv']! as num).toInt()),
        memorizedAt: Value(_date(v['memAt'])),
        lastReviewedAt: Value(_date(v['revAt'])),
        nextReviewAt: Value(_date(v['nextAt'])),
      );
      final e = entries[r.uid];
      if (e == null) {
        final same = free.remove((course, pairKey(s('id'), s('fo'))));
        if (same == null) {
          final id = await db
              .into(db.words)
              .insert(
                content.copyWith(
                  courseId: Value(course),
                  memorized: progress.memorized,
                  level: progress.level,
                  memorizedAt: progress.memorizedAt,
                  lastReviewedAt: progress.lastReviewedAt,
                  nextReviewAt: progress.nextReviewAt,
                ),
              );
          await _add(
            SyncType.word,
            r.uid,
            id,
            parent: parent,
            ct: ct,
            pt: pt,
            sent: true,
          );
          continue;
        }
        // Kata yang sama sudah ada di sini: satukan.
        final merged = content.copyWith(
          reading: Value(_filled(s('read'), same.reading)),
          example: Value(_filled(s('ex'), same.example)),
          exampleMeaning: Value(
            s('ex').isEmpty || s('ex') == same.example
                ? _filled(s('exm'), same.exampleMeaning)
                : s('exm'),
          ),
          mnemonic: Value(_filled(s('mn'), same.mnemonic)),
          note: Value(_filled(s('note'), same.note)),
          category: Value(_filled(s('cat'), same.category)),
          starred: Value((v['star']! as bool) || same.starred),
        );
        final extra =
            merged.reading != content.reading ||
            merged.example != content.example ||
            merged.exampleMeaning != content.exampleMeaning ||
            merged.mnemonic != content.mnemonic ||
            merged.note != content.note ||
            merged.category != content.category ||
            merged.starred != content.starred;
        final mine = _progressTime(same);
        await _writeWord(same.id, merged);
        if (mine <= pt) await _writeWord(same.id, progress);
        await _add(SyncType.word, r.uid, same.id, parent: parent);
        await _mark(
          SyncType.word,
          r.uid,
          ct: extra ? ct + 1 : ct,
          pt: max(mine, pt),
          sent: !extra && mine <= pt,
        );
        continue;
      }
      final keepContent = e.ct > ct;
      final keepProgress = e.pt > pt;
      if (!keepContent) await _writeWord(e.id!, content);
      if (!keepProgress) await _writeWord(e.id!, progress);
      await _mark(
        SyncType.word,
        r.uid,
        ct: max(e.ct, ct),
        pt: max(e.pt, pt),
        sent: !keepContent && !keepProgress,
      );
    }
  }

  Future<void> _writeWord(int id, WordsCompanion w) =>
      (db.update(db.words)..where((x) => x.id.equals(id))).write(w);

  /// Grammar dan percakapan: isi terbaru yang dipakai.
  Future<void> _applyTitled(
    SyncType type,
    List<SyncRecord> records, {
    required Future<Map<int, ({int course, String title})>> Function() rows,
    required Future<void> Function(int id) delete,
    required Future<int> Function(int course, Map<String, Object?> v) insert,
    required Future<void> Function(int id, Map<String, Object?> v) update,
  }) async {
    if (records.isEmpty) return;
    final entries = await _entries(type);
    final courseIds = await _courseIds();
    final rest = await _deletions(type, records, entries, delete);
    final known = {for (final e in entries.values) e.id};
    final free = <(int, String), int>{};
    for (final x in (await rows()).entries) {
      if (!known.contains(x.key)) {
        free.putIfAbsent((
          x.value.course,
          normalizeAnswer(x.value.title),
        ), () => x.key);
      }
    }
    for (final r in rest) {
      final v = r.value!;
      final parent = v['c']! as String;
      final course = courseIds[parent];
      if (course == null) continue;
      final ct = (v['ct']! as num).toInt();
      final e = entries[r.uid];
      if (e == null) {
        final same = free.remove((
          course,
          normalizeAnswer(v['title']! as String),
        ));
        if (same != null) await update(same, v);
        final id = same ?? await insert(course, v);
        await _add(type, r.uid, id, parent: parent, ct: ct, sent: true);
        continue;
      }
      final keep = e.ct > ct;
      if (!keep) await update(e.id!, v);
      await _mark(type, r.uid, ct: max(e.ct, ct), pt: 0, sent: !keep);
    }
  }

  Future<void> _applyGrammar(List<SyncRecord> records) {
    GrammarTopicsCompanion content(Map<String, Object?> v) =>
        GrammarTopicsCompanion(
          fileOrder: Value((v['order']! as num).toInt()),
          title: Value(v['title']! as String),
          explanation: Value(v['text']! as String),
          examples: Value(v['ex']! as String),
          level: Value(v['lv']! as String),
          category: Value(v['cat']! as String),
          questions: Value(v['q']! as String),
        );
    return _applyTitled(
      SyncType.grammar,
      records,
      rows: () async => {
        for (final g in await db.select(db.grammarTopics).get())
          g.id: (course: g.courseId, title: g.title),
      },
      delete: (id) =>
          (db.delete(db.grammarTopics)..where((g) => g.id.equals(id))).go(),
      insert: (course, v) => db
          .into(db.grammarTopics)
          .insert(content(v).copyWith(courseId: Value(course))),
      update: (id, v) => (db.update(
        db.grammarTopics,
      )..where((g) => g.id.equals(id))).write(content(v)),
    );
  }

  Future<void> _applyTalks(List<SyncRecord> records) {
    ConversationsCompanion content(Map<String, Object?> v) =>
        ConversationsCompanion(
          fileOrder: Value((v['order']! as num).toInt()),
          title: Value(v['title']! as String),
          situation: Value(v['text']! as String),
          level: Value(v['lv']! as String),
          category: Value(v['cat']! as String),
          lines: Value(v['lines']! as String),
        );
    return _applyTitled(
      SyncType.talk,
      records,
      rows: () async => {
        for (final x in await db.select(db.conversations).get())
          x.id: (course: x.courseId, title: x.title),
      },
      delete: (id) =>
          (db.delete(db.conversations)..where((x) => x.id.equals(id))).go(),
      insert: (course, v) => db
          .into(db.conversations)
          .insert(content(v).copyWith(courseId: Value(course))),
      update: (id, v) => (db.update(
        db.conversations,
      )..where((x) => x.id.equals(id))).write(content(v)),
    );
  }

  /// Kata di sini per id uniknya, beserta pembelajarannya.
  Future<Map<String, ({int id, int course})>> _wordIds() async => {
    for (final r in await _rows(
      'SELECT m.uid, w.id, w.course_id FROM sync_map m '
      "JOIN words w ON w.id = m.id WHERE m.t = 'w'",
    ))
      r.read<String>('uid'): (
        id: r.read<int>('id'),
        course: r.read<int>('course_id'),
      ),
  };

  Future<void> _logged(String t, int id) => db.customStatement(
    'INSERT OR IGNORE INTO sync_logs (t, id) VALUES (?, ?)',
    [t, id],
  );

  static List<List<Object?>> _logRows(List<SyncRecord> records) => [
    for (final r in records)
      for (final row in (r.value?['rows'] as List?) ?? const [])
        (row as List).cast<Object?>(),
  ];

  /// Riwayat digabung. Baris yang sudah ada di sini (misalnya karena kedua
  /// perangkat memakai cadangan yang sama) tidak dicatat dua kali.
  Future<void> _applyAnswers(List<SyncRecord> records) async {
    final rows = _logRows(records);
    if (rows.isEmpty) return;
    final words = await _wordIds();
    final times = [for (final r in rows) (r[1]! as num).toInt()];
    final have = <String, List<int>>{};
    final range = db.select(db.answerLogs)
      ..where(
        (l) => l.at.isBetweenValues(
          _date(times.reduce(min))!,
          _date(times.reduce(max))!,
        ),
      );
    String key(int word, int at, String mode, String direction, bool first,
            String result) =>
        '$word|$at|$mode|$direction|$first|$result';
    for (final l in await range.get()) {
      final k = key(
        l.wordId,
        _ms(l.at),
        l.mode,
        l.direction,
        l.firstAttempt,
        l.result,
      );
      have.putIfAbsent(k, () => []).add(l.id);
    }
    for (final (i, r) in rows.indexed) {
      final word = words[r[0]];
      if (word == null) continue;
      final mode = r[3]! as String;
      final direction = r[4]! as String;
      final first = r[5]! as bool;
      final result = r[6]! as String;
      final same = have[key(word.id, times[i], mode, direction, first, result)];
      if (same != null && same.isNotEmpty) {
        await _logged(syncAnswers, same.removeLast());
        continue;
      }
      final id = await db
          .into(db.answerLogs)
          .insert(
            AnswerLogsCompanion.insert(
              wordId: word.id,
              courseId: word.course,
              at: _date(r[1])!,
              context: r[2]! as String,
              mode: mode,
              direction: direction,
              firstAttempt: first,
              result: result,
              usedHint: r[7]! as bool,
              wasDue: Value(r[8]! as bool),
              confusedWith: Value(words[r[9]]?.id),
              activeMs: Value((r[10]! as num).toInt()),
            ),
          );
      await _logged(syncAnswers, id);
    }
  }

  Future<void> _applyStatuses(List<SyncRecord> records) async {
    final rows = _logRows(records);
    if (rows.isEmpty) return;
    final words = await _wordIds();
    final times = [for (final r in rows) (r[1]! as num).toInt()];
    final have = <String, List<int>>{};
    final range = db.select(db.statusLogs)
      ..where(
        (l) => l.at.isBetweenValues(
          _date(times.reduce(min))!,
          _date(times.reduce(max))!,
        ),
      );
    for (final l in await range.get()) {
      have
          .putIfAbsent('${l.wordId}|${_ms(l.at)}|${l.up}', () => [])
          .add(l.id);
    }
    for (final (i, r) in rows.indexed) {
      final word = words[r[0]];
      if (word == null) continue;
      final up = r[2]! as bool;
      final same = have['${word.id}|${times[i]}|$up'];
      if (same != null && same.isNotEmpty) {
        await _logged(syncStatuses, same.removeLast());
        continue;
      }
      final id = await db
          .into(db.statusLogs)
          .insert(
            StatusLogsCompanion.insert(
              wordId: word.id,
              courseId: word.course,
              at: _date(r[1])!,
              up: up,
            ),
          );
      await _logged(syncStatuses, id);
    }
  }

  // --------------------------------------------------------------- Kirim

  /// Isi yang belum terkirim, paling banyak [limit]. Pembelajaran lebih dulu,
  /// riwayat paling akhir. Kosong berarti semuanya sudah terkirim.
  Future<List<SyncOutgoing>> pending({int limit = 200}) async {
    // Isi pembelajaran yang dihapus tidak perlu dikirim satu per satu.
    await db.customStatement(
      'UPDATE sync_map SET sent = rev WHERE gone = 1 AND sent < rev '
      'AND parent IN '
      "(SELECT uid FROM sync_map WHERE t = 'c' AND gone = 1)",
    );
    final rows = await _rows(
      'SELECT * FROM sync_map WHERE sent < rev '
      "ORDER BY CASE t WHEN 'c' THEN 0 WHEN 'w' THEN 1 ELSE 2 END, rowid "
      'LIMIT ?',
      [limit],
    );
    final out = <SyncOutgoing>[];
    for (final type in SyncType.values) {
      final mine = [
        for (final r in rows)
          if (r.read<String>('t') == type.id) r,
      ];
      if (mine.isEmpty) continue;
      final ids = [for (final r in mine) ?r.readNullable<int>('id')];
      final values = await _values(type, ids);
      for (final r in mine) {
        final id = r.readNullable<int>('id');
        final value = values[id];
        out.add(
          SyncOutgoing(
            SyncRecord(
              '${type.id}/${r.read<String>('uid')}',
              value == null
                  ? null
                  : {
                      ...value,
                      if (type != SyncType.course)
                        'c': r.read<String>('parent'),
                      'ct': r.read<int>('ct'),
                      if (type == SyncType.word) 'pt': r.read<int>('pt'),
                    },
            ),
            rev: r.read<int>('rev'),
          ),
        );
      }
    }
    if (out.length < limit) out.addAll(await _answerChunks(limit - out.length));
    if (out.length < limit) out.addAll(await _statusChunks(limit - out.length));
    return out;
  }

  Future<Map<int, Map<String, Object?>>> _values(
    SyncType type,
    List<int> ids,
  ) async {
    switch (type) {
      case SyncType.course:
        final best = {
          for (final k in await (db.select(
            db.kilatRecords,
          )..where((k) => k.courseId.isIn(ids))).get())
            k.courseId: k,
        };
        return {
          for (final c in await (db.select(
            db.courses,
          )..where((c) => c.id.isIn(ids))).get())
            c.id: {
              'name': c.name,
              'lang': c.language,
              'chars': c.customChars,
              'at': _ms(c.createdAt),
              'best': best[c.id]?.bestScore,
              'bestAt': _msOrNull(best[c.id]?.achievedAt),
            },
        };
      case SyncType.word:
        return {
          for (final w in await (db.select(
            db.words,
          )..where((w) => w.id.isIn(ids))).get())
            w.id: {
              'order': w.fileOrder,
              'id': w.indonesian,
              'fo': w.foreign,
              'read': w.reading,
              'ex': w.example,
              'exm': w.exampleMeaning,
              'mn': w.mnemonic,
              'note': w.note,
              'cat': w.category,
              'star': w.starred,
              'mem': w.memorized,
              'lv': w.level,
              'memAt': _msOrNull(w.memorizedAt),
              'revAt': _msOrNull(w.lastReviewedAt),
              'nextAt': _msOrNull(w.nextReviewAt),
            },
        };
      case SyncType.grammar:
        return {
          for (final g in await (db.select(
            db.grammarTopics,
          )..where((g) => g.id.isIn(ids))).get())
            g.id: {
              'order': g.fileOrder,
              'title': g.title,
              'text': g.explanation,
              'ex': g.examples,
              'lv': g.level,
              'cat': g.category,
              'q': g.questions,
            },
        };
      case SyncType.talk:
        return {
          for (final x in await (db.select(
            db.conversations,
          )..where((x) => x.id.isIn(ids))).get())
            x.id: {
              'order': x.fileOrder,
              'title': x.title,
              'text': x.situation,
              'lv': x.level,
              'cat': x.category,
              'lines': x.lines,
            },
        };
    }
  }

  static final _random = Random.secure();
  static String _chunkId() => [
    for (var i = 0; i < 4; i++)
      _random.nextInt(1 << 30).toRadixString(36).padLeft(6, '0'),
  ].join();

  Iterable<SyncOutgoing> _chunks(
    String kind,
    List<({int id, List<Object?> row})> rows,
  ) sync* {
    for (var i = 0; i < rows.length; i += logChunk) {
      final part = rows.sublist(i, min(i + logChunk, rows.length));
      yield SyncOutgoing(
        SyncRecord('$kind/${_chunkId()}', {
          'rows': [for (final r in part) r.row],
        }),
        logIds: [for (final r in part) r.id],
      );
    }
  }

  Future<Iterable<SyncOutgoing>> _answerChunks(int limit) async {
    final rows = await db
        .customSelect(
          'SELECT l.*, m.uid AS word_uid, x.uid AS confused_uid '
          'FROM answer_logs l '
          "JOIN sync_map m ON m.t = 'w' AND m.id = l.word_id "
          "LEFT JOIN sync_map x ON x.t = 'w' AND x.id = l.confused_with "
          "LEFT JOIN sync_logs s ON s.t = '$syncAnswers' AND s.id = l.id "
          'WHERE s.id IS NULL ORDER BY l.id LIMIT ?',
          variables: [Variable.withInt(limit * logChunk)],
        )
        .get();
    return _chunks(syncAnswers, [
      for (final r in rows)
        if (db.answerLogs.map(r.data) case final l)
          (
            id: l.id,
            row: [
              r.read<String>('word_uid'),
              _ms(l.at),
              l.context,
              l.mode,
              l.direction,
              l.firstAttempt,
              l.result,
              l.usedHint,
              l.wasDue,
              r.readNullable<String>('confused_uid'),
              l.activeMs,
            ],
          ),
    ]);
  }

  Future<Iterable<SyncOutgoing>> _statusChunks(int limit) async {
    final rows = await db
        .customSelect(
          'SELECT l.*, m.uid AS word_uid FROM status_logs l '
          "JOIN sync_map m ON m.t = 'w' AND m.id = l.word_id "
          "LEFT JOIN sync_logs s ON s.t = '$syncStatuses' AND s.id = l.id "
          'WHERE s.id IS NULL ORDER BY l.id LIMIT ?',
          variables: [Variable.withInt(limit * logChunk)],
        )
        .get();
    return _chunks(syncStatuses, [
      for (final r in rows)
        if (db.statusLogs.map(r.data) case final l)
          (id: l.id, row: [r.read<String>('word_uid'), _ms(l.at), l.up]),
    ]);
  }

  /// Tandai terkirim, dan catat nomor urut terakhir di server.
  Future<void> markSent(List<SyncOutgoing> items, int position) =>
      db.transaction(() async {
        for (final x in items) {
          if (x.rev != null) {
            await db.customStatement(
              'UPDATE sync_map SET sent = ? WHERE t = ? AND uid = ?',
              [x.rev, x.record.kind, x.record.uid],
            );
          }
          for (final id in x.logIds) {
            await _logged(x.record.kind, id);
          }
        }
        await write('n', '$position');
      });
}
