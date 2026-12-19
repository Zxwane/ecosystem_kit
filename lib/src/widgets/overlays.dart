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
Future<bool> ecoConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirm = 'OK',
  String cancel = 'Cancel',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      final t = EcoTokens.of(ctx);
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.15)),
            if (message != null) ...[const SizedBox(height: 8), Text(message, style: TextStyle(color: t.mute, fontSize: 16))],
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: EcoButton(label: cancel, kind: EcoButtonKind.plain, height: 46, onTap: () => Navigator.pop(ctx, false))),
              const SizedBox(width: 10),
              Expanded(
                child: danger
                    ? Material(
                        color: t.now,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.pop(ctx, true),
                          child: SizedBox(height: 46, child: Center(child: Text(confirm, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)))),
                        ),
                      )
                    : EcoButton(label: confirm, height: 46, onTap: () => Navigator.pop(ctx, true)),
              ),
            ]),
          ]),
        ),
      );
    },
  );
  return r ?? false;
}

/// A slim pill message near the bottom of the screen, with an optional Undo.
class EcoToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(BuildContext context, String message, {String? action, VoidCallback? onAction, Duration duration = const Duration(seconds: 4)}) {
    hide();
    final overlay = Overlay.of(context, rootOverlay: true);
    final t = EcoTokens.of(context);
    _entry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: 24,
        right: 24,
        bottom: 96 + MediaQuery.paddingOf(ctx).bottom,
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
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
    _timer = Timer(duration, hide);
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
