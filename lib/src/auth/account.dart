import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/local_store.dart';
import '../theme/eco_theme.dart';
import '../widgets/basics.dart';
import '../widgets/parts.dart';
import 'links.dart';

/// The signed-in person's shared profile (core.profiles), used by every app.
/// The username is kept on the phone too, so it shows offline.
///
/// core.profiles holds the username in lower case, so its unique rule keeps
/// one owner per name whatever the capitals. The capitals as typed live in
/// the account's own metadata and are what the apps show.
class EcoProfile extends ChangeNotifier {
  EcoProfile(this.store, this.client) {
    _sub = client.auth.onAuthStateChange.listen((_) => refresh());
    _boot();
  }

  final LocalStore store;
  final SupabaseClient client;
  StreamSubscription<AuthState>? _sub;
  /// The username in lower case, as core.profiles keeps it.
  String? username;

  /// The username with the capitals it was typed with.
  String? get displayName {
    final u = username;
    if (u == null || u.isEmpty) return u;
    final typed = (user?.userMetadata?[_caseKey] as String?) ?? _cachedCase;
    return typed != null && typed.toLowerCase() == u ? typed : u;
  }

  String? _cachedCase;

  User? get user => client.auth.currentUser;
  String? get email => user?.email;

  /// An email change that still waits for its confirmation links.
  String? get pendingEmail {
    final n = user?.newEmail;
    return n == null || n.isEmpty ? null : n;
  }

  /// What the apps show for the account: the username, or the email until one is set.
  String get shown => (username?.isNotEmpty ?? false) ? displayName! : (email ?? 'Signed in');

  static const _key = 'profile.username';
  static const _caseKeyLocal = 'profile.usernameCase';
  static const _caseKey = 'username_case';
  static final pattern = RegExp(r'^[A-Za-z0-9_.]{3,24}$');

  Future<void> _boot() async {
    username = await store.meta(_key);
    _cachedCase = await store.meta(_caseKeyLocal);
    notifyListeners();
    await refresh();
  }

  /// Reads the profile from Ecosystem when signed in; clears it when signed out.
  Future<void> refresh() async {
    final u = user;
    if (u == null) {
      if (username != null || _cachedCase != null) {
        username = null;
        _cachedCase = null;
        await store.setMeta(_key, null);
        await store.setMeta(_caseKeyLocal, null);
        notifyListeners();
      }
      return;
    }
    try {
      final r = await client.schema('core').from('profiles').select('username').eq('id', u.id).maybeSingle();
      final v = r?['username'] as String?;
      if (v != username) {
        username = v;
        await store.setMeta(_key, v);
      }
      final typed = u.userMetadata?[_caseKey] as String?;
      if (typed != null && typed != _cachedCase) {
        _cachedCase = typed;
        await store.setMeta(_caseKeyLocal, typed);
      }
    } catch (_) {
      // Offline: keep the copy on the phone.
    }
    notifyListeners();
  }

  /// Saves a new username. Returns null when saved, or the reason it wasn't.
  Future<String?> setUsername(String raw) async {
    final u = user;
    if (u == null) return 'Sign in first.';
    final typed = raw.trim();
    final v = typed.toLowerCase();
    if (v.isEmpty) {
      try {
        await client.schema('core').from('profiles').upsert({'id': u.id, 'username': null});
      } catch (_) {
        return 'Can\u2019t reach the server. Check your connection and try again.';
      }
      username = null;
      await store.setMeta(_key, null);
      notifyListeners();
      return null;
    }
    if (!pattern.hasMatch(typed)) return 'Use 3 to 24 letters, numbers, dots or underscores.';
    try {
      await client.schema('core').from('profiles').upsert({'id': u.id, 'username': v});
    } on PostgrestException catch (e) {
      return e.code == '23505' ? 'That username is taken.' : 'Couldn\u2019t save that: ${e.message}';
    } catch (_) {
      return 'Can\u2019t reach the server. Check your connection and try again.';
    }
    try {
      await client.auth.updateUser(UserAttributes(data: {_caseKey: typed}));
    } catch (_) {
      // The name is saved; it shows in lower case until this goes through.
    }
    username = v;
    _cachedCase = typed;
    await store.setMeta(_key, v);
    await store.setMeta(_caseKeyLocal, typed);
    notifyListeners();
    return null;
  }

  /// Asks Ecosystem to move the account to [raw]. Supabase sends confirmation
  /// links, and the change happens once they are opened.
  Future<String?> changeEmail(String raw) async {
    final v = raw.trim();
    if (!v.contains('@') || v.length < 5) return 'Enter a full email address.';
    if (v.toLowerCase() == (email ?? '').toLowerCase()) return 'That\u2019s already your email.';
    try {
      await client.auth.updateUser(UserAttributes(email: v), emailRedirectTo: EcoAuthLinks.redirect);
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'Can\u2019t reach the server. Check your connection and try again.';
    }
    notifyListeners();
    return null;
  }

  /// Checks [current] and then sets [next] as the password.
  Future<String?> changePassword(String current, String next) async {
    final e = email;
    if (e == null) return 'Sign in first.';
    if (next.length < 6) return 'Use at least 6 characters for the new password.';
    try {
      await client.auth.signInWithPassword(email: e, password: current);
    } on AuthException {
      return 'Your current password isn\u2019t right.';
    } catch (_) {
      return 'Can\u2019t reach the server. Check your connection and try again.';
    }
    try {
      await client.auth.updateUser(UserAttributes(password: next));
    } on AuthException catch (x) {
      return x.message;
    } catch (_) {
      return 'Can\u2019t reach the server. Check your connection and try again.';
    }
    return null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// The account page shared by every app: username, email and password.
class EcoAccountScreen extends StatefulWidget {
  const EcoAccountScreen({super.key, required this.profile});
  final EcoProfile profile;

  @override
  State<EcoAccountScreen> createState() => _EcoAccountScreenState();
}

class _EcoAccountScreenState extends State<EcoAccountScreen> {
  late final _name = TextEditingController(text: widget.profile.displayName ?? '');
  final _email = TextEditingController();
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _again = TextEditingController();
  final _busy = <String>{};
  final _msg = <String, (String, bool)>{};

  EcoProfile get p => widget.profile;

  @override
  void dispose() {
    for (final c in [_name, _email, _cur, _new, _again]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(String k, Future<String?> Function() fn, String ok) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy.add(k);
      _msg.remove(k);
    });
    final err = await fn();
    if (!mounted) return;
    setState(() {
      _busy.remove(k);
      _msg[k] = err == null ? (ok, false) : (err, true);
    });
  }

  Widget _note(String k) {
    final m = _msg[k];
    if (m == null) return const SizedBox.shrink();
    final t = EcoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(m.$1, style: TextStyle(color: m.$2 ? t.now : t.acc, fontSize: 15, fontWeight: FontWeight.w600)),
    );
  }

  Widget _field(TextEditingController c, String hint, {bool secret = false, TextInputType? type, List<String>? fill}) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(controller: c, obscureText: secret, keyboardType: type, autofillHints: fill, autocorrect: false, decoration: ecoField(context, hint: hint)),
      );

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: t.bg, elevation: 0, scrolledUnderElevation: 0),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: p,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
            const Text('Account', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.05)),
            const SizedBox(height: 6),
            Text('One account for all your apps. Changes here show in each of them.', style: TextStyle(color: t.mute, fontSize: 16)),
            EcoGroup2(title: 'Username', children: [
              const EcoHint('Shown instead of your email. Letters, numbers, dots and underscores.', top: 0),
              _field(_name, 'Like remus'),
              _note('name'),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: EcoButton(
                  label: _busy.contains('name') ? 'Saving\u2026' : 'Save username',
                  expand: true,
                  onTap: _busy.contains('name') ? null : () => _run('name', () => p.setUsername(_name.text), 'Saved.'),
                ),
              ),
            ]),
            EcoGroup2(title: 'Email', children: [
              EcoHint('Signed in as ${p.email ?? ''}', top: 0),
              if (p.pendingEmail != null) EcoHint('Waiting for you to confirm ${p.pendingEmail}.'),
              _field(_email, 'New email', type: TextInputType.emailAddress, fill: const [AutofillHints.email]),
              _note('email'),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: EcoButton(
                  label: _busy.contains('email') ? 'Sending\u2026' : 'Change email',
                  kind: EcoButtonKind.plain,
                  expand: true,
                  onTap: _busy.contains('email')
                      ? null
                      : () => _run('email', () => p.changeEmail(_email.text),
                          'Check both inboxes and open the confirmation links. Your email changes once they\u2019re opened, and you sign in with the new one after that.'),
                ),
              ),
            ]),
            EcoGroup2(title: 'Password', children: [
              _field(_cur, 'Current password', secret: true, fill: const [AutofillHints.password]),
              _field(_new, 'New password', secret: true, fill: const [AutofillHints.newPassword]),
              _field(_again, 'New password again', secret: true, fill: const [AutofillHints.newPassword]),
              _note('pass'),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: EcoButton(
                  label: _busy.contains('pass') ? 'Saving\u2026' : 'Change password',
                  kind: EcoButtonKind.plain,
                  expand: true,
                  onTap: _busy.contains('pass')
                      ? null
                      : () {
                          if (_new.text != _again.text) {
                            setState(() => _msg['pass'] = ('The new passwords don\u2019t match.', true));
                            return;
                          }
                          _run('pass', () async {
                            final e = await p.changePassword(_cur.text, _new.text);
                            if (e == null) {
                              _cur.clear();
                              _new.clear();
                              _again.clear();
                            }
                            return e;
                          }, 'Password changed.');
                        },
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
