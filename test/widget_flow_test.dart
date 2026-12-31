import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/features/session/word_info.dart';
import 'package:hafalin/services/sound_service.dart';
import 'package:hafalin/services/speech_service.dart';
import 'package:hafalin/services/tts_service.dart';
import 'package:hafalin/app.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/core/router.dart';
import 'package:hafalin/core/theme/app_theme.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/data/repositories.dart' show ConversationX;
import 'package:hafalin/domain/conversation.dart';
import 'package:hafalin/domain/grammar.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/features/games/hold_mic.dart';
import 'package:hafalin/features/session/cards/card_env.dart';
import 'package:hafalin/features/session/cards/choice_card.dart';
import 'package:hafalin/features/study/study_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() => initializeDateFormatting('id'));

  Future<(AppDatabase, ProviderContainer)> boot(
    WidgetTester tester, {
    Future<void> Function(ProviderContainer c)? seed,
    SpeechService? speech,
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
        if (speech != null) speechProvider.overrideWithValue(speech),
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

  /// Tahan mikrofon, tunggu, lalu lepas.
  Future<void> holdMic(WidgetTester tester) async {
    final finger = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.mic_rounded)),
    );
    await settle(tester);
    await finger.up();
    await settle(tester);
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

  testWidgets('Grammar: tulis, baca, cari, ubah, dan hapus materi', (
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
      },
    );
    await settle(tester);
    // Tetap bisa dibuka walaupun belum ada kata.
    appRouter.go('/beranda/kursus/$id');
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Grammar'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Grammar'));
    await settle(tester);
    expect(find.text('Belum ada materi'), findsOneWidget);

    Finder field(String label) => find.widgetWithText(TextField, label);
    await tester.tap(find.text('Tambah materi'));
    await settle(tester);
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.text('Judul materi wajib diisi.'), findsOneWidget);
    await tester.enterText(field('Judul materi'), 'Akkusativ');
    await tester.enterText(field('Penjelasan'), 'Untuk objek.\n- der jadi den');
    await tester.enterText(field('Kalimat'), 'Ich trinke **den** Kaffee.');
    await tester.enterText(field('Artinya'), 'Saya minum kopi.');
    await tester.ensureVisible(find.text('Tambah soal'));
    await tester.tap(find.text('Tambah soal'));
    await settle(tester);
    await tester.enterText(field('Soal'), 'Er kauft ___ Tisch.');
    await tester.enterText(field('Pilihan, pisahkan dengan ;'), 'der; den');
    await tester.enterText(field('Jawaban yang benar'), 'dem');
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.textContaining('Soal 1: Jawaban "dem"'), findsOneWidget);
    await tester.enterText(field('Jawaban yang benar'), 'den');
    await tester.enterText(field('Alasan (opsional)'), 'Tisch jadi objek.');
    await tester.tap(find.text('Simpan'));
    await settle(tester);

    // Halaman materi.
    await tester.tap(find.text('Akkusativ'));
    await settle(tester);
    expect(find.text('der jadi den'), findsOneWidget);
    expect(find.text('Ich trinke den Kaffee.'), findsOneWidget);
    expect(find.text('Saya minum kopi.'), findsOneWidget);

    // Latihan: yang salah diulang sekali, lalu tampil di akhir.
    await tester.tap(find.text('Latihan · 1 soal'));
    await settle(tester);
    expect(find.text('Er kauft ___ Tisch.'), findsOneWidget);
    await tester.tap(find.text('der'));
    await settle(tester);
    expect(find.text('Salah'), findsOneWidget);
    expect(find.text('Tisch jadi objek.'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await settle(tester);
    await tester.tap(find.text('den'));
    await settle(tester);
    expect(find.text('Benar'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await settle(tester);
    expect(
      find.text('Semuanya sempat salah. Baca lagi, lalu ulangi kapan saja.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Selesai'));
    await settle(tester);

    // Keluar dari form yang sudah diubah harus lewat konfirmasi.
    await tester.tap(find.byTooltip('Menu materi'));
    await settle(tester);
    await tester.tap(find.text('Ubah'));
    await settle(tester);
    await tester.enterText(field('Judul materi'), 'Kasus Akkusativ');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Buang perubahan?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await settle(tester);
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.text('Kasus Akkusativ'), findsOneWidget);

    // Pindah ke materi berikutnya.
    await tester.runAsync(
      () => c.read(grammarRepoProvider).addAll(id, const [
        GrammarDraft(title: 'Kalimat tanya', explanation: 'Kata kerja dulu.'),
      ]),
    );
    await settle(tester);
    await tester.tap(find.text('Kalimat tanya'));
    await settle(tester);
    expect(find.text('2 dari 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Menu materi'));
    await settle(tester);
    await tester.tap(find.text('Hapus'));
    await settle(tester);
    await tester.tap(find.text('Hapus').last);
    await settle(tester);
    expect(find.text('Kalimat tanya'), findsNothing);
    expect(find.text('Kasus Akkusativ'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'kaffee');
    await settle(tester);
    expect(find.text('Kasus Akkusativ'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'dativ');
    await settle(tester);
    expect(find.text('Tidak ada yang cocok'), findsOneWidget);
    expect(tester.takeException(), isNull);
    appRouter.pop();
    await settle(tester);
    await shutdown(tester, db, c);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Percakapan: tulis, saring level, sembunyikan arti, latihan', (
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
        await c.read(conversationRepoProvider).addAll(id, const [
          ConversationDraft(
            title: 'Memesan kopi',
            level: 'A1',
            lines: [
              ConversationLine('Pelayan', 'Was **möchten** Sie?', 'Mau apa?'),
              ConversationLine('Lena', 'Einen **Kaffee**, bitte.', 'Kopi.'),
              ConversationLine('Pelayan', 'Mit **Milch**?', 'Pakai susu?'),
              ConversationLine('Lena', 'Nein, **danke**.', 'Tidak.'),
            ],
          ),
          ConversationDraft(
            title: 'Wawancara',
            level: 'B1',
            lines: [ConversationLine('A', 'Guten Tag.', 'Selamat siang.')],
          ),
        ]);
      },
    );
    await settle(tester);
    appRouter.push('/percakapan/$id');
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'A1'));
    await settle(tester);
    expect(find.text('Wawancara'), findsNothing);
    await tester.tap(find.text('Memesan kopi'));
    await settle(tester);
    expect(find.text('Einen Kaffee, bitte.'), findsOneWidget);
    await tester.tap(find.byTooltip('Sembunyikan arti'));
    await settle(tester);
    expect(find.text('Kopi.'), findsNothing);
    await tester.tap(find.text('Einen Kaffee, bitte.'));
    await settle(tester);
    expect(find.text('Kopi.'), findsOneWidget);

    await tester.tap(find.text('Latihan'));
    await settle(tester);
    for (var i = 0; i < 12; i++) {
      if (find.text('Latihan selesai').evaluate().isNotEmpty) break;
      await tester.tap(find.byType(AnswerOption).first);
      await settle(tester);
      await tester.tap(find.text('Lanjut'));
      await settle(tester);
    }
    expect(find.text('Latihan selesai'), findsOneWidget);
    await tester.tap(find.text('Selesai'));
    await settle(tester);

    appRouter.pop();
    await settle(tester);
    await tester.tap(find.text('Tambah percakapan'));
    await settle(tester);
    Finder field(String label) => find.widgetWithText(TextField, label);
    await tester.enterText(field('Judul percakapan'), 'Kenalan');
    await tester.enterText(field('Ucapan').first, 'Hallo!');
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    final all = await tester.runAsync(
      () => c.read(conversationRepoProvider).byCourse(id),
    );
    expect(all!.last.draft.lines.single.speaker, 'A');
    expect(tester.takeException(), isNull);
    appRouter.pop();
    await settle(tester);
    await shutdown(tester, db, c);
  }, timeout: const Timeout(Duration(seconds: 90)));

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
    expect(find.text('Jerman · 4 kata'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Latihan'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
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

  testWidgets('Ucapkan: dinilai, diulang, lalu dirangkum', (tester) async {
    appRouter.go('/beranda');
    late int course;
    final speech = _FakeSpeech();
    final (db, c) = await boot(
      tester,
      speech: speech,
      seed: (c) async {
        course = await c
            .read(courseRepoProvider)
            .create(name: 'Jerman A1', language: 'de', now: DateTime.now());
        await c.read(wordRepoProvider).addAll(course, const [
          WordDraft(indonesian: 'rumah', foreign: 'das Haus'),
        ]);
      },
    );
    await settle(tester);
    appRouter.push('/ucapkan/$course');
    await settle(tester);
    expect(find.text('das Haus'), findsOneWidget);

    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      await settle(tester);
    }

    Future<void> speak() => holdMic(tester);

    // Mikrofon ditolak: ada penjelasan, dan kata belum dianggap dicoba.
    speech.next = const SpeechException(SpeechProblem.permission);
    await speak();
    expect(find.textContaining('Mikrofon belum diizinkan'), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);

    speech.next = ['guten Morgen'];
    await speak();
    expect(find.text('Belum pas, dengarkan lalu ulangi'), findsOneWidget);
    expect(find.text('Terdengar: guten Morgen'), findsOneWidget);

    speech.next = ['das Haus'];
    await speak();
    expect(find.text('100%'), findsOneWidget);
    await tap('Lanjut');
    expect(find.text('1 kata diucapkan, rata-rata 100%.'), findsOneWidget);

    // Hanya latihan: riwayat dan status tidak berubah.
    final logs = await tester.runAsync(() => c.read(logRepoProvider).answers());
    expect(logs, isEmpty);
    await shutdown(tester, db, c);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Ngobrol: aplikasi jadi lawan bicara', (tester) async {
    late int course;
    appRouter.go('/beranda');
    final speech = _FakeSpeech();
    final (db, c) = await boot(
      tester,
      speech: speech,
      seed: (c) async {
        course = await c
            .read(courseRepoProvider)
            .create(name: 'Jerman', language: 'de', now: DateTime.now());
        await c.read(conversationRepoProvider).addAll(course, const [
          ConversationDraft(
            title: 'Memesan kopi',
            lines: [
              ConversationLine('A', 'Was **möchten** Sie?', 'Mau apa?'),
              ConversationLine('B', 'Einen Kaffee, bitte.', 'Kopi.'),
              ConversationLine('A', 'Mit Milch?', 'Pakai susu?'),
              ConversationLine('B', 'Nein, danke.', 'Tidak.'),
            ],
          ),
        ]);
      },
    );
    await settle(tester);
    final item = (await tester.runAsync(
      () => c.read(conversationRepoProvider).byCourse(course),
    ))!.single;
    appRouter.push('/percakapan/$course/${item.id}');
    await settle(tester);
    await tester.tap(find.text('Ngobrol'));
    await settle(tester);
    await tester.tap(find.text('Sembunyikan kalimatku'));
    await settle(tester);
    await tester.tap(find.text('Jadi B'));
    await settle(tester);
    await settle(tester);

    // A sudah bicara, sekarang giliran B dan kalimatnya tersembunyi.
    expect(find.text('Was möchten Sie?'), findsOneWidget);
    expect(find.text('Einen Kaffee, bitte.'), findsNothing);
    expect(find.text('0/2'), findsOneWidget);

    // Belum jelas: tidak lanjut sendiri.
    speech.next = ['guten Morgen'];
    await holdMic(tester);
    await settle(tester);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('Mit Milch?'), findsNothing);

    // Sudah jelas: A langsung menjawab, lalu giliran terakhir.
    speech.next = ['einen Kaffee bitte'];
    await holdMic(tester);
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.text('Mit Milch?'), findsOneWidget);
    speech.next = ['nein danke'];
    await holdMic(tester);
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.text('Obrolan selesai'), findsOneWidget);
    expect(find.textContaining('2 kalimat diucapkan'), findsOneWidget);
    final logs = await tester.runAsync(() => c.read(logRepoProvider).answers());
    expect(logs, isEmpty);
    expect(tester.takeException(), isNull);
    await shutdown(tester, db, c);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('Mikrofon: tahan untuk bicara, lepas untuk selesai', (
    tester,
  ) async {
    final speech = _HeldSpeech();
    final turn = SpeechTurn(speech, _FakeTts());
    List<String>? heard;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsProvider.overrideWith(_FakeSettings.new)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: HoldMic(
              turn: turn,
              onStart: () async =>
                  heard = await turn.start(Language.of('de')),
            ),
          ),
        ),
      ),
    );
    final mic = find.byIcon(Icons.mic_rounded);
    final finger = await tester.startGesture(tester.getCenter(mic));
    await tester.pump();
    expect(find.text('Silakan bicara'), findsOneWidget);
    // Tidak ada suara masuk: diberi tahu.
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('Belum terdengar'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      speech.level!(0.8);
    }
    await tester.pump();
    expect(find.textContaining('Suaramu terdengar'), findsOneWidget);
    expect(turn.levels.value.last, 0.8);
    expect(heard, isNull);
    await finger.up();
    await tester.pump();
    await tester.pump();
    expect(heard, ['das Haus']);
    expect(turn.active, isFalse);
    await tester.pumpWidget(const SizedBox());
    turn.dispose();
  });

  testWidgets('Mirip tapi Beda: dibandingkan, dilatih, dan ada di detail', (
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
          WordDraft(indonesian: 'pilihan', foreign: 'die Wahl'),
          WordDraft(indonesian: 'paus', foreign: 'der Wal'),
          WordDraft(indonesian: 'datang', foreign: 'kommen'),
          WordDraft(indonesian: 'mendapat', foreign: 'bekommen'),
        ]);
      },
    );
    await settle(tester);
    appRouter.go('/mirip/$id');
    await settle(tester);
    expect(find.text('Bunyinya sama'), findsOneWidget);
    expect(find.text('Dari kata kommen'), findsNothing);

    await tester.tap(find.text('der Wal'));
    await settle(tester);
    expect(find.text('Jangan tertukar dengan'), findsOneWidget);
    expect(find.text('die Wahl (pilihan)'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    await tester.tap(find.text('Awalan'));
    await settle(tester);
    expect(find.text('Dari kata kommen'), findsOneWidget);
    await tester.tap(find.text('Latih kata-kata ini'));
    await settle(tester);
    expect(find.text('Mana bahasa Jermannya?'), findsOneWidget);
    await tester.tap(find.text('bekommen'));
    await settle(tester);
    expect(find.text('Lanjut'), findsOneWidget);
    await shutdown(tester, db, c);
  });

  testWidgets('Sinkronisasi: scan QR jadi cara utama, tautan cadangan', (
    tester,
  ) async {
    appRouter.go('/beranda');
    final (db, c) = await boot(tester);
    await settle(tester);
    appRouter.push('/sinkron');
    await settle(tester);
    expect(find.text('Scan QR'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Pakai tautan'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'https://contoh.com');
    await tester.tap(find.text('Sambungkan'));
    await settle(tester);
    expect(find.textContaining('Tautannya tidak lengkap'), findsOneWidget);
    appRouter.pop();
    await settle(tester);
    await shutdown(tester, db, c);
  });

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

  @override
  Future<void> stop() async {}
}

class _FakeSpeech extends SpeechService {
  /// Teks yang terdengar, atau kesalahan yang dilempar.
  Object next = const <String>[];

  @override
  Future<List<String>> listen(
    Language lang, {
    void Function(String text)? onPartial,
    VoidCallback? onReady,
    ValueChanged<double>? onLevel,
  }) async {
    if (next is SpeechException) throw next;
    return next as List<String>;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

/// Mendengarkan terus sampai tombolnya dilepas.
class _HeldSpeech extends _FakeSpeech {
  ValueChanged<double>? level;
  final _done = Completer<List<String>>();

  @override
  Future<List<String>> listen(
    Language lang, {
    void Function(String text)? onPartial,
    VoidCallback? onReady,
    ValueChanged<double>? onLevel,
  }) {
    level = onLevel;
    onReady?.call();
    return _done.future;
  }

  @override
  Future<void> stop() async => _done.complete(['das Haus']);
}

/// Tes tidak punya pemutar audio; suara efek diabaikan.
class _SilentSound extends SoundService {
  @override
  Future<void> play({required bool correct}) async {}

  @override
  void warmUp() {}
}
