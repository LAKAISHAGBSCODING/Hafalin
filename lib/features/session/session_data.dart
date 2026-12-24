import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/language.dart';
import '../../domain/models.dart';
import '../../domain/session_engine.dart';
import '../../domain/word_view.dart';

/// Semua yang dibutuhkan layar sesi.
class SessionData {
  SessionData({
    required this.session,
    required this.course,
    required this.options,
    required this.state,
    required this.words,
    required this.rows,
    required this.requireArticle,
  });

  final StudySession session;
  final Course course;
  final SessionOptions options;
  final SessionState state;

  /// Semua kata di pembelajaran (untuk pengecoh dan aturan 8.4).
  final Map<int, WordData> words;
  final Map<int, Word> rows;
  final bool requireArticle;

  Language get language => Language.of(course.language);
  CardMode get mode => CardMode.fromId(session.mode);
  Direction get direction => Direction.fromId(session.direction);
  SessionKind get kind => SessionKind.fromId(session.kind);
  AnswerContext get context => options.context;
  bool get isKilat => options.practice == PracticeType.kilat;
  List<String> get specialChars => language.charsFor(course.customChars);

  /// Untuk arah Indonesia ke Bahasa Asing di mode Ketik, Cara Baca dan
  /// Contoh Kalimat yang ditampilkan dianggap Bantuan.
  bool get leakCountsAsHint =>
      mode == CardMode.ketik &&
      direction == Direction.idToForeign &&
      (options.showReading || options.showExample);
}

final sessionDataProvider = FutureProvider.autoDispose
    .family<SessionData, int>((ref, id) async {
      final session = await ref.read(sessionRepoProvider).get(id);
      if (session == null) throw StateError('Sesi tidak ditemukan.');
      final courseId = session.courseId;
      if (courseId == null) throw StateError('Sesi tanpa pembelajaran.');
      final course = await ref.read(courseRepoProvider).get(courseId);
      if (course == null) throw StateError('Pembelajaran sudah dihapus.');
      final rows = await ref.read(wordRepoProvider).byCourse(courseId);
      final settings = await ref.read(settingsProvider.future);
      return SessionData(
        session: session,
        course: course,
        options: SessionOptions.fromJson(
          (jsonDecode(session.options) as Map).cast<String, Object?>(),
        ),
        state: SessionState.fromJson(
          (jsonDecode(session.state) as Map).cast<String, Object?>(),
        ),
        words: {for (final w in rows) w.id: w.data},
        rows: {for (final w in rows) w.id: w},
        requireArticle: settings.requireArticle,
      );
    });
