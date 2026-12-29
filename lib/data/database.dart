import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../core/device.dart';

part 'database.g.dart';

/// Pembelajaran.
class Courses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get language => text()();

  /// Huruf khusus isian pengguna untuk bahasa "Lainnya".
  TextColumn get customChars => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
}

/// Kata. Jumlah salah tidak disimpan di sini, dihitung dari riwayat.
@TableIndex(name: 'words_course', columns: {#courseId})
@TableIndex(name: 'words_next_review', columns: {#memorized, #nextReviewAt})
class Words extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get fileOrder => integer()();
  TextColumn get indonesian => text()();
  TextColumn get foreign => text().named('foreign_word')();
  TextColumn get reading => text().withDefault(const Constant(''))();
  TextColumn get example => text().withDefault(const Constant(''))();

  /// Arti contoh kalimat (sejak skema 3).
  TextColumn get exampleMeaning => text().withDefault(const Constant(''))();
  TextColumn get mnemonic => text().withDefault(const Constant(''))();

  /// Penjelasan singkat (sejak skema 2).
  TextColumn get note => text().withDefault(const Constant(''))();

  /// Kelompok kata, misalnya "Hewan" (sejak skema 5).
  TextColumn get category => text().withDefault(const Constant(''))();

  /// Ditandai bintang oleh pengguna (sejak skema 4).
  BoolColumn get starred => boolean().withDefault(const Constant(false))();
  BoolColumn get memorized => boolean().withDefault(const Constant(false))();
  IntColumn get level => integer().withDefault(const Constant(0))();
  DateTimeColumn get memorizedAt => dateTime().nullable()();
  DateTimeColumn get lastReviewedAt => dateTime().nullable()();
  DateTimeColumn get nextReviewAt => dateTime().nullable()();
}

/// Sesi belajar. Isi antrean, posisi, dan hasil per kata ada di [state].
@TableIndex(name: 'sessions_course', columns: {#courseId, #status})
class StudySessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId => integer().nullable().references(
    Courses,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get kind => text()();
  TextColumn get mode => text()();
  TextColumn get direction => text()();
  TextColumn get options => text().withDefault(const Constant('{}'))();
  TextColumn get state => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get activeMs => integer().withDefault(const Constant(0))();

  /// aktif, selesai, atau ditinggal.
  TextColumn get status => text().withDefault(const Constant('aktif'))();
}

/// Riwayat jawaban.
@TableIndex(name: 'answers_word', columns: {#wordId, #at})
@TableIndex(name: 'answers_at', columns: {#at})
class AnswerLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get wordId =>
      integer().references(Words, #id, onDelete: KeyAction.cascade)();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get sessionId => integer().nullable().references(
    StudySessions,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get at => dateTime()();
  TextColumn get context => text()();
  TextColumn get mode => text()();
  TextColumn get direction => text()();
  BoolColumn get firstAttempt => boolean()();
  TextColumn get result => text()();
  BoolColumn get usedHint => boolean()();

  /// Ulasan yang memang sudah waktunya (untuk Daya ingat).
  BoolColumn get wasDue => boolean().withDefault(const Constant(false))();

  /// Kata lain yang dijawab untuk soal ini, kalau tertukar (sejak skema 4).
  /// Tanpa kunci asing: kata yang sudah terhapus cukup diabaikan.
  IntColumn get confusedWith => integer().nullable()();

  /// Waktu belajar aktif yang dihitung sampai jawaban ini.
  IntColumn get activeMs => integer().withDefault(const Constant(0))();
}

/// Riwayat status: naik atau turun.
@TableIndex(name: 'status_at', columns: {#at})
class StatusLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get wordId =>
      integer().references(Words, #id, onDelete: KeyAction.cascade)();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get at => dateTime()();
  BoolColumn get up => boolean()();
}

/// Rekor pribadi Kilat 60 Detik per pembelajaran.
class KilatRecords extends Table {
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get bestScore => integer()();
  DateTimeColumn get achievedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {courseId};
}

/// Materi grammar per pembelajaran (sejak skema 6).
class GrammarTopics extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get fileOrder => integer()();
  TextColumn get title => text()();
  TextColumn get explanation => text().withDefault(const Constant(''))();

  /// Contoh kalimat dan artinya sebagai JSON, lihat domain/grammar.dart.
  TextColumn get examples => text().withDefault(const Constant('[]'))();

  /// Level, kategori, dan soal pilihan sebagai JSON (sejak skema 7).
  TextColumn get level => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get questions => text().withDefault(const Constant('[]'))();
}

/// Contoh percakapan per pembelajaran (sejak skema 7).
class Conversations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get fileOrder => integer()();
  TextColumn get title => text()();
  TextColumn get situation => text().withDefault(const Constant(''))();
  TextColumn get level => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant(''))();

  /// Kalimatnya sebagai JSON, lihat domain/conversation.dart.
  TextColumn get lines => text().withDefault(const Constant('[]'))();
}

/// Pengaturan, disimpan di database supaya ikut tercadangkan.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Courses,
    Words,
    StudySessions,
    AnswerLogs,
    StatusLogs,
    KilatRecords,
    GrammarTopics,
    Conversations,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'hafalin',
      // Di HP tempatnya tidak boleh berubah. Di laptop disimpan di folder
      // aplikasi, bukan di Documents yang sering ikut OneDrive.
      native: isLaptop
          ? const DriftNativeOptions(
              databaseDirectory: getApplicationSupportDirectory,
            )
          : null,
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(words, words.note);
      if (from < 3) await m.addColumn(words, words.exampleMeaning);
      if (from < 4) {
        await m.addColumn(words, words.starred);
        await m.addColumn(answerLogs, answerLogs.confusedWith);
      }
      if (from < 5) await m.addColumn(words, words.category);
      if (from < 6) {
        await m.createTable(grammarTopics);
      } else if (from < 7) {
        await m.addColumn(grammarTopics, grammarTopics.level);
        await m.addColumn(grammarTopics, grammarTopics.category);
        await m.addColumn(grammarTopics, grammarTopics.questions);
      }
      if (from < 7) await m.createTable(conversations);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
