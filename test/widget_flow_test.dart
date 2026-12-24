import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hafalin/services/sound_service.dart';
import 'package:hafalin/app.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/core/router.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/domain/import_parser.dart';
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

  testWidgets('Beranda kosong menampilkan Belajar Hari Ini dan ajakan tambah', (
    tester,
  ) async {
    appRouter.go('/beranda');
    final (db, c) = await boot(tester);
    await settle(tester);
    expect(find.text('Belajar Hari Ini'), findsOneWidget);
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
}

/// Tes tidak punya pemutar audio; suara efek diabaikan.
class _SilentSound extends SoundService {
  @override
  Future<void> play({required bool correct}) async {}

  @override
  void warmUp() {}
}
