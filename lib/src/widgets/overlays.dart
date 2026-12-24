import 'dart:async';
import 'package:flutter/material.dart';
import '../motion.dart';
import '../theme/eco_theme.dart';
import 'basics.dart';

/// Opens a bottom sheet that slides up with the shared easing.
Future<T?> showEcoSheet<T>(BuildContext context, {required WidgetBuilder builder, bool scrollable = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: const AnimationStyle(duration: EcoMotion.sheet, reverseDuration: EcoMotion.fast, curve: EcoMotion.ease),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: builder(ctx),
    ),
  );
}

/// The confirm step used before any action. Returns true only on the main button.
/// With [danger], the main button reads in red, as for deletes.
Future<bool> ecoConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirm = 'OK',
  String cancel = 'Cancel',
  bool danger = false,
}) async {
  final r = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancel,
    barrierColor: ecoDialogBarrier(context),
    transitionDuration: const Duration(milliseconds: 240),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(CurvedAnimation(parent: a, curve: EcoMotion.ease)), child: child),
    ),
    pageBuilder: (ctx, _, _) => EcoDialog(
      title: title,
      message: message,
      actions: [
        EcoDialogAction(label: cancel, kind: EcoButtonKind.plain, onTap: () => Navigator.pop(ctx, false)),
        EcoDialogAction(label: confirm, kind: danger ? EcoButtonKind.danger : EcoButtonKind.primary, onTap: () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  return r ?? false;
}

/// Asks which showings of a repeating block a change covers. Each choice is
/// its own confirmation; Cancel returns null.
Future<String?> ecoScope(BuildContext context, {required String title, required String message, required List<(String, String)> options}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cancel',
    barrierColor: ecoDialogBarrier(context),
    transitionDuration: const Duration(milliseconds: 240),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(CurvedAnimation(parent: a, curve: EcoMotion.ease)), child: child),
    ),
    pageBuilder: (ctx, _, _) => _Cf(
      title: title,
      message: message,
      column: true,
      actions: [
        for (final o in options) Padding(padding: const EdgeInsets.only(bottom: 8), child: EcoButton(label: o.$2, kind: EcoButtonKind.plain, height: 48, expand: true, onTap: () => Navigator.pop(ctx, o.$1))),
        EcoButton(label: 'Cancel', kind: EcoButtonKind.plain, height: 52, expand: true, onTap: () => Navigator.pop(ctx)),
      ],
    ),
  );
}

/// A dialog in the same style as [ecoConfirm] with a body of its own, such as
/// a small form. [body] and [actions] get the dialog's context, so a button
/// can pop it with a value. Tapping outside returns null.
Future<T?> showEcoDialog<T>(
  BuildContext context, {
  required String title,
  String? message,
  required WidgetBuilder body,
  required List<Widget> Function(BuildContext ctx) actions,
  String barrierLabel = 'Cancel',
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: barrierLabel,
    barrierColor: ecoDialogBarrier(context),
    transitionDuration: const Duration(milliseconds: 240),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(CurvedAnimation(parent: a, curve: EcoMotion.ease)), child: child),
    ),
    pageBuilder: (ctx, _, _) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: _Cf(title: title, message: message, body: body(ctx), actions: actions(ctx)),
    ),
  );
}

/// The dim drawn over the page behind every pop-up. It is dark enough that
/// rows and buttons behind a pop-up fall right back and never read as part of it.
Color ecoDialogBarrier(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? const Color(0xCC000000) : const Color(0x8C000000);

/// The pop-up card's own surface: a shade lighter than the cards behind it
/// in dark mode, white in light mode, with a faint outline, and a lighter
/// fill for plain buttons so Cancel reads as part of the panel.
({Color panel, Color edge, Color button}) ecoDialogLook(BuildContext context) {
  final t = EcoTokens.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark
      ? (panel: Color.lerp(t.panel, t.ink, 0.05)!, edge: Color.lerp(t.panel, t.ink, 0.12)!, button: Color.lerp(t.panel, t.ink, 0.10)!)
      : (panel: t.sheet, edge: Color.lerp(t.line, t.ink, 0.04)!, button: t.panel);
}

/// The pop-up card itself, for an app's own pop-ups that can't use [EcoDialog].
class EcoDialogCard extends StatelessWidget {
  const EcoDialogCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = ecoDialogLook(context);
    return Material(
      color: look.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: BorderSide(color: look.edge)),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Gives plain buttons inside a pop-up the panel's lighter button fill.
class EcoDialogButtons extends StatelessWidget {
  const EcoDialogButtons({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = EcoTokens.of(context);
    return Theme(data: theme.copyWith(extensions: [...theme.extensions.values.where((e) => e is! EcoTokens), t.copyWith(panel: ecoDialogLook(context).button)]), child: child);
  }
}

/// One button in an [EcoDialog].
class EcoDialogAction {
  const EcoDialogAction({required this.label, required this.onTap, this.kind = EcoButtonKind.plain});
  final String label;
  final VoidCallback onTap;
  final EcoButtonKind kind;
}

/// The shared pop-up card: a bold title, a quiet line of explanation, any
/// extra content, then the buttons side by side in equal widths, Cancel
/// first and the main action last. They always stay side by side; a label
/// too long for its half shrinks to fit rather than being cut short.
class EcoDialog extends StatelessWidget {
  const EcoDialog({super.key, this.title, this.message, this.body, required this.actions});
  final String? title;
  final String? message;
  final Widget? body;
  final List<EcoDialogAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Center(
      child: EcoDialogCard(
        child: Container(
          width: (MediaQuery.sizeOf(context).width - 48).clamp(0, 340),
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 96),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (title != null && title!.isNotEmpty) ...[
                Text(title!, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.2, color: t.ink)),
                const SizedBox(height: 6),
              ],
              if (message != null && message!.isNotEmpty) Text(message!, style: TextStyle(color: t.mute, fontSize: 16, height: 1.45)),
              const SizedBox(height: 18),
              if (body != null) ...[body!, const SizedBox(height: 18)],
              EcoDialogButtons(
                child: Row(children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: EcoButton(label: actions[i].label, kind: actions[i].kind, height: 46, padX: 10, expand: true, shrink: true, onTap: actions[i].onTap)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Cf extends StatelessWidget {
  const _Cf({required this.title, this.message, required this.actions, this.column = false, this.body});
  final String title;
  final String? message;
  final List<Widget> actions;
  final bool column;
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Center(
      child: EcoDialogCard(
        child: Container(
          width: (MediaQuery.sizeOf(context).width - 48).clamp(0, 340),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.2)),
            const SizedBox(height: 6),
            if (message != null && message!.isNotEmpty) Text(message!, style: TextStyle(color: t.mute, fontSize: 16, height: 1.45)),
            const SizedBox(height: 18),
            if (body != null) ...[body!, const SizedBox(height: 18)],
            EcoDialogButtons(
              child: column
                  ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: actions)
                  : Row(children: [
                      for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: actions[i])],
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A slim pill message near the bottom of the screen, with an optional Undo.
class EcoToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(BuildContext context, String message, {String? action, VoidCallback? onAction, Duration? duration}) {
    final d = duration ?? Duration(milliseconds: action == null ? 2600 : 6000);
    hide();
    // A context above the overlay, like a navigator's own after a sheet pops,
    // still finds it through the root navigator.
    final overlay = Navigator.maybeOf(context, rootNavigator: true)?.overlay ?? Overlay.of(context, rootOverlay: true);
    final t = EcoTokens.of(context);
    _entry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: 86,
        right: 86,
        bottom: 92 + MediaQuery.paddingOf(ctx).bottom,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 250),
            curve: EcoMotion.ease,
            builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child)),
            child: Material(
              color: t.ink,
              borderRadius: BorderRadius.circular(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, maxWidth: 420),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, action == null ? 16 : 4, 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.bg, fontSize: 14))),
                    if (action != null) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: t.sun,
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () {
                            hide();
                            onAction?.call();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
                            child: Text(action, style: TextStyle(color: t.sunInk, fontWeight: FontWeight.w700, fontSize: 14)),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
    _timer = Timer(d, hide);
  }

  static void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

/// A minus and plus pair that repeats while held.
class EcoHoldStepper extends StatefulWidget {
  const EcoHoldStepper({super.key, required this.label, required this.onStep, this.repeatEvery = const Duration(milliseconds: 110), this.canDown = true, this.canUp = true});
  final String label;
  final void Function(int dir) onStep;
  final Duration repeatEvery;
  final bool canDown;
  final bool canUp;

  @override
  State<EcoHoldStepper> createState() => _EcoHoldStepperState();
}

class _EcoHoldStepperState extends State<EcoHoldStepper> {
  Timer? _hold;

  void _start(int dir) {
    widget.onStep(dir);
    _hold?.cancel();
    _hold = Timer(const Duration(milliseconds: 380), () {
      _hold = Timer.periodic(widget.repeatEvery, (_) => widget.onStep(dir));
    });
  }

  void _stop() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  Widget _btn(String sign, int dir, bool on, EcoTokens t) => Listener(
        onPointerDown: on ? (_) => _start(dir) : null,
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.center,
          child: Text(sign, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: on ? t.ink : t.line)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        _btn('\u2212', -1, widget.canDown, t),
        Expanded(child: Text(widget.label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, fontFeatures: [FontFeature.tabularFigures()]))),
        _btn('+', 1, widget.canUp, t),
      ]),
    );
  }
}

/// A foldable section with a title and a small preview on the right.
class EcoSection extends StatelessWidget {
  const EcoSection({super.key, required this.title, required this.open, required this.onToggle, required this.child, this.preview});
  final String title;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const Spacer(),
              if (preview != null && !open) Flexible(child: DefaultTextStyle.merge(style: TextStyle(color: t.mute, fontSize: 14), child: preview!)),
              const SizedBox(width: 6),
              AnimatedRotation(turns: open ? 0.5 : 0, duration: EcoMotion.fast, child: Icon(Icons.expand_more_rounded, color: t.mute)),
            ]),
          ),
        ),
        AnimatedSize(
          duration: EcoMotion.base,
          curve: EcoMotion.ease,
          alignment: Alignment.topCenter,
          child: open ? Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), child: child) : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

/// A settings row: title, optional subtitle, optional trailing widget.
class EcoRow extends StatelessWidget {
  const EcoRow({super.key, required this.title, this.subtitle, this.trailing, this.onTap, this.leading});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              if (subtitle != null) Text(subtitle!, style: TextStyle(color: t.mute, fontSize: 14)),
            ]),
          ),
          ?trailing,
        ]),
      ),
    );
  }
}

/// A rounded group that holds settings rows.
class EcoGroup extends StatelessWidget {
  const EcoGroup({super.key, required this.title, required this.children, this.hint});
  final String title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(title.toUpperCase(), style: TextStyle(color: t.mute, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.6)),
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
        if (hint != null) Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 0), child: Text(hint!, style: TextStyle(color: t.mute, fontSize: 13))),
      ]),
    );
  }
}
