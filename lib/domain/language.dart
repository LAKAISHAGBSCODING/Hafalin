/// Bahasa yang bisa dipilih untuk sebuah pembelajaran.
///
/// Tiap bahasa membawa kode suara (TTS), huruf khusus untuk tombol di bawah
/// kotak ketik, dan arah teks. Aturan der/die/das dan ae/oe/ue/ss hanya
/// berlaku untuk bahasa Jerman.
class Language {
  const Language({
    required this.code,
    required this.name,
    required this.ttsLocale,
    required this.specialChars,
    this.rtl = false,
  });

  final String code;
  final String name;

  /// Kode suara untuk text-to-speech, atau null kalau tidak ada.
  final String? ttsLocale;
  final List<String> specialChars;
  final bool rtl;

  bool get isGerman => code == german;
  bool get isOther => code == other;

  static const german = 'de';
  static const other = 'lainnya';

  static const all = <Language>[
    Language(
      code: 'de',
      name: 'Jerman',
      ttsLocale: 'de-DE',
      specialChars: ['ä', 'ö', 'ü', 'ß'],
    ),
    Language(code: 'en', name: 'Inggris', ttsLocale: 'en-US', specialChars: []),
    Language(code: 'ja', name: 'Jepang', ttsLocale: 'ja-JP', specialChars: []),
    Language(code: 'ko', name: 'Korea', ttsLocale: 'ko-KR', specialChars: []),
    Language(
      code: 'ar',
      name: 'Arab',
      ttsLocale: 'ar-SA',
      specialChars: [],
      rtl: true,
    ),
    Language(
      code: 'zh',
      name: 'Mandarin',
      ttsLocale: 'zh-CN',
      specialChars: [],
    ),
    Language(
      code: 'fr',
      name: 'Prancis',
      ttsLocale: 'fr-FR',
      specialChars: [
        'é',
        'è',
        'ê',
        'à',
        'â',
        'ç',
        'ô',
        'î',
        'û',
        'ù',
        'ë',
        'ï',
        'œ',
      ],
    ),
    Language(
      code: 'es',
      name: 'Spanyol',
      ttsLocale: 'es-ES',
      specialChars: ['ñ', 'á', 'é', 'í', 'ó', 'ú', 'ü', '¿', '¡'],
    ),
    Language(
      code: 'nl',
      name: 'Belanda',
      ttsLocale: 'nl-NL',
      specialChars: ['é', 'ë', 'ï', 'ö', 'ü'],
    ),
    Language(code: other, name: 'Lainnya', ttsLocale: null, specialChars: []),
  ];

  /// Untuk membacakan arti. Tidak ikut di pilihan bahasa pembelajaran.
  static const indonesian = Language(
    code: 'id',
    name: 'Indonesia',
    ttsLocale: 'id-ID',
    specialChars: [],
  );

  static Language of(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all.last);

  /// Huruf khusus yang dipakai. Untuk "Lainnya", diambil dari isian pengguna
  /// (dipisah spasi atau koma).
  List<String> charsFor(String customChars) {
    if (!isOther) return specialChars;
    return parseCustomChars(customChars);
  }

  static List<String> parseCustomChars(String raw) {
    final out = <String>[];
    for (final part in raw.split(RegExp(r'[\s,;]+'))) {
      final t = part.trim();
      if (t.isNotEmpty && !out.contains(t)) out.add(t);
    }
    return out;
  }
}
