import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../core/device.dart';
import '../../core/browser.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/language.dart';
import '../../domain/pronunciation.dart';
import '../../services/speech_service.dart';

/// Warna nilai pelafalan.
Color scoreColor(BuildContext context, int percent) =>
    switch (PronunciationScore.gradeOf(percent)) {
      PronunciationGrade.good => context.colors.success,
      PronunciationGrade.close => context.colors.warning,
      PronunciationGrade.poor => context.colors.error,
    };

/// Kalimat yang diucapkan, tiap katanya berwarna sesuai nilainya.
class ScoredText extends StatelessWidget {
  const ScoredText(
    this.score, {
    super.key,
    required this.language,
    this.style,
    this.textAlign,
  });
  final PronunciationScore score;
  final Language language;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final (i, p) in score.parts.indexed)
          TextSpan(
            text: i == 0 ? p.text : ' ${p.text}',
            style: TextStyle(color: scoreColor(context, p.percent)),
          ),
      ],
    ),
    style: style,
    textAlign: textAlign,
    textDirection: language.rtl ? TextDirection.rtl : TextDirection.ltr,
  );
}

/// Latihan bicara hanya ditawarkan kalau perangkat dan bahasanya mendukung.
bool canSpeak(Language language) =>
    SpeechService.supported && language.ttsLocale != null;

String speechMessage(SpeechProblem problem, Language language) =>
    // Apple tidak menyediakan pengenal suara untuk ikon Layar Utama.
    browser.iPhone &&
        browser.installed &&
        const {
          SpeechProblem.unsupported,
          SpeechProblem.permission,
          SpeechProblem.busy,
        }.contains(problem)
    ? 'Latihan bicara belum didukung iPhone di Layar Utama. Buka Hafalin di '
          'Safari untuk bagian ini.'
    : switch (problem) {
      SpeechProblem.nothing =>
        'Belum terdengar. Tahan mikrofon dan ucapkan dengan jelas.',
      SpeechProblem.tooShort => 'Tahan mikrofonnya selama kamu bicara.',
      SpeechProblem.permission =>
        'Mikrofon belum diizinkan. Izinkan lewat setelan '
            '${kIsWeb ? 'browser' : 'aplikasi'}.',
      SpeechProblem.language =>
        'Pengenal suara bahasa ${language.name} belum ada di $deviceName.',
      SpeechProblem.network => 'Pengenal suara butuh internet. Cek koneksimu.',
      SpeechProblem.busy => 'Mikrofon sedang dipakai. Coba lagi sebentar.',
      SpeechProblem.unsupported =>
        'Pengenal suara tidak tersedia di $deviceName.',
    };

/// Penjelasan cara menilai dan ke mana suara pergi. Tampil sebelum mulai.
String get speechNotice =>
    'Nilai menunjukkan seberapa jelas ucapanmu dikenali. Suaramu diproses '
    'pengenal suara bawaan $deviceName, yang bisa memakai internet. Hafalin '
    'tidak menyimpan rekaman.';
