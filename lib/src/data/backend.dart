import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/account.dart';
import 'local_store.dart';
import 'sync.dart';

/// Everything an app needs to talk to the shared Ecosystem project.
class EcoBackend {
  EcoBackend._(this.store, this.sync, this.profile);
  final LocalStore store;
  final SyncEngine sync;
  /// The shared profile: username, email and password changes.
  final EcoProfile profile;

  SupabaseClient get client => Supabase.instance.client;
  User? get user => client.auth.currentUser;

  /// Call once from main() before runApp.
  ///
  /// [url] and [publishableKey] are the Ecosystem project's public values.
  /// [storeName] names the phone's local database (one per app).
  static Future<EcoBackend> init({required String url, required String publishableKey, required String storeName, required List<SyncTable> tables}) async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
    final store = await LocalStore.open(storeName);
    final sync = SyncEngine(store: store, client: Supabase.instance.client, tables: tables)..start();
    return EcoBackend._(store, sync, EcoProfile(store, Supabase.instance.client));
  }
}
