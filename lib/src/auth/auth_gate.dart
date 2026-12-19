import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/eco_theme.dart';
import '../widgets/basics.dart';
import 'links.dart';

/// Shows a sign-in screen for the shared Ecosystem account.
///
/// Apps are local first, so they work before anyone signs in; signing in
/// turns on sync. One account covers every app in the ecosystem.
class EcoSignInScreen extends StatefulWidget {
  const EcoSignInScreen({super.key, required this.appName, this.onDone, this.blurb});
  final String appName;
  final String? blurb;
  final VoidCallback? onDone;

  @override
  State<EcoSignInScreen> createState() => _EcoSignInScreenState();
}

enum _Mode { signIn, signUp }

class _EcoSignInScreenState extends State<EcoSignInScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  _Mode _mode = _Mode.signIn;
  bool _busy = false;
  String? _msg;
  bool _msgIsError = false;

  SupabaseClient get _c => Supabase.instance.client;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final email = _email.text.trim(), pass = _pass.text;
    if (!email.contains('@') || pass.length < 6) {
      setState(() {
        _msg = 'Enter your email and a password of at least 6 characters.';
        _msgIsError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      if (_mode == _Mode.signIn) {
        await _c.auth.signInWithPassword(email: email, password: pass);
        if (mounted) widget.onDone?.call();
      } else {
        final r = await _c.auth.signUp(email: email, password: pass, emailRedirectTo: EcoAuthLinks.redirect);
        if (r.session != null) {
          if (mounted) widget.onDone?.call();
        } else {
          setState(() {
            _msg = 'Check your email and open the confirmation link, then come back and sign in.';
            _msgIsError = false;
            _mode = _Mode.signIn;
          });
        }
      }
    } on AuthException catch (e) {
      setState(() {
        _msg = e.message;
        _msgIsError = true;
      });
    } catch (_) {
      setState(() {
        _msg = 'Can\u2019t reach the server. Check your connection and try again.';
        _msgIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() {
        _msg = 'Type your email first.';
        _msgIsError = true;
      });
      return;
    }
    try {
      await _c.auth.resetPasswordForEmail(email, redirectTo: EcoAuthLinks.redirect);
      setState(() {
        _msg = 'If that email has an account, a reset link is on its way.';
        _msgIsError = false;
      });
    } catch (_) {
      setState(() {
        _msg = 'Couldn\u2019t send that just now. Try again in a moment.';
        _msgIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final up = _mode == _Mode.signUp;
    return Scaffold(
      appBar: AppBar(backgroundColor: t.bg, elevation: 0, scrolledUnderElevation: 0),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
          Text(up ? 'Create your account' : 'Sign in', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.05)),
          const SizedBox(height: 8),
          Text(widget.blurb ?? 'One account for ${widget.appName} and the rest of your apps. Your data stays on this phone too, so it works offline.',
              style: TextStyle(color: t.mute, fontSize: 16)),
          const SizedBox(height: 26),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'Email'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _pass,
            obscureText: true,
            autofillHints: [up ? AutofillHints.newPassword : AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _go(),
            decoration: const InputDecoration(hintText: 'Password'),
          ),
          if (_msg != null) ...[
            const SizedBox(height: 14),
            Text(_msg!, style: TextStyle(color: _msgIsError ? t.now : t.acc, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 20),
          EcoButton(label: _busy ? 'One moment\u2026' : (up ? 'Create account' : 'Sign in'), expand: true, onTap: _busy ? null : _go),
          const SizedBox(height: 8),
          EcoButton(
            label: up ? 'I already have an account' : 'New here? Create an account',
            kind: EcoButtonKind.quiet,
            expand: true,
            onTap: _busy ? null : () => setState(() => _mode = up ? _Mode.signIn : _Mode.signUp),
          ),
          if (!up) EcoButton(label: 'Forgot password', kind: EcoButtonKind.quiet, expand: true, onTap: _busy ? null : _reset),
        ]),
      ),
    );
  }
}
