import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/account.dart';
import '../auth/links.dart';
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

  /// Give this to MaterialApp.navigatorKey, so links from Ecosystem's emails
  /// (a password reset, a confirmed email) can open the right screen.
  static final navigatorKey = GlobalKey<NavigatorState>();

  /// Call once from main() before runApp.
  ///
  /// [url] and [publishableKey] are the Ecosystem project's public values.
  /// [storeName] names the phone's local database (one per app).
  /// [authRedirect] is the app's own link, like `com.sillygooseapps.timeline://auth`.
  /// Email links come back to it, so the app needs a matching intent filter, and
  /// Ecosystem's Auth settings must list it under Redirect URLs.
  static Future<EcoBackend> init({
    required String url,
    required String publishableKey,
    required String storeName,
    required List<SyncTable> tables,
    String? authRedirect,
  }) async {
    EcoAuthLinks.redirect = authRedirect;
    await Supabase.initialize(url: url, publishableKey: publishableKey);
    final store = await LocalStore.open(storeName);
    final sync = SyncEngine(store: store, client: Supabase.instance.client, tables: tables)..start();
    final profile = EcoProfile(store, Supabase.instance.client);
    EcoAuthLinks.start(profile, navigatorKey);
    return EcoBackend._(store, sync, profile);
  }
}
