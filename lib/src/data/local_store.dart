import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// One row kept on the phone, shaped like the matching Supabase row.
class LocalRow {
  LocalRow({required this.schema, required this.table, required this.id, required this.data, this.dirty = false, this.deleted = false, this.rev = 0});
  final String schema;
  final String table;
  final String id;
  final Map<String, dynamic> data;
  final bool dirty;
  final bool deleted;
  final int rev;
}

/// A local-first record store. Every app keeps its rows here first, so the
/// app works offline; [SyncEngine] pushes changed rows and pulls new ones.
///
/// Rows are stored as JSON in the same column shape as the cloud table, so a
/// pulled row can be written straight in and a local row can be pushed as is.
class LocalStore extends ChangeNotifier {
  LocalStore._(this._db);
  final Database _db;

  /// Tables touched by the most recent change, for listeners that care.
  Set<String> lastChanged = {};

  static Future<LocalStore> open(String name, {DatabaseFactory? factory, String? directory}) async {
    final f = factory ?? databaseFactory;
    final dir = directory ?? await f.getDatabasesPath();
    // An in-memory path is not a folder: Windows refuses ':' in a file name.
    final inMemory = dir == inMemoryDatabasePath;
    final db = await f.openDatabase(
      inMemory ? inMemoryDatabasePath : p.join(dir, '$name.db'),
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: !inMemory,
        onCreate: (db, _) async {
          await db.execute('''
            create table rows (
              schema text not null,
              tbl text not null,
              id text not null,
              data text not null,
              dirty integer not null default 0,
              deleted integer not null default 0,
              rev integer not null default 0,
              primary key (schema, tbl, id)
            )''');
          await db.execute('create index rows_dirty on rows (dirty)');
          await db.execute('create table meta (key text primary key, value text)');
        },
      ),
    );
    return LocalStore._(db);
  }

  void _changed(Iterable<String> tables) {
    lastChanged = tables.toSet();
    notifyListeners();
  }

  /// Every live row of a table (deleted rows left out unless asked).
  Future<List<Map<String, dynamic>>> all(String schema, String table, {bool includeDeleted = false}) async {
    final r = await _db.query('rows',
        columns: ['data'],
        where: includeDeleted ? 'schema = ? and tbl = ?' : 'schema = ? and tbl = ? and deleted = 0',
        whereArgs: [schema, table]);
    return [for (final x in r) jsonDecode(x['data'] as String) as Map<String, dynamic>];
  }

  Future<Map<String, dynamic>?> get(String schema, String table, String id) async {
    final r = await _db.query('rows', columns: ['data', 'deleted'], where: 'schema = ? and tbl = ? and id = ?', whereArgs: [schema, table, id]);
    if (r.isEmpty || r.first['deleted'] == 1) return null;
    return jsonDecode(r.first['data'] as String) as Map<String, dynamic>;
  }

  /// Saves a local change and marks it for upload.
  Future<void> put(String schema, String table, String id, Map<String, dynamic> data, {bool notify = true}) async {
    await _db.rawInsert('''
      insert into rows (schema, tbl, id, data, dirty, deleted, rev) values (?, ?, ?, ?, 1, 0, 1)
      on conflict (schema, tbl, id) do update set data = excluded.data, dirty = 1, deleted = 0, rev = rows.rev + 1''',
        [schema, table, id, jsonEncode(data)]);
    if (notify) _changed(['$schema.$table']);
  }

  /// Saves several local changes in one transaction.
  Future<void> putAll(String schema, String table, Map<String, Map<String, dynamic>> rows) async {
    await _db.transaction((tx) async {
      for (final e in rows.entries) {
        await tx.rawInsert('''
          insert into rows (schema, tbl, id, data, dirty, deleted, rev) values (?, ?, ?, ?, 1, 0, 1)
          on conflict (schema, tbl, id) do update set data = excluded.data, dirty = 1, deleted = 0, rev = rows.rev + 1''',
            [schema, table, e.key, jsonEncode(e.value)]);
      }
    });
    _changed(['$schema.$table']);
  }

  /// Deletes a row locally. With [softColumn] set, the row keeps a timestamp in
  /// that column so the delete syncs to other devices; otherwise it is removed
  /// from the cloud on the next push.
  Future<void> remove(String schema, String table, String id, {String? softColumn = 'deleted_at'}) async {
    final cur = await _db.query('rows', columns: ['data'], where: 'schema = ? and tbl = ? and id = ?', whereArgs: [schema, table, id]);
    if (cur.isEmpty) return;
    final data = jsonDecode(cur.first['data'] as String) as Map<String, dynamic>;
    if (softColumn != null) data[softColumn] = DateTime.now().toUtc().toIso8601String();
    await _db.update('rows', {'data': jsonEncode(data), 'dirty': 1, 'deleted': 1},
        where: 'schema = ? and tbl = ? and id = ?', whereArgs: [schema, table, id]);
    await _db.rawUpdate('update rows set rev = rev + 1 where schema = ? and tbl = ? and id = ?', [schema, table, id]);
    _changed(['$schema.$table']);
  }

  /// Rows waiting to be uploaded.
  Future<List<LocalRow>> dirty(String schema, String table) async {
    final r = await _db.query('rows', where: 'schema = ? and tbl = ? and dirty = 1', whereArgs: [schema, table]);
    return [
      for (final x in r)
        LocalRow(
          schema: schema,
          table: table,
          id: x['id'] as String,
          data: jsonDecode(x['data'] as String) as Map<String, dynamic>,
          dirty: true,
          deleted: x['deleted'] == 1,
          rev: x['rev'] as int,
        )
    ];
  }

  Future<int> dirtyCount() async => Sqflite.firstIntValue(await _db.rawQuery('select count(*) from rows where dirty = 1')) ?? 0;

  /// Marks uploaded rows clean, unless they changed again since the upload began.
  /// Hard-deleted rows are dropped once their delete has gone up.
  Future<void> markClean(List<LocalRow> rows, {bool dropDeleted = false}) async {
    await _db.transaction((tx) async {
      for (final r in rows) {
        if (r.deleted && dropDeleted) {
          await tx.delete('rows', where: 'schema = ? and tbl = ? and id = ? and rev = ?', whereArgs: [r.schema, r.table, r.id, r.rev]);
        } else {
          await tx.update('rows', {'dirty': 0}, where: 'schema = ? and tbl = ? and id = ? and rev = ?', whereArgs: [r.schema, r.table, r.id, r.rev]);
        }
      }
    });
  }

  /// Writes rows that came from the cloud. Rows with unsent local edits win,
  /// so nothing typed offline is lost. Returns how many rows changed.
  Future<int> applyRemote(String schema, String table, List<Map<String, dynamic>> rows, {String key = 'id', String? softColumn = 'deleted_at'}) async {
    var n = 0;
    await _db.transaction((tx) async {
      for (final row in rows) {
        final id = '${row[key]}';
        final cur = await tx.query('rows', columns: ['dirty', 'data'], where: 'schema = ? and tbl = ? and id = ?', whereArgs: [schema, table, id]);
        if (cur.isNotEmpty && cur.first['dirty'] == 1) continue;
        final enc = jsonEncode(row);
        if (cur.isNotEmpty && cur.first['data'] == enc) continue;
        final del = softColumn != null && row[softColumn] != null;
        await tx.rawInsert('''
          insert into rows (schema, tbl, id, data, dirty, deleted, rev) values (?, ?, ?, ?, 0, ?, 0)
          on conflict (schema, tbl, id) do update set data = excluded.data, dirty = 0, deleted = excluded.deleted''',
            [schema, table, id, enc, del ? 1 : 0]);
        n++;
      }
    });
    if (n > 0) _changed(['$schema.$table']);
    return n;
  }

  Future<String?> meta(String key) async {
    final r = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    return r.isEmpty ? null : r.first['value'] as String?;
  }

  Future<void> setMeta(String key, String? value) async {
    if (value == null) {
      await _db.delete('meta', where: 'key = ?', whereArgs: [key]);
    } else {
      await _db.insert('meta', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// Wipes everything on this phone (used when a different account signs in).
  Future<void> clear() async {
    await _db.delete('rows');
    await _db.delete('meta');
    _changed(['*']);
  }

  Future<void> close() => _db.close();
}
