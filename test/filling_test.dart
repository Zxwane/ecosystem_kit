import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:ecosystem_kit/ecosystem_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A cloud with one table, which answers once [open] completes.
class _Cloud {
  _Cloud(this.server);
  final HttpServer server;
  Completer<void> open = Completer();
  int status = 200;

  static Future<_Cloud> start() async {
    final c = _Cloud(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    c.server.listen((r) async {
      await c.open.future;
      r.response
        ..statusCode = c.status
        ..headers.contentType = ContentType.json
        ..write(c.status == 200 ? '[{"id":"a","title":"Gym","updated_at":"2026-12-30T00:00:00Z","deleted_at":null}]' : '{"message":"no"}');
      await r.response.close();
    });
    return c;
  }
}

void main() {
  sqfliteFfiInit();
  late _Cloud cloud;
  late LocalStore store;
  late SyncEngine sync;

  setUp(() async {
    cloud = await _Cloud.start();
    store = await LocalStore.open('f', factory: databaseFactoryFfi, directory: inMemoryDatabasePath);
    final client = SupabaseClient('http://127.0.0.1:${cloud.server.port}', 'key', authOptions: const AuthClientOptions(autoRefreshToken: false));
    String part(Object x) => base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=', '');
    final exp = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
    await client.auth.setInitialSession(jsonEncode({
      'access_token': '${part({'alg': 'HS256'})}.${part({'exp': exp, 'sub': 'me'})}.x',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': exp,
      'refresh_token': 'r',
      'user': {'id': 'me', 'aud': 'authenticated', 'app_metadata': {}, 'user_metadata': {}, 'created_at': '2026-01-01T00:00:00Z'},
    }));
    sync = SyncEngine(store: store, client: client, tables: const [SyncTable('timeline', 'blocks')]);
  });

  tearDown(() => cloud.server.close(force: true));

  Future<List<bool>> run() async {
    final seen = <bool>[];
    void look() => seen.add(sync.filling);
    sync.addListener(look);
    final done = sync.syncNow();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!cloud.open.isCompleted) cloud.open.complete();
    await done;
    sync.removeListener(look);
    return seen;
  }

  test('the first sync on a phone fills it, and later ones do not', () async {
    expect(await run(), [true, false]);
    expect(sync.state, SyncState.idle);
    expect(await store.get('timeline', 'blocks', 'a'), isNotNull);
    expect(await run(), [false, false]);
  });

  test('a first sync that fails stops filling, and the next one tries again', () async {
    cloud.status = 500;
    expect(await run(), [true, false]);
    expect(sync.state, SyncState.error);
    cloud.status = 200;
    expect(await run(), [true, false]);
    expect(sync.state, SyncState.idle);
  });
}
