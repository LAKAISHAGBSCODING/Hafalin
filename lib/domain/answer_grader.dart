import 'text_utils.dart';

/// Hasil penilaian satu ketikan.
enum GradeOutcome {
  /// Cocok dengan salah satu jawaban.
  correct,

  /// Kata lain di pembelajaran yang sama dengan arti yang sama. Tidak
  /// dihitung salah; pengguna diminta mencoba lagi.
  otherWord,

  /// Beda satu huruf dan jawabannya minimal 5 huruf.
  almost,

  /// Salah.
  wrong,
}

class GradeResult {
  const GradeResult(
    this.outcome, {
    this.matchedForm,
    this.viaFolding = false,
    this.articleProblem = false,
  });

  final GradeOutcome outcome;

  /// Bentuk jawaban yang tepat (untuk ditampilkan), kalau ada yang cocok.
  final String? matchedForm;

  /// Benar karena ae/oe/ue/ss diterima sebagai ä/ö/ü/ß.
  final bool viaFolding;

  /// Kata bendanya benar tetapi artikelnya salah atau tidak ditulis.
  final bool articleProblem;
}

/// Penilai jawaban ketik sesuai bagian 8, diperiksa berurutan.
class AnswerGrader {
  const AnswerGrader();

  /// [expectedField] adalah isian jawaban (bisa beberapa, dipisah titik koma
  /// atau garis miring). Isi tanda kurung tidak wajib diketik.
  /// [german] menyalakan aturan ae/oe/ue/ss dan der/die/das; hanya diisi true
  /// kalau jawaban yang dicari adalah kata bahasa Jerman.
  /// [otherWordAnswers] adalah jawaban dari kata lain di pembelajaran yang
  /// sama yang artinya sama.
  GradeResult grade({
    required String input,
    required String expectedField,
    bool german = false,
    bool requireArticle = true,
    List<String> otherWordAnswers = const [],
  }) {
    final answer = normalizeAnswer(input);
    if (answer.isEmpty) return const GradeResult(GradeOutcome.wrong);

    final alts = acceptedForms(expectedField);
    String key(String s) => german ? foldGerman(s) : s;

    // 2. Cocok persis dengan salah satu jawaban.
    for (final alt in alts) {
      if (normalizeAnswer(alt) == answer) {
        return GradeResult(GradeOutcome.correct, matchedForm: alt);
      }
    }

    if (german) {
      // 3. ae/oe/ue/ss diterima sebagai ä/ö/ü/ß.
      for (final alt in alts) {
        if (foldGerman(normalizeAnswer(alt)) == foldGerman(answer)) {
          return GradeResult(
            GradeOutcome.correct,
            matchedForm: alt,
            viaFolding: true,
          );
        }
      }
      // Kalau artikel tidak diwajibkan, kata benda tanpa artikel diterima.
      if (!requireArticle) {
        for (final alt in alts) {
          final parts = splitArticle(normalizeAnswer(alt));
          if (parts != null && key(parts.noun) == key(answer)) {
            return GradeResult(
              GradeOutcome.correct,
              matchedForm: alt,
              viaFolding: parts.noun != answer,
            );
          }
        }
      }
    }

    // 4. Kata lain dengan arti yang sama.
    for (final other in otherWordAnswers) {
      for (final alt in acceptedForms(other)) {
        if (key(normalizeAnswer(alt)) == key(answer)) {
          return GradeResult(GradeOutcome.otherWord, matchedForm: alt);
        }
      }
    }

    // 5. Kata benda benar, artikel salah atau tidak ditulis.
    if (german) {
      final typed = splitArticle(answer);
      final typedNoun = typed?.noun ?? answer;
      for (final alt in alts) {
        final parts = splitArticle(normalizeAnswer(alt));
        if (parts == null) continue;
        if (key(parts.noun) == key(typedNoun)) {
          return GradeResult(
            GradeOutcome.wrong,
            matchedForm: alt,
            articleProblem: true,
          );
        }
      }
    }

    // 6. Beda satu huruf, jawaban minimal 5 huruf.
    for (final alt in alts) {
      final n = normalizeAnswer(alt);
      if (letterCount(n) < 5) continue;
      if (isOneEditApart(key(n), key(answer)) || isOneEditApart(n, answer)) {
        return GradeResult(GradeOutcome.almost, matchedForm: alt);
      }
    }

    // 7. Selain itu salah.
    return GradeResult(
      GradeOutcome.wrong,
      matchedForm: alts.isEmpty ? null : alts.first,
    );
  }
}
