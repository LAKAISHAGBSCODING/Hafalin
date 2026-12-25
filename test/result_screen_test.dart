// Layar akhir: sesi, permainan, dan Kilat. Isi SHOT_DIR (dengan
// --update-goldens) untuk menyimpan screenshot-nya.
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/core/theme/app_theme.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/language.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/session_engine.dart';
import 'package:hafalin/domain/word_view.dart';
import 'package:hafalin/features/games/game_frame.dart';
import 'package:hafalin/features/practice/kilat_page.dart';
import 'package:hafalin/features/session/end_view.dart';
import 'package:hafalin/features/session/result_widgets.dart';
import 'package:hafalin/features/session/session_data.dart';
import 'package:hafalin/services/sound_service.dart';
import 'package:material_ui/material_ui.dart';

const _words = [
  ('kepadaku', 'mir'),
  ('kami; kita', 'wir'),
  ('si; itu', 'der; die; das'),
  ('dia laki-laki', 'er'),
  ('dirimu', 'dich'),
  ('kalian', 'ihr'),
  ('orang; seseorang', 'man'),
  ('sebuah; seorang', 'ein; eine'),
];

/// Sesi selesai: tiga kata pertama salah, sisanya benar.
SessionData _session({int? stage}) {
  final state = SessionState.start([
    for (var i = 0; i < _words.length; i++) i,
  ], withStudy: false);
  for (var i = 0; i < _words.length; i++) {
    state.record(
      i < 3 ? AnswerResult.salah : AnswerResult.benar,
      repeatOnMiss: false,
    );
  }
  final now = DateTime(2026);
  return SessionData(
    session: StudySession(
      id: 1,
      courseId: 1,
      kind: SessionKind.latihan.id,
      mode: CardMode.pilihan.id,
      direction: Direction.idToForeign.id,
      options: '{}',
      state: '{}',
      startedAt: now,
      activeMs: 0,
      status: 'selesai',
    ),
    course: Course(
      id: 1,
      name: 'Jerman',
      language: 'de',
      customChars: '',
      createdAt: now,
    ),
    options: SessionOptions(context: AnswerContext.bebas, stage: stage),
    state: state,
    words: {
      for (final (i, w) in _words.indexed)
        i: WordData(id: i, indonesian: w.$1, foreign: w.$2),
    },
    rows: const {},
    requireArticle: false,
  );
}

class _SilentSound extends SoundService {
  @override
  Future<void> play({required bool correct}) async {}

  @override
  void warmUp() {}
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final shots = Platform.environment['SHOT_DIR'];

  setUpAll(() async {
    if (shots == null) return;
    Future<void> load(String family, List<String> paths) async {
      final loader = FontLoader(family);
      for (final p in paths) {
        loader.addFont(
          Future.value(ByteData.view(File(p).readAsBytesSync().buffer)),
        );
      }
      await loader.load();
    }

    await load('Inter', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        'assets/fonts/Inter-$w.ttf',
    ]);
    final sdk = Platform.environment['FLUTTER_ROOT'] ?? 'C:/dev/flutter';
    await load('MaterialIcons', [
      '$sdk/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ]);
  });

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    bool dark = true,
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [soundProvider.overrideWithValue(_SilentSound())],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          builder: (context, page) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: page!,
          ),
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> shot(String name) async {
    if (shots == null) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(Uri.file('$shots/$name.png', windows: true)),
    );
  }

  Widget end(SessionData d) => Scaffold(
    body: SafeArea(
      child: EndView(data: d, state: d.state),
    ),
  );

  for (final (name, dark, scale) in [
    ('gelap', true, 1.0),
    ('terang', false, 1.0),
    ('besar', true, 2.0),
  ]) {
    testWidgets('Akhir sesi: $name', (tester) async {
      await show(tester, end(_session(stage: 1)), dark: dark, scale: scale);
      expect(find.text('Sesi selesai'), findsOneWidget);
      expect(find.text('Ulangi yang Salah (3)'), findsOneWidget);
      await shot('sesi-$name');
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Salah · 3'),
        150,
        scrollable: list,
      );
      await tester.scrollUntilVisible(
        find.text('der; die; das'),
        150,
        scrollable: list,
      );
      await tester.scrollUntilVisible(
        find.text('Benar · 5'),
        150,
        scrollable: list,
      );
      await tester.scrollUntilVisible(
        find.text('ein; eine'),
        150,
        scrollable: list,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Akhir permainan: $name', (tester) async {
      await show(
        tester,
        GameFrame(
          title: 'Cocokkan',
          done: 8,
          total: 8,
          bottom: GameEndActions(onAgain: () {}),
          child: GameEnd(
            title: 'Semua cocok',
            message: '8 pasang kata sudah dipasangkan.',
            missed: const [('mir', 'kepadaku'), ('Das Auto ist rot.', '')],
            language: Language.of('de'),
          ),
        ),
        dark: dark,
        scale: scale,
      );
      expect(find.text('Sempat salah · 2'), findsOneWidget);
      await shot('permainan-$name');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Kata yang sudah terhapus dilewati', (tester) async {
    expect(
      resultItems([
        null,
        const WordData(id: 1, indonesian: 'kamu', foreign: 'du'),
      ]),
      [('du', 'kamu')],
    );
  });

  testWidgets('Akhir Kilat Santai: jumlah dan kata yang salah', (tester) async {
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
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
      courseId = await c
          .read(courseRepoProvider)
          .create(name: 'Jerman', language: 'de', now: DateTime.now());
      await c.read(wordRepoProvider).addAll(courseId, [
        for (final w in _words) WordDraft(indonesian: w.$1, foreign: w.$2),
      ]);
    });
    Future<void> settle() async {
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(),
          home: KilatPage(courseId: courseId),
        ),
      ),
    );
    await settle();
    await tester.tap(find.text('Santai'));
    await settle();
    await tester.tap(find.text('Mulai'));
    await settle();
    // Pilihan hanya menampilkan jawaban pertama.
    String shown((String, String) w) => w.$2.split(';').first;
    // Satu jawaban salah, lalu satu jawaban benar.
    for (final right in [false, true]) {
      final prompt = _words.firstWhere(
        (w) => find.text(w.$1).evaluate().isNotEmpty,
      );
      final pick = right
          ? prompt
          : _words.firstWhere(
              (w) => w != prompt && find.text(shown(w)).evaluate().isNotEmpty,
            );
      await tester.tap(find.text(shown(pick)));
      await settle();
    }
    await tester.tap(find.text('Selesai'));
    await settle();
    expect(find.byType(ResultSummary), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text('Salah · 1'), findsOneWidget);
    expect(find.byType(ResultRow), findsOneWidget);
    await shot('kilat');
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Main lagi'));
    await settle();
    expect(find.text('Mulai'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    c.dispose();
    await tester.runAsync(db.close);
  });
}
