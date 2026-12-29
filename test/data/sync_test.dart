import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/data/repositories.dart';
import 'package:hafalin/data/sync_store.dart';
import 'package:hafalin/domain/conversation.dart';
import 'package:hafalin/domain/grammar.dart';
import 'package:hafalin/domain/import_parser.dart';
import 'package:hafalin/domain/models.dart';
import 'package:hafalin/domain/sync_link.dart';
import 'package:hafalin/domain/sync_record.dart';
import 'package:hafalin/features/sync/sync_engine.dart';
import 'package:hafalin/services/sync_cipher.dart';
import 'package:hafalin/services/sync_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _secret = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8';

/// Tiruan server/worker.js di memori.
class _Server {
  final rows = <String, ({int n, String body})>{};
  int requests = 0;
  int failNext = 0;

  int get last => rows.values.fold(0, (a, r) => r.n > a ? r.n : a);

  Future<http.Response> handle(http.Request r) async {
    requests++;
    if (failNext > 0) {
      failNext--;
      throw http.ClientException('putus');
    }
    if (r.method == 'GET') {
      final from = int.parse(r.url.queryParameters['dari']!);
      final list = rows.entries.where((e) => e.value.n > from).toList()
        ..sort((a, b) => a.value.n - b.value.n);
      final page = list.take(200).toList();
      return http.Response(
        jsonEncode({
          'isi': [
            for (final e in page)
              {'k': e.key, 'n': e.value.n, 'b': e.value.body},
          ],
          'n': page.isEmpty ? from : page.last.value.n,
          'lagi': list.length > page.length,
        }),
        200,
      );
    }
    final x = jsonDecode(r.body) as Map;
    var n = last;
    if (x['dari'] != n) {
      return http.Response(jsonEncode({'salah': 'basi', 'n': n}), 409);
    }
    for (final i in x['isi'] as List) {
      rows[(i as Map)['k'] as String] = (n: ++n, body: i['b'] as String);
    }
    return http.Response(jsonEncode({'n': n}), 200);
  }
}

class _Device {
  _Device(_Server server) : db = AppDatabase(NativeDatabase.memory()) {
    final cipher = SyncCipher(_secret);
    store = SyncStore(db);
    engine = SyncEngine(
      store,
      cipher,
      SyncClient(
        'https://contoh.test',
        cipher.access,
        client: MockClient(server.handle),
      ),
    );
  }
  final AppDatabase db;
  late final SyncStore store;
  late final SyncEngine engine;

  CourseRepository get courses => CourseRepository(db);
  WordRepository get words => WordRepository(db);
  LogRepository get logs => LogRepository(db);

  Future<void> connect() => store.connect('https://contoh.test/#$_secret');
  Future<bool> sync() => engine.run();
  Future<List<Word>> allWords() => db.select(db.words).get();
  Future<Word> word(String id) async =>
      (await allWords()).singleWhere((w) => w.indonesian == id);

  Future<void> answer(Word w, DateTime at) => logs.addAnswer(
    wordId: w.id,
    courseId: w.courseId,
    sessionId: null,
    at: at,
    context: AnswerContext.hafalin,
    mode: CardMode.ketik,
    direction: Direction.idToForeign,
    firstAttempt: true,
    result: AnswerResult.benar,
    usedHint: false,
    activeMs: 1500,
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 29, 10);
  late _Server server;
  late _Device hp;
  late _Device laptop;

  setUp(() {
    server = _Server();
    hp = _Device(server);
    laptop = _Device(server);
  });
  tearDown(() async {
    await hp.db.close();
    await laptop.db.close();
  });

  Future<int> seed(_Device d, {int words = 3}) async {
    final id = await d.courses.create(name: 'Jerman A1', language: 'de', now: now);
    await d.words.addAll(id, [
      for (var i = 0; i < words; i++)
        WordDraft(indonesian: 'kata$i', foreign: 'das Wort$i'),
    ]);
    return id;
  }

  Future<void> both() async {
    await hp.connect();
    await hp.sync();
    await laptop.connect();
    await laptop.sync();
  }

  test('laptop kosong menerima semua isi HP', () async {
    final id = await seed(hp);
    final w = await hp.word('kata1');
    await hp.words.saveProgress(
      w.id,
      WordProgress(
        memorized: true,
        level: 2,
        memorizedAt: now,
        nextReviewAt: now.add(const Duration(days: 3)),
      ),
    );
    await hp.answer(w, now);
    await hp.logs.addStatus(wordId: w.id, courseId: id, at: now, up: true);
    await hp.courses.saveKilatScore(id, 12, now);
    await GrammarRepository(hp.db).addAll(id, const [
      GrammarDraft(title: 'Akkusativ', explanation: 'objek'),
    ]);
    await ConversationRepository(hp.db).addAll(id, const [
      ConversationDraft(title: 'Memesan kopi'),
    ]);
    await both();

    final got = await laptop.word('kata1');
    expect(got.memorized, isTrue);
    expect(got.level, 2);
    expect(got.memorizedAt, now);
    expect((await laptop.allWords()).length, 3);
    final course = (await laptop.courses.all()).single;
    expect(course.name, 'Jerman A1');
    expect((await laptop.courses.kilatRecord(course.id))!.bestScore, 12);
    final log = (await laptop.db.select(laptop.db.answerLogs).get()).single;
    expect((log.wordId, log.at, log.activeMs), (got.id, now, 1500));
    expect(await laptop.db.select(laptop.db.statusLogs).get(), hasLength(1));
    expect(
      (await laptop.db.select(laptop.db.grammarTopics).get()).single.title,
      'Akkusativ',
    );
    expect(
      (await laptop.db.select(laptop.db.conversations).get()).single.title,
      'Memesan kopi',
    );
  });

  test('server hanya menyimpan data acak', () async {
    await seed(hp);
    await hp.connect();
    await hp.sync();
    final raw = server.rows.entries.map((e) => '${e.key} ${e.value.body}');
    expect(raw, isNotEmpty);
    for (final r in raw) {
      expect(r, isNot(contains('kata')));
      expect(utf8.decode(base64.decode(r.split(' ')[1]), allowMalformed: true),
          isNot(contains('Wort')));
    }
  });

  test('sudah sama: sinkron lagi tidak mengirim apa pun', () async {
    await seed(hp);
    await both();
    final n = server.last;
    server.requests = 0;
    expect(await hp.sync(), isFalse);
    expect(await laptop.sync(), isFalse);
    expect(server.last, n);
    expect(server.requests, 2);
  });

  test('perubahan berjalan dua arah, termasuk kata baru di keduanya', () async {
    await seed(hp);
    await both();
    final c1 = (await hp.courses.all()).single.id;
    final c2 = (await laptop.courses.all()).single.id;
    await hp.words.add(c1, const WordDraft(indonesian: 'apel', foreign: 'der Apfel'));
    await laptop.words.add(c2, const WordDraft(indonesian: 'roti', foreign: 'das Brot'));
    await hp.sync();
    await laptop.sync();
    await hp.sync();
    Future<Set<String>> names(_Device d) async => {
      for (final w in await d.allWords()) w.indonesian,
    };
    expect(await names(hp), {'kata0', 'kata1', 'kata2', 'apel', 'roti'});
    expect(await names(laptop), await names(hp));
  });

  test('isi diubah di laptop, progres di HP: dua-duanya tersimpan', () async {
    await seed(hp);
    await both();
    final a = await hp.word('kata0');
    final b = await laptop.word('kata0');
    await hp.words.saveProgress(
      a.id,
      WordProgress(memorized: true, level: 1, memorizedAt: now),
    );
    await laptop.words.setMnemonic(b.id, 'wortel');
    await hp.sync();
    await laptop.sync();
    await hp.sync();
    for (final d in [hp, laptop]) {
      final w = await d.word('kata0');
      expect((w.memorized, w.mnemonic), (true, 'wortel'));
    }
  });

  test('kolom yang sama diubah di dua tempat: yang terbaru dipakai', () async {
    await seed(hp);
    await both();
    await laptop.words.setMnemonic((await laptop.word('kata0')).id, 'lama');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await hp.words.setMnemonic((await hp.word('kata0')).id, 'baru');
    await hp.sync();
    await laptop.sync();
    await hp.sync();
    expect((await hp.word('kata0')).mnemonic, 'baru');
    expect((await laptop.word('kata0')).mnemonic, 'baru');
  });

  test('riwayat dari dua perangkat dijumlahkan', () async {
    await seed(hp);
    await both();
    await hp.answer(await hp.word('kata0'), now);
    await laptop.answer(
      await laptop.word('kata0'),
      now.add(const Duration(minutes: 1)),
    );
    await hp.sync();
    await laptop.sync();
    await hp.sync();
    for (final d in [hp, laptop]) {
      expect(await d.db.select(d.db.answerLogs).get(), hasLength(2));
    }
  });

  test('kedua perangkat memakai cadangan yang sama: tidak ada yang ganda', () async {
    for (final d in [hp, laptop]) {
      await seed(d);
      await d.answer(await d.word('kata0'), now);
      await d.logs.addStatus(
        wordId: (await d.word('kata0')).id,
        courseId: 1,
        at: now,
        up: true,
      );
    }
    await laptop.words.setMnemonic((await laptop.word('kata2')).id, 'wortel');
    await both();
    await hp.sync();
    for (final d in [hp, laptop]) {
      expect(await d.courses.all(), hasLength(1));
      expect(await d.allWords(), hasLength(3));
      expect(await d.db.select(d.db.answerLogs).get(), hasLength(1));
      expect(await d.db.select(d.db.statusLogs).get(), hasLength(1));
      expect((await d.word('kata2')).mnemonic, 'wortel');
    }
  });

  test('yang dihapus tidak muncul lagi, tapi boleh ditambah lagi', () async {
    await seed(hp);
    await both();
    await hp.words.delete((await hp.word('kata1')).id);
    await laptop.words.setMnemonic((await laptop.word('kata1')).id, 'x');
    await hp.sync();
    await laptop.sync();
    await hp.sync();
    expect((await hp.allWords()).map((w) => w.indonesian), ['kata0', 'kata2']);
    expect((await laptop.allWords()).length, 2);

    final c = (await laptop.courses.all()).single.id;
    await laptop.words.add(
      c,
      const WordDraft(indonesian: 'kata1', foreign: 'das Wort1'),
    );
    await laptop.sync();
    await hp.sync();
    expect((await hp.allWords()).length, 3);
  });

  test('pembelajaran dihapus: hilang bersama isinya di semua perangkat', () async {
    await seed(hp);
    await both();
    final before = server.last;
    await hp.courses.delete((await hp.courses.all()).single.id);
    await hp.sync();
    expect(server.last - before, 1); // Cukup satu kiriman.
    await laptop.sync();
    expect(await laptop.courses.all(), isEmpty);
    expect(await laptop.allWords(), isEmpty);
  });

  test('koneksi putus di tengah: sinkron berikutnya melanjutkan', () async {
    await seed(hp, words: 450);
    await hp.connect();
    server.failNext = 1;
    await expectLater(hp.sync(), throwsA(isA<SyncException>()));
    expect((await hp.allWords()).length, 450);
    await hp.sync();
    await laptop.connect();
    await laptop.sync();
    expect((await laptop.allWords()).length, 450);
  });

  test('server dipasang ulang dari kosong: semua dikirim lagi', () async {
    await seed(hp);
    await hp.connect();
    await hp.sync();
    server.rows.clear();
    await hp.words.setMnemonic((await hp.word('kata0')).id, 'x');
    await hp.sync();
    await laptop.connect();
    await laptop.sync();
    expect((await laptop.allWords()).length, 3);
  });

  test('putuskan: data tetap ada dan catatan sinkron bersih', () async {
    await seed(hp);
    await hp.connect();
    await hp.sync();
    await hp.store.disconnect();
    expect(await hp.store.connected, isFalse);
    expect((await hp.allWords()).length, 3);
    final left = await hp.db
        .customSelect("SELECT name FROM sqlite_master WHERE name LIKE 'sync%'")
        .get();
    expect(left, isEmpty);
    // Bisa disambungkan lagi tanpa membuat data ganda.
    await hp.connect();
    await hp.sync();
    expect((await hp.allWords()).length, 3);
  });

  test('kunci lain tidak bisa membuka, dan nama yang ditukar ditolak', () async {
    final mine = SyncCipher(_secret);
    final other = SyncCipher('BBECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8');
    final a = await mine.seal(const SyncRecord('w/a', {'x': 1}));
    final b = await mine.seal(const SyncRecord('w/b', {'x': 2}));
    expect((await mine.open(a))!.value, {'x': 1});
    expect(await other.open(a), isNull);
    expect(await mine.open((key: a.key, body: b.body)), isNull);
    // Harus sama dengan server/pasang.mjs.
    expect(mine.access, 'SvJltZNLDDAAtDieldqIHRjcHxe0hbHhCn7lwqhgjCY');
  });

  test('tautan sambungan', () {
    final ok = SyncLink.parse(' https://hafalin.aku.workers.dev/#$_secret\n');
    expect(ok!.url, 'https://hafalin.aku.workers.dev');
    expect('$ok', 'https://hafalin.aku.workers.dev/#$_secret');
    expect(SyncLink.parse('http://contoh.com/#$_secret'), isNull);
    expect(SyncLink.parse('https://contoh.com/#pendek'), isNull);
    expect(SyncLink.parse(''), isNull);
  });

  test('tanpa disambungkan tidak ada tabel atau trigger tambahan', () async {
    await seed(hp);
    expect(await hp.store.connected, isFalse);
    await (hp.db.update(hp.db.words)).write(
      const WordsCompanion(note: Value('x')),
    );
    expect((await hp.word('kata0')).note, 'x');
  });
}
