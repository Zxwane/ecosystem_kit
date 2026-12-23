import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../icons.dart';
import '../motion.dart';
import '../theme/eco_theme.dart';

/// A pill chip. Filled with the accent when [selected].
class EcoChip extends StatelessWidget {
  const EcoChip({super.key, required this.label, this.selected = false, this.onTap, this.icon, this.height = 44});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final fg = selected ? t.sunInk : t.ink;
    return Material(
      color: selected ? t.sun : t.panel,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[EcoIcon(icon!, size: 18, color: fg), const SizedBox(width: 6)],
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: fg, fontSize: 15)),
          ]),
        ),
      ),
    );
  }
}

/// A 44 by 44 rounded square icon button on the panel colour.
class EcoIconButton extends StatelessWidget {
  const EcoIconButton({super.key, required this.icon, this.onTap, this.tooltip, this.size = 44, this.color});
  final String icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final b = Material(
      color: t.panel,
      borderRadius: BorderRadius.circular(size * 0.32),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(width: size, height: size, child: Center(child: EcoIcon(icon, size: 22, color: color ?? t.ink))),
      ),
    );
    return tooltip == null ? b : Tooltip(message: tooltip!, child: b);
  }
}

enum EcoButtonKind { primary, plain, danger, quiet }

/// The standard big button: 52 tall, 16 radius, bold label.
class EcoButton extends StatelessWidget {
  const EcoButton({super.key, required this.label, this.onTap, this.kind = EcoButtonKind.primary, this.icon, this.expand = false, this.height = 52, this.padX = 20, this.shrink = false});
  final String label;
  /// Shrinks a label that doesn't fit, instead of cutting it short.
  final bool shrink;
  /// Side padding; the editor's Delete and Duplicate use 14, like the page.
  final double padX;
  final VoidCallback? onTap;
  final EcoButtonKind kind;
  final String? icon;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final (bg, fg) = switch (kind) {
      EcoButtonKind.primary => (t.sun, t.sunInk),
      EcoButtonKind.plain => (t.panel, t.ink),
      EcoButtonKind.danger => (Colors.transparent, t.now),
      EcoButtonKind.quiet => (Colors.transparent, t.mute),
    };
    final child = Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icon != null) ...[EcoIcon(icon!, size: 20, color: fg), const SizedBox(width: 8)],
      Flexible(
        child: shrink
            ? FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: fg)))
            : Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: fg)),
      ),
    ]);
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(height: height, padding: EdgeInsets.symmetric(horizontal: padX), alignment: Alignment.center, child: child),
        ),
      ),
    );
  }
}

/// The round coloured tile used for blocks. [height] above 64 stretches it into a capsule.
class EcoTile extends StatelessWidget {
  const EcoTile({super.key, required this.icon, required this.color, required this.ink, this.size = 64, this.height, this.outlined = false});
  final String icon;
  final Color color;
  final Color ink;
  final double size;
  final double? height;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final h = height ?? size;
    return AnimatedContainer(
      duration: EcoMotion.fast,
      curve: EcoMotion.ease,
      width: size,
      height: h,
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : color,
        borderRadius: BorderRadius.circular(size / 2),
        border: outlined ? Border.all(color: color, width: 3) : null,
      ),
      alignment: Alignment.center,
      child: outlined ? null : EcoIcon(icon, size: size * 0.44, color: ink),
    );
  }
}

/// A round tick that fills with [color] and pops when switched on.
class EcoCheck extends StatefulWidget {
  const EcoCheck({super.key, required this.value, required this.color, required this.ink, this.onChanged, this.size = 28, this.semanticLabel});
  final bool value;
  final Color color;
  final Color ink;
  final ValueChanged<bool>? onChanged;
  final double size;
  final String? semanticLabel;

  @override
  State<EcoCheck> createState() => _EcoCheckState();
}

class _EcoCheckState extends State<EcoCheck> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

  @override
  void didUpdateWidget(EcoCheck old) {
    super.didUpdateWidget(old);
    if (widget.value && !old.value) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: widget.value,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onChanged == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onChanged!(!widget.value);
              },
        child: SizedBox(
          width: 46,
          height: 46,
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, child) {
                final v = _c.value;
                final s = v == 0 ? 1.0 : 1 + 0.25 * EcoMotion.pop.transform(v < .5 ? v * 2 : (1 - v) * 2);
                return Transform.scale(scale: s, child: child);
              },
              child: AnimatedContainer(
                duration: EcoMotion.fast,
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.value ? widget.color : Colors.transparent,
                  border: Border.all(color: widget.color, width: 2.5),
                ),
                alignment: Alignment.center,
                child: widget.value ? EcoIcon('check', size: widget.size * 0.57, color: widget.ink, stroke: 3) : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of equal options in one pill track (like Day or Inbox).
class EcoSegmented<T> extends StatelessWidget {
  const EcoSegmented({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(999)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(o.$1),
              child: AnimatedContainer(
                duration: EcoMotion.fast,
                curve: EcoMotion.ease,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: o.$1 == value ? t.sun : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                child: Text(o.$2, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: o.$1 == value ? t.sunInk : t.ink)),
              ),
            ),
          ),
      ]),
    );
  }
}

/// A quiet empty state with an optional action.
class EcoEmpty extends StatelessWidget {
  const EcoEmpty({super.key, required this.title, required this.text, this.art, this.action, this.onAction});
  final String title;
  final String text;
  final Widget? art;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (art != null) ...[art!, const SizedBox(height: 18)],
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.1)),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center, style: TextStyle(color: t.mute, fontSize: 16)),
        if (action != null) ...[const SizedBox(height: 20), EcoButton(label: action!, onTap: onAction)],
      ]),
    );
  }
}
