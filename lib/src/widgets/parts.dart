import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../icons.dart';
import '../motion.dart';
import '../theme/eco_theme.dart';

/// A sheet's title row: big title and a square close button.
class EcoSheetHeader extends StatelessWidget {
  const EcoSheetHeader({super.key, required this.title, this.onClose});
  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.15))),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Close',
          child: Material(
            color: t.panel,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onClose ?? () => Navigator.maybePop(context),
              child: SizedBox(width: 44, height: 44, child: Center(child: EcoIcon('x', size: 20, color: t.ink))),
            ),
          ),
        ),
      ]),
    );
  }
}

/// A foldable section with a line under it, a preview on the right while closed.
class EcoFold extends StatelessWidget {
  const EcoFold({super.key, required this.title, required this.open, required this.onToggle, required this.child, this.preview});
  final String title;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: preview == null ? const SizedBox() : DefaultTextStyle.merge(maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.mute, fontSize: 14, fontWeight: FontWeight.w500), child: preview!),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedRotation(turns: open ? 0.5 : 0, duration: const Duration(milliseconds: 200), child: EcoIcon('down', size: 20, color: t.mute)),
            ]),
          ),
        ),
        AnimatedSize(
          duration: EcoMotion.base,
          curve: EcoMotion.ease,
          alignment: Alignment.topCenter,
          child: open ? Padding(padding: const EdgeInsets.only(top: 2, bottom: 16), child: child) : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

/// A segmented control. Two options: the pick lifts onto the sheet colour.
/// Three or more: the pick fills with the accent.
class EcoSeg<T> extends StatelessWidget {
  const EcoSeg({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final three = options.length > 2;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: Semantics(
              button: true,
              selected: o.$1 == value,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(o.$1),
                child: AnimatedContainer(
                  duration: EcoMotion.fast,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: o.$1 == value ? (three ? t.sun : t.sheet) : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: o.$1 == value && !three ? const [BoxShadow(color: Color(0x26000000), blurRadius: 4, offset: Offset(0, 1))] : null,
                  ),
                  child: Text(o.$2, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: o.$1 == value && three ? t.sunInk : t.ink)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// A small rounded pick button, like the length presets.
class EcoPick extends StatelessWidget {
  const EcoPick({super.key, required this.label, required this.selected, required this.onTap, this.height = 40, this.radius = 12, this.width});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double radius;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: EcoMotion.fast,
          height: height,
          width: width,
          padding: width == null ? const EdgeInsets.symmetric(horizontal: 13) : null,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: selected ? t.sun : t.panel, borderRadius: BorderRadius.circular(radius)),
          child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: selected ? t.sunInk : t.ink)),
        ),
      ),
    );
  }
}

/// A minus, value, plus control. Holding a button repeats after 420ms.
class EcoStep extends StatefulWidget {
  const EcoStep({
    super.key,
    required this.label,
    required this.onStep,
    this.canDown = true,
    this.canUp = true,
    this.every = const Duration(milliseconds: 110),
    this.expand = false,
    this.bg,
    this.buttonWidth = 44,
    this.labelColor,
    this.downLabel = 'Less',
    this.upLabel = 'More',
  });
  final String label;
  /// Width of the minus and plus buttons (the page uses 36 in narrow cards).
  final double buttonWidth;
  final Color? labelColor;
  final String downLabel;
  final String upLabel;
  final void Function(int dir) onStep;
  final bool canDown;
  final bool canUp;
  final Duration every;
  final bool expand;
  final Color? bg;

  @override
  State<EcoStep> createState() => _EcoStepState();
}

class _EcoStepState extends State<EcoStep> {
  Timer? _wait;
  Timer? _rep;
  bool _held = false;

  void _stop() {
    _wait?.cancel();
    _rep?.cancel();
    _wait = _rep = null;
  }

  void _down(int dir) {
    _held = false;
    _stop();
    _wait = Timer(const Duration(milliseconds: 420), () {
      _held = true;
      _rep = Timer.periodic(widget.every, (_) {
        if ((dir < 0 && !widget.canDown) || (dir > 0 && !widget.canUp)) {
          _stop();
          return;
        }
        widget.onStep(dir);
      });
    });
  }

  void _up(int dir) {
    final held = _held;
    _stop();
    if (!held) {
      HapticFeedback.selectionClick();
      widget.onStep(dir);
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  Widget _b(String s, int dir, bool on, EcoTokens t, String label) => Semantics(
        button: true,
        enabled: on,
        label: label,
        child: Listener(
          onPointerDown: on ? (_) => _down(dir) : null,
          onPointerUp: on ? (_) => _up(dir) : null,
          onPointerCancel: (_) => _stop(),
          child: SizedBox(
            width: widget.buttonWidth,
            height: 42,
            child: Center(child: Opacity(opacity: on ? 1 : 0.3, child: Text(s, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: t.ink)))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    final v = Text(widget.label,
        textAlign: TextAlign.center, maxLines: 1, softWrap: false, overflow: TextOverflow.fade, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: widget.labelColor, fontFeatures: const [FontFeature.tabularFigures()]));
    return Container(
      height: 42,
      decoration: BoxDecoration(color: widget.bg ?? t.panel, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min, children: [
        _b('\u2212', -1, widget.canDown, t, widget.downLabel),
        if (widget.expand) Expanded(child: v) else SizedBox(width: 92, child: v),
        _b('+', 1, widget.canUp, t, widget.upLabel),
      ]),
    );
  }
}

/// A row with a label and the app's own switch.
class EcoSwitchRow extends StatelessWidget {
  const EcoSwitchRow({super.key, required this.label, required this.value, required this.onChanged, this.margin = const EdgeInsets.only(top: 10)});
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Container(
          margin: margin,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
            const SizedBox(width: 12),
            EcoToggle(value: value),
          ]),
        ),
      ),
    );
  }
}

/// The app's switch: a 50 by 30 track and a 24px knob.
class EcoToggle extends StatelessWidget {
  const EcoToggle({super.key, required this.value});
  final bool value;
  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 50,
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: value ? t.sun : t.line, borderRadius: BorderRadius.circular(999)),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 220),
        curve: const Cubic(0.2, 0.8, 0.2, 1.2),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(shape: BoxShape.circle, color: value ? t.sunInk : Colors.white, boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 3, offset: Offset(0, 1))]),
        ),
      ),
    );
  }
}

/// A settings row: an accent icon square, a bold line with a quiet line under it.
class EcoRow2 extends StatelessWidget {
  const EcoRow2({super.key, required this.icon, required this.title, this.subtitle, this.onTap, this.danger = false, this.chevron = true});
  final String icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: t.panel,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: danger ? t.now.withValues(alpha: 0.15) : t.sun, borderRadius: BorderRadius.circular(14)),
                alignment: Alignment.center,
                child: EcoIcon(icon, size: 22, color: danger ? t.now : t.sunInk),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: danger ? t.now : t.ink)),
                  if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: TextStyle(fontSize: 13, color: t.mute, height: 1.4))),
                ]),
              ),
              if (chevron && !danger) ...[const SizedBox(width: 8), EcoIcon('right', size: 20, color: t.mute)],
            ]),
          ),
        ),
      ),
    );
  }
}

/// A settings group: a small spaced heading and its contents.
class EcoGroup2 extends StatelessWidget {
  const EcoGroup2({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(title.toUpperCase(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: t.mute)),
        ),
        ...children,
      ]),
    );
  }
}

/// A quiet hint line.
class EcoHint extends StatelessWidget {
  const EcoHint(this.text, {super.key, this.top = 4});
  final String text;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(top: top), child: Text(text, style: TextStyle(fontSize: 14, color: EcoTokens.of(context).mute)));
}

/// The field look used across the forms (52 tall, line border, panel fill).
InputDecoration ecoField(BuildContext context, {String? hint, Color? fill}) {
  final t = EcoTokens.of(context);
  OutlineInputBorder b(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: 1.5));
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: fill ?? t.panel,
    counterText: '',
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
    enabledBorder: b(t.line),
    border: b(t.line),
    focusedBorder: b(t.acc),
    hintStyle: TextStyle(color: t.mute),
  );
}
