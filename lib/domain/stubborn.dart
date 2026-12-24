import 'models.dart';

/// Kata Bandel: salah minimal 3 kali dari 10 jawaban percobaan pertama
/// terakhir. Yang dihitung salah: hasil "salah" dan "nyerah". Kartu
/// Bolak-Balik tidak ikut dihitung.
class StubbornRule {
  const StubbornRule();

  static const window = 10;
  static const minMisses = 3;

  /// [recentFirstAttempts] urut dari yang terbaru, sudah tanpa Kartu
  /// Bolak-Balik.
  bool isStubborn(List<AnswerResult> recentFirstAttempts) {
    final misses = recentFirstAttempts
        .take(window)
        .where((r) => r.isMiss)
        .length;
    return misses >= minMisses;
  }
}
