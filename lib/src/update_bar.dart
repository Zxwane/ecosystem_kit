import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'motion.dart';
import 'theme/eco_theme.dart';

/// Whether the release [tag], like `v0.1.31`, is newer than the version
/// [current], like `0.1.30`. False when either can't be read.
bool ecoIsNewer(String tag, String current) {
  List<int>? parts(String s) {
    final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)').firstMatch(s.trim());
    return m == null ? null : [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
  }

  final a = parts(tag), b = parts(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// A slim bar above the app that says when a newer version is out. Put it in
/// MaterialApp's builder, around the child.
///
/// It looks each time the app is opened. Offline, up to date or anywhere but
/// Android, it shows nothing. It pushes the page down rather than covering it.
class EcoUpdateBar extends StatefulWidget {
  const EcoUpdateBar({super.key, required this.app, required this.server, required this.version, required this.open, required this.child, @visibleForTesting this.latest});

  /// The app's name, which is also its repo's name on GitHub.
  final String app;

  /// The Ecosystem project's address. Its `latest` function knows the releases.
  final String server;

  /// The version that is installed.
  final Future<String> Function() version;

  /// Opens the release's page. True when it opened.
  final Future<bool> Function(Uri page) open;
  final Widget child;

  /// Stands in for the server in tests.
  final Future<String?> Function()? latest;

  @override
  State<EcoUpdateBar> createState() => _EcoUpdateBarState();
}

class _EcoUpdateBarState extends State<EcoUpdateBar> with WidgetsBindingObserver {
  /// Coming back within this time doesn't count as opening the app again, so
  /// a glance at another app won't bring back a bar that was just closed.
  static const _again = Duration(minutes: 10);

  /// Long enough for a slow mobile connection. Nothing waits for it.
  static const _patience = Duration(seconds: 8);

  String? _tag;
  DateTime? _looked;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _look();
  }

  Future<void> _look() async {
    if (widget.latest == null && (kIsWeb || !Platform.isAndroid)) return;
    final last = _looked;
    if (_busy || (last != null && DateTime.now().difference(last) < _again)) return;
    _busy = true;
    try {
      final current = await widget.version();
      final tag = await (widget.latest ?? _ask)();
      if (tag == null) return;
      _looked = DateTime.now();
      if (mounted) setState(() => _tag = ecoIsNewer(tag, current) ? tag : null);
    } catch (_) {
      // Offline or no answer. The next opening tries again.
    } finally {
      _busy = false;
    }
  }

  Future<String?> _ask() async {
    final client = HttpClient();
    try {
      return await () async {
        final req = await client.getUrl(Uri.parse('${widget.server}/functions/v1/latest').replace(queryParameters: {'app': widget.app.toLowerCase()}));
        final res = await req.close();
        if (res.statusCode != HttpStatus.ok) return null;
        final body = jsonDecode(await utf8.decodeStream(res));
        return body is Map && body['tag'] is String ? body['tag'] as String : null;
      }()
          .timeout(_patience);
    } finally {
      client.close(force: true);
    }
  }

  void _hide() => setState(() => _tag = null);

  Future<void> _update(String tag) async {
    try {
      final opened = await widget.open(Uri.parse('https://github.com/Zxwane/${widget.app}/releases/tag/$tag'));
      if (opened && mounted) _hide();
    } catch (_) {
      // Nothing could open the page, so the bar stays.
    }
  }

  @override
  Widget build(BuildContext context) {
    final tag = _tag;
    final media = MediaQuery.of(context);
    // The same widgets with and without the bar, so the app below keeps its state.
    return Column(children: [
      AnimatedSize(
        duration: EcoMotion.base,
        curve: EcoMotion.ease,
        alignment: Alignment.topCenter,
        child: tag == null ? const SizedBox(width: double.infinity) : _bar(context, tag),
      ),
      Expanded(
        child: MediaQuery(
          data: tag == null ? media : media.removePadding(removeTop: true),
          // A page hides what is behind it from screen readers. This keeps the
          // bar out of that.
          child: Semantics(container: true, child: widget.child),
        ),
      ),
    ]);
  }

  Widget _bar(BuildContext context, String tag) {
    final t = EcoTokens.of(context);
    return Material(
      color: t.panel,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 4, 4),
          child: Row(children: [
            Expanded(child: Text('${widget.app} $tag is out', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.ink, fontSize: 15, fontWeight: FontWeight.w600))),
            const SizedBox(width: 8),
            Material(
              color: t.sun,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _update(tag),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  child: Text('Update', style: TextStyle(color: t.sunInk, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            // No tooltip: there is no overlay above the navigator to show it in.
            IconButton(onPressed: _hide, icon: Icon(Icons.close_rounded, size: 20, color: t.mute, semanticLabel: 'Not now')),
          ]),
        ),
      ),
    );
  }
}
