import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device.dart';
import '../../core/providers.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/choice_builder.dart';
import '../../domain/language.dart';
import '../../domain/match_round.dart';
import '../../domain/models.dart';
import '../../domain/sentence_gap.dart';
import '../../domain/sentence_order.dart';
import '../../services/speech_service.dart';
import '../study/study_service.dart';

/// Kenapa sebuah latihan belum bisa dipakai (null kalau bisa).
class PracticeAvailability {
  const PracticeAvailability({
    required this.course,
    required this.words,
    required this.reasons,
    required this.stubborn,
    required this.kilatBest,
    required this.matchReason,
    required this.orderReason,
    required this.speakReason,
  });

  final Course course;
  final List<Word> words;
  final Map<PracticeType, String?> reasons;
  final List<int> stubborn;
  final int? kilatBest;

  /// Kenapa Cocokkan dan Susun Kalimat belum bisa dipakai.
  final String? matchReason;
  final String? orderReason;

  /// Kenapa Ucapkan belum bisa dipakai.
  final String? speakReason;

  Language get language => Language.of(course.language);
}

final practiceAvailabilityProvider = FutureProvider.autoDispose
    .family<PracticeAvailability, int>((ref, courseId) async {
      ref.watch(refreshTickProvider);
      final course = await ref.read(courseRepoProvider).get(courseId);
      if (course == null) throw StateError('Pembelajaran tidak ditemukan.');
      final words = await ref.read(wordRepoProvider).byCourse(courseId);
      final lang = Language.of(course.language);
      final data = words.map((w) => w.data).toList();
      final stubborn = await ref
          .read(studyServiceProvider)
          .stubbornWords(courseId);
      final tts = await ref.read(ttsProvider).isAvailable(lang);
      final best = await ref.read(courseRepoProvider).kilatRecord(courseId);

      String? kilat;
      if (!const ChoiceBuilder().canBuild(data, Direction.idToForeign)) {
        kilat = 'Butuh minimal 4 kata dengan jawaban berbeda.';
      }
      String? artikel;
      if (!lang.isGerman) {
        artikel = 'Hanya untuk bahasa Jerman.';
      } else if (const ArticleRule().nouns(data).length <
          ArticleRule.minNouns) {
        artikel =
            'Butuh minimal ${ArticleRule.minNouns} kata benda dengan artikel '
            '(Bahasa Asing diawali der, die, atau das).';
      }
      String? dengar;
      if (words.isEmpty) {
        dengar = 'Belum ada kata.';
      } else if (lang.ttsLocale == null) {
        dengar = 'Suara tidak tersedia untuk bahasa ${lang.name}.';
      } else if (!tts) {
        dengar = 'Suara bahasa ${lang.name} belum ada di $deviceName.';
      }
      final kalimat = data.any((w) => sentenceGap(w) != null)
          ? null
          : 'Butuh contoh kalimat yang memuat katanya.';
      final bandel = stubborn.isEmpty
          ? 'Belum ada kata yang sering salah'
          : null;
      final bebas = words.isEmpty ? 'Belum ada kata.' : null;

      return PracticeAvailability(
        course: course,
        words: words,
        stubborn: stubborn,
        kilatBest: best?.bestScore,
        matchReason: buildMatchRounds(data, Random()).isEmpty
            ? 'Butuh minimal $matchMinPairs kata yang berbeda.'
            : null,
        orderReason: data.any((w) => sentenceOrder(w) != null)
            ? null
            : 'Butuh contoh kalimat minimal 3 kata.',
        speakReason: words.isEmpty
            ? 'Belum ada kata.'
            : lang.ttsLocale == null
            ? 'Tidak tersedia untuk bahasa ${lang.name}.'
            : !SpeechService.supported
            ? 'Bisa lewat HP atau versi web.'
            : null,
        reasons: {
          PracticeType.kilat: kilat,
          PracticeType.artikel: artikel,
          PracticeType.dengar: dengar,
          PracticeType.bandel: bandel,
          PracticeType.kalimat: kalimat,
          PracticeType.bebas: bebas,
        },
      );
    });
