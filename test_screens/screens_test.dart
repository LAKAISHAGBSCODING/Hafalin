// Membuat screenshot layar utama untuk dicek tampilannya.
// Jalankan: flutter test test_screens --update-goldens
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/features/session/cards/card_env.dart';
import 'package:hafalin/app.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/core/router.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/domain/conversation.dart';
import 'package:hafalin/domain/grammar.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/services/sound_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

class _SilentSound extends SoundService {
  @override
  Future<void> play({required bool correct}) async {}

  @override
  void warmUp() {}
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final theme = Platform.environment['SHOT_THEME'] ?? 'gelap';

  setUpAll(() async {
    await initializeDateFormatting('id');
    await _loadFont('Inter', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        'assets/fonts/Inter-$w.ttf',
    ]);
    final sdk = Platform.environment['FLUTTER_ROOT'] ?? 'C:/dev/flutter';
    await _loadFont('MaterialIcons', [
      '$sdk/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ]);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('screens', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    // Huruf HP besar, misalnya SHOT_SCALE=1.5.
    final scale = Platform.environment['SHOT_SCALE'];
    if (scale != null) {
      tester.platformDispatcher.textScaleFactorTestValue = double.parse(scale);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        soundProvider.overrideWithValue(_SilentSound()),
      ],
    );
    late int courseId;
    await tester.runAsync(() async {
      await c.read(settingsRepoProvider).set('tema', theme);
      await c.read(settingsRepoProvider).set('pengingat_ditawarkan', 'true');
      final now = DateTime.now();
      courseId = await c
          .read(courseRepoProvider)
          .create(name: 'Jerman A1', language: 'de', now: now);
      await c
          .read(courseRepoProvider)
          .create(name: 'Inggris Harian', language: 'en', now: now);
      const question = GrammarQuestion(
        question: 'Er kauft ___ Tisch.',
        options: ['der', 'den', 'dem'],
        answer: 'den',
        reason: 'Tisch adalah kata **der** dan menjadi objek, jadi der berubah menjadi **den**.',
      );
      await c.read(grammarRepoProvider).addAll(courseId, const [
        GrammarDraft(
          title: 'Akkusativ',
          level: 'A1',
          category: 'Kasus',
          explanation:
              'Dipakai untuk objek, yaitu benda atau orang yang dikenai '
              'tindakan.\nHanya artikel **der** yang berubah:\n'
              '- der menjadi **den**\n- die dan das tetap\n'
              '- ein menjadi **einen** untuk kata der',
          examples: [
            GrammarExample(
              'Ich trinke **den** Kaffee.',
              'Saya minum kopi itu.',
            ),
            GrammarExample(
              'Sie hat **einen** Hund.',
              'Dia punya seekor anjing.',
            ),
          ],
          questions: [question],
        ),
        GrammarDraft(
          title: 'Dativ',
          level: 'A2',
          category: 'Kasus',
          explanation: 'Dipakai untuk penerima, dan setelah kata depan seperti mit dan bei.',
        ),
        GrammarDraft(
          title: 'Kalimat tanya',
          level: 'A1',
          category: 'Susunan kalimat',
          explanation: 'Kata kerja pindah ke depan.',
          examples: [
            GrammarExample('**Trinkst** du Kaffee?', 'Kamu minum kopi?'),
          ],
        ),
      ]);
      await c.read(conversationRepoProvider).addAll(courseId, const [
        ConversationDraft(
          title: 'Memesan kopi',
          situation: 'Lena memesan minuman di kafe dekat kantornya.',
          level: 'A1',
          category: 'Makan dan minum',
          lines: [
            ConversationLine(
              'Pelayan',
              'Guten Tag! Was **möchten** Sie?',
              'Selamat siang! Mau pesan apa?',
            ),
            ConversationLine(
              'Lena',
              'Ich nehme einen **Kaffee**, bitte.',
              'Saya pesan kopi.',
            ),
            ConversationLine(
              'Pelayan',
              'Mit **Milch** und Zucker?',
              'Pakai susu dan gula?',
            ),
            ConversationLine(
              'Lena',
              'Nur mit Milch, **danke**.',
              'Pakai susu saja, terima kasih.',
            ),
            ConversationLine(
              'Pelayan',
              'Gern. Das macht drei **Euro**.',
              'Baik. Totalnya tiga euro.',
            ),
          ],
        ),
        ConversationDraft(
          title: 'Berkenalan',
          situation: 'Dua mahasiswa baru bertemu di kampus.',
          level: 'A1',
          category: 'Sapaan',
          lines: [
            ConversationLine('Tim', 'Hallo! Ich bin Tim.', 'Halo! Aku Tim.'),
          ],
        ),
      ]);
      await c.read(wordRepoProvider).addAll(courseId, const [
        WordDraft(
          indonesian: 'mobil',
          category: 'Kendaraan',
          foreign: 'das Auto',
          reading: 'das AU-to',
          example: 'Das Auto ist rot.',
        ),
        WordDraft(
          indonesian: 'rumah',
          category: 'Rumah',
          foreign: 'das Haus',
          reading: 'das HAUS',
        ),
        WordDraft(
          indonesian: 'anjing',
          category: 'Hewan',
          foreign: 'der Hund',
          reading: 'dér HUNT',
        ),
        WordDraft(
          indonesian: 'kucing',
          category: 'Hewan',
          foreign: 'die Katze',
          reading: 'di KAT-se',
        ),
        WordDraft(
          indonesian: 'lemari',
          category: 'Rumah',
          foreign: 'der Schrank',
          reading: 'dér SYRANK',
          example: 'Der Schrank ist voll.',
        ),
        WordDraft(
          indonesian: 'berangkat',
          category: '',
          foreign: 'abfahren',
          reading: 'AP-fa-ren',
          example: 'Der Bus fährt gleich ab.',
        ),
        WordDraft(category: 'Rumah', indonesian: 'meja', foreign: 'der Tisch'),
        WordDraft(category: 'Rumah', indonesian: 'buku', foreign: 'das Buch'),
        WordDraft(
          category: 'Rumah',
          indonesian: 'jendela',
          foreign: 'das Fenster',
        ),
        WordDraft(category: 'Rumah', indonesian: 'pintu', foreign: 'die Tür'),
      ]);
      final words = await c.read(wordRepoProvider).byCourse(courseId);
      final logs = c.read(logRepoProvider);
      for (var i = 0; i < words.length; i++) {
        final w = words[i];
        if (i < 4) {
          await c
              .read(wordRepoProvider)
              .saveProgress(
                w.id,
                WordProgress(
                  memorized: true,
                  level: i + 1,
                  memorizedAt: now.subtract(Duration(days: 6 - i)),
                  lastReviewedAt: now.subtract(const Duration(days: 1)),
                  nextReviewAt: now.add(Duration(days: i - 1)),
                ),
              );
          await logs.addStatus(
            wordId: w.id,
            courseId: courseId,
            at: now.subtract(Duration(days: 6 - i)),
            up: true,
          );
        }
        for (var d = 0; d < 4; d++) {
          await logs.addAnswer(
            wordId: w.id,
            courseId: courseId,
            sessionId: null,
            at: now.subtract(Duration(days: d, minutes: i)),
            context: AnswerContext.hafalin,
            mode: d.isEven ? CardMode.ketik : CardMode.pilihan,
            direction: Direction.idToForeign,
            firstAttempt: true,
            result: (i + d) % 3 == 0 ? AnswerResult.salah : AnswerResult.benar,
            usedHint: false,
            activeMs: 20000,
          );
        }
      }
    });

    appRouter.go('/beranda');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const HafalinApp()),
    );
    await settle(tester);
    Future<void> shot(String name) async {
      await settle(tester);
      await expectLater(
        find.byType(HafalinApp),
        matchesGoldenFile(
          'shots/${scale == null ? '' : 'besar-'}$theme-$name.png',
        ),
      );
    }

    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(Scaffold).first);
      await precacheImage(const AssetImage('assets/brand/logo.png'), ctx);
    });
    await shot('1-beranda');
    appRouter.go('/beranda/kursus/$courseId');
    await shot('2-pelajaran');
    await tester.tap(find.text('Lanjut belajar'));
    await shot('2a-langkah');
    await tester.tapAt(const Offset(200, 60));
    await settle(tester);
    final cardIds = await tester.runAsync(
      () async => [
        for (final w in await c.read(wordRepoProvider).byCourse(courseId)) w.id,
      ],
    );
    appRouter.push('/kartu/$courseId', extra: cardIds!);
    await shot('2c-kartu-depan');
    await tester.tap(find.byType(CardWord).first);
    await shot('2d-kartu-belakang');
    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await settle(tester);
    }
    await shot('2e-kartu-selesai');
    appRouter.pop();
    await settle(tester);
    await tester.runAsync(
      () => c.read(settingsRepoProvider).set('kata_per_tahap', '3'),
    );
    await tester.runAsync(() => c.read(settingsProvider.notifier).reload());
    appRouter.push('/kategori/$courseId');
    await shot('2b-kategori');
    appRouter.pop();
    await settle(tester);
    appRouter.push('/buku/$courseId');
    await shot('2f-buku-kata');
    await tester.tap(find.textContaining('Kalimat ('));
    await shot('2g-buku-kalimat');
    appRouter.pop();
    await settle(tester);
    appRouter.push('/grammar/$courseId');
    await shot('2h-grammar');
    await tester.tap(find.text('Akkusativ'));
    await shot('2i-grammar-materi');
    await tester.tap(find.text('Latihan · 1 soal'));
    await shot('2k-soal');
    await tester.tap(find.text('der'));
    await shot('2l-soal-salah');
    await tester.tap(find.text('Lanjut'));
    await settle(tester);
    await tester.tap(find.text('den'));
    await settle(tester);
    await tester.tap(find.text('Lanjut'));
    await shot('2m-soal-selesai');
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    await tester.tap(find.byTooltip('Menu materi'));
    await settle(tester);
    await tester.tap(find.text('Ubah'));
    await shot('2j-grammar-form');
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    appRouter.pop();
    await settle(tester);
    appRouter.pop();
    await settle(tester);
    appRouter.push('/grammar/$courseId/impor');
    await shot('2n-impor');
    await tester.tap(find.text('1. Salin prompt AI'));
    await shot('2o-prompt');
    await tester.tapAt(const Offset(200, 60));
    await settle(tester);
    appRouter.pop();
    await settle(tester);
    appRouter.push('/percakapan/$courseId');
    await shot('2p-percakapan');
    await tester.tap(find.text('Memesan kopi'));
    await shot('2q-obrolan');
    await tester.tap(find.text('Latihan'));
    await shot('2r-obrolan-soal');
    await tester.tap(find.byTooltip('Keluar'));
    await settle(tester);
    await tester.tap(find.byTooltip('Menu percakapan'));
    await settle(tester);
    await tester.tap(find.text('Ubah'));
    await shot('2s-obrolan-form');
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    appRouter.pop();
    await settle(tester);
    appRouter.pop();
    await settle(tester);
    appRouter.go('/statistik');
    await shot('3-statistik');
    appRouter.go('/pengaturan');
    await shot('4-pengaturan');
    appRouter.go('/beranda/kursus/$courseId');
    await settle(tester);
    appRouter.push('/latihan/$courseId/bebas');
    await shot('4b-latihan-bebas');
    await tester.drag(find.byType(ListView).last, const Offset(0, -1400));
    await shot('4c-latihan-bebas-atur');
    appRouter.pop();
    await settle(tester);
    appRouter.go('/beranda/kursus/$courseId');
    await settle(tester);
    appRouter.push('/hafalin/$courseId');
    await shot('5-hafalin-setup');
    await tester.tap(find.text('Mulai'));
    await settle(tester);
    await shot('6-layar-hafalan');
    await tester.tap(find.text('Mulai kartu'));
    await shot('7-kartu');
    await tester.enterText(find.byType(TextField), 'xx');
    await tester.tap(find.text('Periksa'));
    await shot('8-kartu-salah');

    await tester.pumpWidget(const SizedBox());
    c.dispose();
    await tester.runAsync(db.close);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
