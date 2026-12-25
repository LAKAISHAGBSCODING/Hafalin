import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/features/session/word_info.dart';
import 'package:hafalin/services/sound_service.dart';
import 'package:hafalin/services/tts_service.dart';
import 'package:hafalin/app.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/core/router.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/features/session/cards/card_env.dart';
import 'package:hafalin/features/study/study_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() => initializeDateFormatting('id'));

  Future<(AppDatabase, ProviderContainer)> boot(
    WidgetTester tester, {
    Future<void> Function(ProviderContainer c)? seed,
  }) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        soundProvider.overrideWithValue(_SilentSound()),
      ],
    );
    if (seed != null) await tester.runAsync(() => seed(container));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HafalinApp(),
      ),
    );
    return (db, container);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shutdown(
    WidgetTester tester,
    AppDatabase db,
    ProviderContainer c,
  ) async {
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    await tester.runAsync(db.close);
  }

  testWidgets('Kategori bebas dipilih, diingat, dan terbaca di Buku Kata', (
    tester,
  ) async {
    late int id;
    appRouter.go('/beranda');
    final (db, c) = await boot(
      tester,
      seed: (c) async {
        id = await c
            .read(courseRepoProvider)
            .create(name: 'Jerman', language: 'de', now: DateTime.now());
        await c.read(wordRepoProvider).addAll(id, const [
          WordDraft(
            indonesian: 'anjing',
            foreign: 'der Hund',
            example: 'Der Hund ist klein.',
            category: 'Hewan',
          ),
          WordDraft(
            indonesian: 'roti',
            foreign: 'das Brot',
            category: 'Makanan',
          ),
        ]);
      },
    );
    await settle(tester);
    appRouter.go('/beranda/kursus/$id');
    await settle(tester);
    expect(find.text('Hewan'), findsOneWidget);

    // Kategori kedua boleh dipelajari duluan.
    await tester.tap(find.text('Semua kategori'));
    await settle(tester);
    await tester.tap(find.text('Makanan'));
    await settle(tester);
    await tester.tap(find.text('1. Kenali'));
    await settle(tester);
    expect(find.text('Kenali · Makanan'), findsOneWidget);
    appRouter.pop();
    await settle(tester);
    appRouter.pop();
    await settle(tester);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Hewan'), findsNothing);

    await tester.tap(find.text('Buku Kata'));
    await settle(tester);
    expect(find.text('der Hund'), findsOneWidget);
    expect(find.text('das Brot'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Makanan'));
    await settle(tester);
    expect(find.text('der Hund'), findsNothing);
    await tester.tap(find.text('Kalimat (1)'));
    await settle(tester);
    expect(find.text('Belum ada kalimat'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await settle(tester);
    expect(find.text('Der Hund ist klein.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    appRouter.pop();
    await settle(tester);
    await shutdown(tester, db, c);
  });

  testWidgets('Beranda kosong menampilkan ajakan tambah', (tester) async {
    appRouter.go('/beranda');
    final (db, c) = await boot(tester);
    await settle(tester);
    expect(find.text('Belajar Hari Ini'), findsNothing);
    expect(find.text('Belum ada pembelajaran'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    await shutdown(tester, db, c);
  });

  testWidgets('Hafalin: Layar Hafalan, kartu, ketik benar, akhir sesi', (
    tester,
  ) async {
    appRouter.go('/beranda');
    late int courseId;
    final (db, c) = await boot(
      tester,
      seed: (c) async {
        courseId = await c
            .read(courseRepoProvider)
            .create(name: 'Jerman A1', language: 'de', now: DateTime.now());
        await c.read(wordRepoProvider).addAll(courseId, const [
          WordDraft(indonesian: 'mobil', foreign: 'das Auto', mnemonic: 'oto'),
          WordDraft(indonesian: 'rumah', foreign: 'das Haus'),
          WordDraft(indonesian: 'anjing', foreign: 'der Hund'),
          WordDraft(indonesian: 'kucing', foreign: 'die Katze'),
        ]);
      },
    );
    await settle(tester);
    expect(find.text('Jerman A1'), findsOneWidget);
    expect(find.text('0 dari 4 sudah hafal'), findsOneWidget);
    // Menu Pembelajaran.
    await tester.tap(find.text('Jerman A1'));
    await settle(tester);
    expect(find.text('Latihan'), findsWidgets);
    expect(find.text('Jerman · 4 kata'), findsOneWidget);
    // Setup Hafalin -> Mulai.
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push('/hafalin/$courseId');
    await settle(tester);
    await tester.tap(find.text('Mulai'));
    await settle(tester);
    // Layar Hafalan.
    expect(find.text('Mulai kartu'), findsOneWidget);
    expect(find.text('das Auto'), findsOneWidget);
    await tester.tap(find.text('Mulai kartu'));
    await settle(tester);
    // Jawab semua kartu dengan benar.
    const answers = {
      'mobil': 'das Auto',
      'rumah': 'das Haus',
      'anjing': 'der Hund',
      'kucing': 'die Katze',
    };
    for (var i = 0; i < 4; i++) {
      final prompt = answers.keys.firstWhere(
        (k) => find.text(k).evaluate().isNotEmpty,
      );
      await tester.enterText(find.byType(TextField), answers[prompt]!);
      await tester.tap(find.text('Periksa'));
      await settle(tester);
      expect(find.text('Benar · masuk Sudah Hafal'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await settle(tester);
    }
    // Tawaran pengingat setelah sesi pertama.
    if (find.text('Nanti saja').evaluate().isNotEmpty) {
      await tester.tap(find.text('Nanti saja'));
      await settle(tester);
    }
    expect(find.text('Sesi selesai'), findsOneWidget);
    expect(find.text('masuk Sudah Hafal'), findsOneWidget);

    final rows = await tester.runAsync(
      () => c.read(wordRepoProvider).byCourse(courseId),
    );
    expect(rows!.every((w) => w.memorized), isTrue);
    await shutdown(tester, db, c);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Bolak-Balik: geser kanan berarti ingat, kiri berarti lupa', (
    tester,
  ) async {
    appRouter.go('/beranda');
    late int session;
    final (db, c) = await boot(
      tester,
      seed: (c) async {
        final id = await c
            .read(courseRepoProvider)
            .create(name: 'Jerman A1', language: 'de', now: DateTime.now());
        await c.read(wordRepoProvider).addAll(id, const [
          WordDraft(indonesian: 'mobil', foreign: 'das Auto'),
          WordDraft(indonesian: 'rumah', foreign: 'das Haus'),
        ]);
        final words = await c.read(wordRepoProvider).byCourse(id);
        session = (await c
            .read(studyServiceProvider)
            .startPractice(
              courseId: id,
              type: PracticeType.bebas,
              mode: CardMode.bolak,
              direction: Direction.foreignToId,
              wordIds: [for (final w in words) w.id],
            ))!;
      },
    );
    await settle(tester);
    appRouter.push('/sesi/$session');
    await settle(tester);

    final word = find.byType(CardWord).first;
    // Belum dibalik: geseran tidak dihitung.
    await tester.drag(word, const Offset(200, 0));
    await settle(tester);
    expect(find.text('0/2'), findsOneWidget);
    await tester.tap(word);
    await settle(tester);
    // Geseran pendek kembali ke tengah.
    await tester.drag(word, const Offset(60, 0));
    await settle(tester);
    expect(find.text('0/2'), findsOneWidget);
    await tester.drag(word, const Offset(200, 0));
    await settle(tester);
    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.byType(CardWord).first);
    await settle(tester);
    await tester.drag(find.byType(CardWord).first, const Offset(-200, 0));
    await settle(tester);
    // Yang lupa diulang di akhir sesi.
    expect(find.text('2/3'), findsOneWidget);
    final logs = await tester.runAsync(() => c.read(logRepoProvider).answers());
    expect(logs!.map((l) => l.result), [
      AnswerResult.benar,
      AnswerResult.salah,
    ]);
    await shutdown(tester, db, c);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Tombol suara: ketuk normal, tahan pelan', (tester) async {
    final tts = _FakeTts();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ttsProvider.overrideWithValue(tts),
          settingsProvider.overrideWith(_FakeSettings.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SpeakButton(text: 'das Auto', language: Language.of('de')),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(SpeakButton));
    await tester.pump();
    await tester.longPress(find.byType(SpeakButton));
    await tester.pump();
    expect(tts.calls, [('das Auto', false), ('das Auto', true)]);
  });
}

class _FakeSettings extends SettingsNotifier {
  @override
  Future<AppSettingsData> build() async => const AppSettingsData({});
}

class _FakeTts extends TtsService {
  final calls = <(String, bool)>[];

  @override
  Future<bool> speak(
    String text,
    Language language, {
    bool slow = false,
  }) async {
    calls.add((text, slow));
    return true;
  }
}

/// Tes tidak punya pemutar audio; suara efek diabaikan.
class _SilentSound extends SoundService {
  @override
  Future<void> play({required bool correct}) async {}

  @override
  void warmUp() {}
}
