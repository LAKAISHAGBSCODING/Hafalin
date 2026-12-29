import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../data/backup_service.dart';
import '../data/database.dart';
import '../data/repositories.dart';
import '../data/spreadsheet.dart';
import '../services/notification_service.dart';
import '../services/sound_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';

/// Database. Diganti di tes dengan database di memori.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// Jam. Diganti di tes.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final courseRepoProvider = Provider(
  (ref) => CourseRepository(ref.watch(databaseProvider)),
);
final wordRepoProvider = Provider(
  (ref) => WordRepository(ref.watch(databaseProvider)),
);
final grammarRepoProvider = Provider(
  (ref) => GrammarRepository(ref.watch(databaseProvider)),
);
final conversationRepoProvider = Provider(
  (ref) => ConversationRepository(ref.watch(databaseProvider)),
);
final sessionRepoProvider = Provider(
  (ref) => SessionRepository(ref.watch(databaseProvider)),
);
final logRepoProvider = Provider(
  (ref) => LogRepository(ref.watch(databaseProvider)),
);
final settingsRepoProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);
final backupServiceProvider = Provider(
  (ref) => BackupService(ref.watch(databaseProvider)),
);
final spreadsheetProvider = Provider((ref) => const Spreadsheet());
final ttsProvider = Provider((ref) => TtsService());
final speechProvider = Provider((ref) => SpeechService());
final soundProvider = Provider((ref) => SoundService());
final notificationProvider = Provider((ref) => NotificationService());

/// Id semua kata berbintang.
final starredIdsProvider = StreamProvider<Set<int>>(
  (ref) => ref.watch(wordRepoProvider).watchStarred(),
);

/// Bertambah setiap ada perubahan yang memengaruhi hitungan (misalnya
/// selesai sesi atau ganti hari) supaya data dihitung ulang.
final refreshTickProvider = NotifierProvider<RefreshTick, int>(RefreshTick.new);

class RefreshTick extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

/// Pengaturan pengguna.
class AppSettingsData {
  const AppSettingsData(this.values);
  final Map<String, String> values;

  static const keyTheme = 'tema';
  static const keyStageSize = 'kata_per_tahap';
  static const keyReminderOn = 'pengingat_nyala';
  static const keyReminderHour = 'pengingat_jam';
  static const keyReminderMinute = 'pengingat_menit';
  static const keyRequireArticle = 'wajib_artikel';
  static const keyReminderOffered = 'pengingat_ditawarkan';
  static const keySoundEffects = 'suara_efek';
  static const keyAutoSpeak = 'baca_otomatis';
  static const keyLastBackup = 'cadangan_terakhir';
  static const keyBackupSnoozed = 'cadangan_ditunda';
  static const keyHaptics = 'getar';
  static const keyWordSize = 'ukuran_kata';

  String get(String key, String fallback) => values[key] ?? fallback;
  int getInt(String key, int fallback) =>
      int.tryParse(values[key] ?? '') ?? fallback;
  bool getBool(String key, bool fallback) {
    final v = values[key];
    return v == null ? fallback : v == 'true';
  }

  ThemeMode get themeMode => switch (values[keyTheme]) {
    'terang' => ThemeMode.light,
    'gelap' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  /// Kategori yang terakhir dipelajari di sebuah pembelajaran.
  static String keyFocus(int courseId) => 'kategori_aktif_$courseId';
  String? focusOf(int courseId) => values[keyFocus(courseId)];

  /// Jumlah kata dalam satu bagian kategori.
  int get stageSize => getInt(keyStageSize, 20);
  bool get reminderOn => getBool(keyReminderOn, false);
  DateTime? get lastBackup => DateTime.tryParse(values[keyLastBackup] ?? '');
  DateTime? get backupSnoozed =>
      DateTime.tryParse(values[keyBackupSnoozed] ?? '');
  int get reminderHour => getInt(keyReminderHour, 19);
  int get reminderMinute => getInt(keyReminderMinute, 0);
  bool get requireArticle => getBool(keyRequireArticle, true);
  bool get reminderOffered => getBool(keyReminderOffered, false);
  bool get haptics => getBool(keyHaptics, true);

  /// Ukuran kata di kartu: kecil, sedang, atau besar.
  String get wordSize => get(keyWordSize, 'sedang');
  double get wordScale => switch (wordSize) {
    'kecil' => 0.82,
    'besar' => 1.25,
    _ => 1,
  };
  bool get soundEffects => getBool(keySoundEffects, true);

  /// Kata asing dibacakan otomatis setelah menjawab (benar atau salah).
  bool get autoSpeak => getBool(keyAutoSpeak, true);
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettingsData>(
      SettingsNotifier.new,
    );

class SettingsNotifier extends AsyncNotifier<AppSettingsData> {
  @override
  Future<AppSettingsData> build() async =>
      AppSettingsData(await ref.watch(settingsRepoProvider).all());

  Future<void> set(String key, String value) async {
    await ref.read(settingsRepoProvider).set(key, value);
    final current = state.value?.values ?? const {};
    state = AsyncData(AppSettingsData({...current, key: value}));
  }

  Future<void> reload() async {
    state = AsyncData(
      AppSettingsData(await ref.read(settingsRepoProvider).all()),
    );
  }
}
