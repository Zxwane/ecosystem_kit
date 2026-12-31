import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../motion.dart';
import '../theme/eco_theme.dart';

/// Holds the place of content that is still on its way. Wrap the part that
/// waits, and put an [EcoBone] where each word, number or picture will land.
/// Real content can stand beside the bones.
///
/// Bones breathe in place, all in step, and hold still with reduced motion.
class EcoSkeleton extends StatefulWidget {
  const EcoSkeleton({super.key, required this.child, this.label = 'Loading'});
  final Widget child;

  /// What a screen reader says in place of the bones.
  final String? label;

  @override
  State<EcoSkeleton> createState() => _EcoSkeletonState();
}

class _EcoSkeletonState extends State<EcoSkeleton> with SingleTickerProviderStateMixin {
  static const _breath = Duration(milliseconds: 1600);

  late final AnimationController _c = AnimationController(vsync: this, duration: _breath);

  /// From faint to full and back. A new skeleton fades in first, so an
  /// answer that comes at once doesn't flash.
  late final Animation<double> _glow = _c.drive(Animatable.fromCallback((v) {
    final age = (_c.lastElapsedDuration ?? Duration.zero).inMilliseconds / EcoMotion.fast.inMilliseconds;
    return math.min(1.0, age) * (.7 - .3 * math.cos(v * 2 * math.pi));
  }));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      // Going by the clock keeps every skeleton on the screen in step.
      _c.value = DateTime.now().millisecondsSinceEpoch % _breath.inMilliseconds / _breath.inMilliseconds;
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final body = _Glow(glow: still ? kAlwaysCompleteAnimation : _glow, child: widget.child);
    return widget.label == null ? body : Semantics(label: widget.label, child: body);
  }
}

class _Glow extends InheritedWidget {
  const _Glow({required this.glow, required super.child});
  final Animation<double> glow;
  @override
  bool updateShouldNotify(_Glow old) => glow != old.glow;
}

/// One grey shape in an [EcoSkeleton], standing in for one thing. On its own
/// it breathes too.
class EcoBone extends StatelessWidget {
  /// A box, a bar or, with a [radius] of half its size, a circle.
  const EcoBone({super.key, this.width, this.height, this.radius = 8})
      : sample = null,
        style = null;

  /// A line of text. It takes exactly the room [sample] would in [style], so
  /// nothing moves when the real words land.
  const EcoBone.text(String this.sample, {super.key, this.style})
      : width = null,
        height = null,
        radius = 5;

  final double? width;
  final double? height;
  final double radius;
  final String? sample;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Glow>() == null ? EcoSkeleton(child: Builder(builder: _shape)) : _shape(context);

  Widget _shape(BuildContext context) {
    final glow = context.dependOnInheritedWidgetOfExactType<_Glow>()!.glow;
    final t = EcoTokens.of(context);
    final shape = DecoratedBox(decoration: BoxDecoration(color: t.ink.withValues(alpha: .16), borderRadius: BorderRadius.circular(radius)));
    final words = sample;
    if (words == null) return FadeTransition(opacity: glow, child: SizedBox(width: width, height: height, child: shape));
    final s = DefaultTextStyle.of(context).style.merge(style);
    // The bar is as tall as the letters, not the whole line.
    final tall = MediaQuery.textScalerOf(context).scale(s.fontSize ?? 14) * .72;
    return ExcludeSemantics(
      child: Stack(alignment: Alignment.center, children: [
        Text(words, maxLines: 1, softWrap: false, overflow: TextOverflow.clip, style: s.copyWith(color: Colors.transparent)),
        Positioned.fill(child: Center(child: SizedBox(width: double.infinity, height: tall, child: FadeTransition(opacity: glow, child: shape)))),
      ]),
    );
  }
}

/// Rows on their way: [count] panels like the ones a list shows, each with a
/// picture's place, a title and a line under it.
class EcoSkeletonRows extends StatelessWidget {
  const EcoSkeletonRows({super.key, this.count = 5, this.gap = 8, this.radius = 18, this.lead = 44, this.leadRadius = 14, this.padding = const EdgeInsets.all(14), this.panel = true});
  final int count;
  final double gap;
  final double radius;

  /// The picture's or icon's size, or 0 for none.
  final double lead;
  final double leadRadius;
  final EdgeInsets padding;

  /// False for a list whose rows have no panel behind them.
  final bool panel;

  /// Titles of different lengths, as real ones are.
  static const _titles = ['A longer title here', 'A short one', 'Something between', 'A title', 'Another longer title'];
  static const _subs = ['A line under it', 'A longer line under this one', 'One line', 'A line of words', 'Some words'];

  @override
  Widget build(BuildContext context) {
    final t = EcoTokens.of(context);
    return EcoSkeleton(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < count; i++)
          Container(
            margin: EdgeInsets.only(top: i == 0 ? 0 : gap),
            padding: padding,
            decoration: panel ? BoxDecoration(color: t.panel, borderRadius: BorderRadius.circular(radius)) : null,
            child: Row(children: [
              if (lead > 0) ...[EcoBone(width: lead, height: lead, radius: leadRadius), const SizedBox(width: 12)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  EcoBone.text(_titles[i % _titles.length], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  EcoBone.text(_subs[i % _subs.length], style: const TextStyle(fontSize: 14)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}
