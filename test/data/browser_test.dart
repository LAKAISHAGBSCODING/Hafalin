import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafalin/core/browser.dart';
import 'package:hafalin/core/providers.dart';
import 'package:hafalin/data/database.dart';
import 'package:hafalin/domain/sync_link.dart';
import 'package:hafalin/features/sync/sync_controller.dart';
import 'package:hafalin/services/sync_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _link =
    'https://contoh.workers.dev/#AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8';

class _FakeBrowser extends Browser {
  _FakeBrowser({this.pending = ''});
  String pending;
  String? reloaded;

  @override
  bool reload(String pending) {
    reloaded = pending;
    return true;
  }

  @override
  String takePending() {
    final p = pending;
    pending = '';
    return p;
  }
}

void main() {
  final original = browser;
  tearDown(() => browser = original);

  (AppDatabase, ProviderContainer) boot() {
    final db = AppDatabase(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        syncClientProvider.overrideWithValue(
          (link, cipher) => SyncClient(
            link.url,
            cipher.access,
            client: MockClient(
              (r) async => http.Response(
                r.method == 'GET'
                    ? '{"isi":[],"n":0,"lagi":false}'
                    : '{"n":1}',
                200,
              ),
            ),
          ),
        ),
      ],
    );
    return (db, c);
  }

  test('Penyimpanan putus: dimuat ulang dan membawa tautannya', () async {
    final fake = browser = _FakeBrowser();
    final (db, c) = boot();
    addTearDown(c.dispose);
    await db.customSelect('SELECT 1').get();
    await db.close();
    await c.read(syncProvider.notifier).connect(SyncLink.parse(_link)!);
    expect((fake as _FakeBrowser).reloaded, _link);
    expect(c.read(syncProvider).connected, isFalse);
  });

  test('Setelah dimuat ulang, penyambungan dilanjutkan sendiri', () async {
    browser = _FakeBrowser(pending: _link);
    final (db, c) = boot();
    addTearDown(db.close);
    addTearDown(c.dispose);
    await c.read(syncProvider.notifier).start();
    expect(c.read(syncProvider).connected, isTrue);
    expect(c.read(syncProvider).problem, isNull);
  });

  test('Penyimpanan sehat tidak memuat ulang', () async {
    final fake = _FakeBrowser();
    browser = fake;
    final (db, c) = boot();
    addTearDown(db.close);
    addTearDown(c.dispose);
    expect(await reopenIfClosed(db), isFalse);
    expect(fake.reloaded, isNull);
  });
}
