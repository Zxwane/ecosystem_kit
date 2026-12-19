import 'package:ecosystem_kit/ecosystem_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<LocalStore> fresh() async => LocalStore.open('t${DateTime.now().microsecondsSinceEpoch}', factory: databaseFactoryFfi, directory: inMemoryDatabasePath);

  test('put marks rows dirty and markClean clears them', () async {
    final s = await fresh();
    await s.put('timeline', 'blocks', 'a', {'id': 'a', 'title': 'Gym'});
    var d = await s.dirty('timeline', 'blocks');
    expect(d.single.data['title'], 'Gym');
    await s.markClean(d);
    expect(await s.dirtyCount(), 0);
  });

  test('a change during upload keeps the row dirty', () async {
    final s = await fresh();
    await s.put('timeline', 'blocks', 'a', {'id': 'a', 'title': 'Gym'});
    final d = await s.dirty('timeline', 'blocks');
    await s.put('timeline', 'blocks', 'a', {'id': 'a', 'title': 'Gym later'});
    await s.markClean(d);
    expect(await s.dirtyCount(), 1);
  });

  test('pulled rows never overwrite unsent local edits', () async {
    final s = await fresh();
    await s.put('timeline', 'blocks', 'a', {'id': 'a', 'title': 'Mine'});
    await s.applyRemote('timeline', 'blocks', [
      {'id': 'a', 'title': 'Theirs'},
      {'id': 'b', 'title': 'New'}
    ]);
    expect((await s.get('timeline', 'blocks', 'a'))!['title'], 'Mine');
    expect((await s.get('timeline', 'blocks', 'b'))!['title'], 'New');
  });

  test('soft delete hides the row and keeps it for upload', () async {
    final s = await fresh();
    await s.put('timeline', 'blocks', 'a', {'id': 'a', 'title': 'Gym'});
    await s.remove('timeline', 'blocks', 'a');
    expect(await s.all('timeline', 'blocks'), isEmpty);
    final d = await s.dirty('timeline', 'blocks');
    expect(d.single.deleted, true);
    expect(d.single.data['deleted_at'], isNotNull);
  });

  test('remote deletes hide rows', () async {
    final s = await fresh();
    await s.applyRemote('timeline', 'blocks', [
      {'id': 'a', 'title': 'Gone', 'deleted_at': '2026-12-19T00:00:00Z'}
    ]);
    expect(await s.all('timeline', 'blocks'), isEmpty);
  });

  test('settings rows keyed by key', () async {
    final s = await fresh();
    await s.applyRemote('timeline', 'settings', [
      {'key': 'look', 'value': {'accent': '#3aaa55'}}
    ], key: 'key', softColumn: null);
    expect((await s.get('timeline', 'settings', 'look'))!['value']['accent'], '#3aaa55');
  });

  test('accent ink and tuning', () {
    expect(EcoColorMath.inkOn(const Color(0xFF3AAA55)), Colors.white);
    final t = EcoTokens.build(brightness: Brightness.light, accent: const Color(0xFF3AAA55));
    expect(EcoColorMath.contrast(t.acc, Colors.white) >= 3, true);
    expect(EcoColorMath.toHex(EcoColorMath.parseHex('#3aaa55')!), '#3aaa55');
  });
}
