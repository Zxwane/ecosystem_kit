import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'local_store.dart';

/// Describes one cloud table that an app keeps a local copy of.
class SyncTable {
  const SyncTable(this.schema, this.table, {this.key = 'id', this.softDelete = true, this.cursorColumn = 'updated_at'});
  final String schema;
  final String table;
  /// The primary key column (settings tables use `key`).
  final String key;
  /// True when the table has a `deleted_at` column. Otherwise deletes are real deletes.
  final bool softDelete;
  final String cursorColumn;
  String get name => '$schema.$table';
}

enum SyncState { signedOut, idle, syncing, offline, error }

/// Pushes local changes up and pulls newer rows down, table by table.
///
/// Conflicts are simple: the server stamps `updated_at`, local rows with
/// unsent edits always win over pulled ones, and the last upload wins in
/// the cloud. That suits apps used by one person on one or two devices.
class SyncEngine extends ChangeNotifier with WidgetsBindingObserver {
  SyncEngine({required this.store, required this.client, required this.tables, this.debounce = const Duration(seconds: 2), this.every = const Duration(minutes: 5)});

  final LocalStore store;
  final SupabaseClient client;
  final List<SyncTable> tables;
  final Duration debounce;
  final Duration every;

  SyncState state = SyncState.signedOut;
  DateTime? lastSynced;
  String? lastError;
  int pending = 0;

  /// True while this phone gets its first copy of the account's rows, so a
  /// list with nothing in it yet can say so with a skeleton instead of an
  /// empty page. It ends with that sync, whatever came of it, and after
  /// [fillLimit] at the latest.
  bool get filling => _filling;
  bool _filling = false;

  /// The apps' own server calls give up after 12 seconds; this leaves room
  /// for two in a row. Past it the empty page shows and rows still
  /// appear as they land.
  static const fillLimit = Duration(seconds: 25);

  Timer? _debounceTimer;
  Timer? _periodic;
  bool _running = false;
  bool _again = false;
  StreamSubscription<AuthState>? _authSub;
  bool _pushingLocal = false;

  String? get userId => client.auth.currentUser?.id;

  /// Starts listening: syncs on sign-in, on app resume, after local edits and every few minutes.
  void start() {
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onLocalChange);
    _authSub = client.auth.onAuthStateChange.listen((s) async {
      if (s.event == AuthChangeEvent.signedIn || s.event == AuthChangeEvent.initialSession) {
        await _guardAccount();
        if (userId != null) unawaited(syncNow());
      } else if (s.event == AuthChangeEvent.signedOut) {
        state = SyncState.signedOut;
        notifyListeners();
      }
    });
    _periodic = Timer.periodic(every, (_) => syncNow());
    if (userId != null) unawaited(_guardAccount().then((_) => syncNow()));
  }

  /// If a different account signs in on this phone, start from a clean store
  /// so one person's rows never upload under another's account.
  Future<void> _guardAccount() async {
    final uid = userId;
    if (uid == null) return;
    final last = await store.meta('sync:user');
    if (last != null && last != uid) {
      await store.clear();
    }
    await store.setMeta('sync:user', uid);
  }

  void _onLocalChange() {
    if (_pushingLocal) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, syncNow);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = state;
    if (s == AppLifecycleState.resumed) syncNow();
    if (s == AppLifecycleState.paused) {
      _debounceTimer?.cancel();
      syncNow();
    }
  }

  /// Runs one push and pull. Safe to call often; overlapping calls are folded.
  Future<void> syncNow() async {
    if (userId == null) {
      state = SyncState.signedOut;
      pending = await store.dirtyCount();
      notifyListeners();
      return;
    }
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    Timer? limit;
    try {
      _filling = await _neverPulled();
      if (_filling) limit = Timer(fillLimit, _filled);
      state = SyncState.syncing;
      notifyListeners();
      for (final t in tables) {
        await _push(t);
      }
      for (final t in tables) {
        await _pull(t);
      }
      // The app reads the new rows a moment after they land.
      if (_filling) await Future<void>.delayed(const Duration(milliseconds: 300));
      lastSynced = DateTime.now();
      lastError = null;
      state = SyncState.idle;
    } on AuthException catch (e) {
      lastError = e.message;
      state = SyncState.error;
    } on PostgrestException catch (e) {
      lastError = e.message;
      state = SyncState.error;
    } catch (e) {
      lastError = '$e';
      state = SyncState.offline;
    } finally {
      pending = await store.dirtyCount();
      _running = false;
      limit?.cancel();
      _filling = false;
      notifyListeners();
      if (_again) {
        _again = false;
        unawaited(syncNow());
      }
    }
  }

  void _filled() {
    if (!_filling) return;
    _filling = false;
    notifyListeners();
  }

  /// Every table leaves a mark once it has come down whole, even an empty one.
  Future<bool> _neverPulled() async {
    for (final t in tables) {
      if (await store.meta('pull:${t.name}') == null) return true;
    }
    return false;
  }

  Map<String, dynamic> _upload(Map<String, dynamic> row, String uid) {
    final m = Map<String, dynamic>.from(row)..remove('updated_at');
    m['owner_id'] = uid;
    return m;
  }

  Future<void> _push(SyncTable t) async {
    final rows = await store.dirty(t.schema, t.table);
    if (rows.isEmpty) return;
    final uid = userId!;
    final q = client.schema(t.schema).from(t.table);
    final hardDeletes = t.softDelete ? <LocalRow>[] : rows.where((r) => r.deleted).toList();
    final ups = rows.where((r) => !hardDeletes.contains(r)).toList();
    for (var i = 0; i < ups.length; i += 200) {
      final chunk = ups.sublist(i, i + 200 > ups.length ? ups.length : i + 200);
      await q.upsert([for (final r in chunk) _upload(r.data, uid)], onConflict: t.key == 'id' ? 'id' : 'owner_id,${t.key}', defaultToNull: false);
      await store.markClean(chunk);
    }
    for (final r in hardDeletes) {
      await q.delete().eq(t.key, r.id);
    }
    if (hardDeletes.isNotEmpty) await store.markClean(hardDeletes, dropDeleted: true);
  }

  Future<void> _pull(SyncTable t) async {
    final ck = 'pull:${t.name}';
    var cursor = await store.meta(ck) ?? '1970-01-01T00:00:00Z';
    while (true) {
      // Step back two minutes so rows stamped by slower transactions are not skipped.
      final since = DateTime.parse(cursor).subtract(const Duration(minutes: 2)).toUtc().toIso8601String();
      final List<dynamic> got = await client
          .schema(t.schema)
          .from(t.table)
          .select()
          .gt(t.cursorColumn, since)
          .order(t.cursorColumn, ascending: true)
          .limit(1000);
      if (got.isEmpty) break;
      final rows = [for (final g in got) Map<String, dynamic>.from(g as Map)..remove('owner_id')];
      _pushingLocal = true;
      try {
        await store.applyRemote(t.schema, t.table, rows, key: t.key, softColumn: t.softDelete ? 'deleted_at' : null);
      } finally {
        _pushingLocal = false;
      }
      final last = rows.last[t.cursorColumn] as String;
      if (last == cursor || got.length < 1000) {
        cursor = last;
        break;
      }
      cursor = last;
    }
    await store.setMeta(ck, cursor);
  }

  /// Forgets pull cursors so the next sync downloads everything again.
  Future<void> resetCursors() async {
    for (final t in tables) {
      await store.setMeta('pull:${t.name}', null);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_onLocalChange);
    _authSub?.cancel();
    _debounceTimer?.cancel();
    _periodic?.cancel();
    super.dispose();
  }
}
