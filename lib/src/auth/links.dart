import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/eco_theme.dart';
import '../widgets/basics.dart';
import '../widgets/overlays.dart';
import 'account.dart';

/// Links from Ecosystem's emails (confirm sign-up, confirm a new email, reset a
/// password) open the app through its own link, set with
/// `EcoBackend.init(authRedirect: ...)`. Supabase signs the person in from the
/// link by itself; this adds what the person sees after that.
class EcoAuthLinks {
  EcoAuthLinks._();

  /// The app's own link, like `com.sillygooseapps.timeline://auth`.
  static String? redirect;

  static StreamSubscription<AuthState>? _auth;
  static StreamSubscription<Uri>? _links;

  static void start(EcoProfile profile, GlobalKey<NavigatorState> nav) {
    _auth?.cancel();
    _links?.cancel();
    _auth = profile.client.auth.onAuthStateChange.listen((s) {
      if (s.event == AuthChangeEvent.passwordRecovery) {
        _when(nav, (n) => n.push(MaterialPageRoute(builder: (_) => EcoNewPasswordScreen(profile: profile))));
      }
    }, onError: (_) {});
    final r = redirect == null ? null : Uri.tryParse(redirect!);
    if (r == null) return;
    _links = AppLinks().uriLinkStream.listen((uri) {
      if (uri.scheme != r.scheme) return;
      final f = Uri.splitQueryString(uri.fragment);
      bool has(String k) => uri.queryParameters.containsKey(k) || f.containsKey(k);
      final String text;
      if (has('error') || has('error_code') || has('error_description')) {
        text = 'That link has expired or was already used. Ask for a new one.';
      } else if (has('message')) {
        // Supabase sends one link to each inbox when the email changes.
        text = 'Got it. Now open the link in your other inbox to finish.';
      } else if (has('code') || has('access_token')) {
        text = 'Link confirmed.';
        unawaited(profile.refresh());
      } else {
        return;
      }
      _when(nav, (n) => EcoToast.show(n.overlay!.context, text, duration: const Duration(seconds: 4)));
    }, onError: (_) {});
  }

  /// Runs [fn] once the app's navigator is on screen (a link can open the app cold).
  static void _when(GlobalKey<NavigatorState> nav, void Function(NavigatorState n) fn, [int tries = 0]) {
    final n = nav.currentState;
    if (n != null && n.overlay != null) {
      fn(n);
    } else if (tries < 40) {
      Future.delayed(const Duration(milliseconds: 250), () => _when(nav, fn, tries + 1));
    }
  }
}

/// Opened by a password reset link: the person is signed in and picks a new password.
class EcoNewPasswordScreen extends StatefulWidget {
  const EcoNewPasswordScreen({super.key, required this.profile});
  final EcoProfile profile;

  @override
  State<EcoNewPasswordScreen> createState() => _EcoNewPasswordScreenState();
}

class _EcoNewPasswordScreenState extends State<EcoNewPasswordScreen> {
  final _new = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_new.text.length < 6) return setState(() => _err = 'Use at least 6 characters.');
    if (_new.text != _again.text) return setState(() => _err = 'The passwords don\u2019t match.');
    setState(() {
      _busy = true;
      _err = null;
    });
    String? err;
    try {
      await widget.profile.client.auth.updateUser(UserAttributes(password: _new.text));
    } on AuthException catch (e) {
      err = e.message;
    } catch (_) {
      err = 'Can\u2019t reach the server. Check your connection and try again.';
    }
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _err = err;
      });
      return;
    }
    final nav = Navigator.of(context);
    nav.pop();
    EcoToast.show(nav.overlay!.context, 'Password changed.');
  }

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: t.bg, elevation: 0, scrolledUnderElevation: 0),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
          const Text('New password', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.05)),
          const SizedBox(height: 8),
          Text('You opened a reset link, so you\u2019re signed in. Pick a new password for all your apps.', style: TextStyle(color: t.mute, fontSize: 16)),
          const SizedBox(height: 22),
          TextField(controller: _new, obscureText: true, autofillHints: const [AutofillHints.newPassword], decoration: const InputDecoration(hintText: 'New password')),
          const SizedBox(height: 10),
          TextField(
            controller: _again,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(hintText: 'New password again'),
          ),
          if (_err != null) ...[
            const SizedBox(height: 14),
            Text(_err!, style: TextStyle(color: t.now, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 20),
          EcoButton(label: _busy ? 'Saving\u2026' : 'Save password', expand: true, onTap: _busy ? null : _save),
        ]),
      ),
    );
  }
}
