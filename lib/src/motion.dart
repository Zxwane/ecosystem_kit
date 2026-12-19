import 'package:flutter/animation.dart';

/// Shared motion: one easing for almost everything, a springy one for pops,
/// and a few standard lengths. Keep motion steady, never sideways drift.
class EcoMotion {
  static const ease = Cubic(0.2, 0.8, 0.2, 1);
  static const pop = Cubic(0.2, 0.8, 0.2, 1.4);
  static const fast = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 300);
  static const sheet = Duration(milliseconds: 340);
  static const slow = Duration(milliseconds: 420);
}
