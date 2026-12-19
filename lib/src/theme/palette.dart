import 'dart:math' as math;
import 'package:flutter/material.dart';

/// One named colour that blocks, tags and phases can wear, with the ink that
/// reads well on top of it.
class EcoColor {
  const EcoColor(this.key, this.name, this.color, this.ink);
  final String key;
  final String name;
  final Color color;
  final Color ink;
}

/// The shared palette. Keys match the ones stored in the database
/// (sun, coral, rose, grape, sky, teal, leaf, slate).
class EcoPalette {
  static const sun = EcoColor('sun', 'Sunflower', Color(0xFFFFC21A), Color(0xFF2A1E00));
  static const coral = EcoColor('coral', 'Coral', Color(0xFFFF6F4F), Colors.white);
  static const rose = EcoColor('rose', 'Rose', Color(0xFFEC5A92), Colors.white);
  static const grape = EcoColor('grape', 'Grape', Color(0xFF8D63F2), Colors.white);
  static const sky = EcoColor('sky', 'Sky', Color(0xFF3A8BFF), Colors.white);
  static const teal = EcoColor('teal', 'Teal', Color(0xFF14B0A2), Colors.white);
  static const leaf = EcoColor('leaf', 'Leaf', Color(0xFF3AAA55), Colors.white);
  static const slate = EcoColor('slate', 'Slate', Color(0xFF6C7385), Colors.white);

  static const all = [sun, coral, rose, grape, sky, teal, leaf, slate];
  static final Map<String, EcoColor> _byKey = {for (final c in all) c.key: c};

  /// Looks a colour up by key. Unknown keys fall back to [fallback] (sky).
  static EcoColor of(String? key, {EcoColor fallback = sky}) => _byKey[key] ?? fallback;
  static bool has(String? key) => _byKey.containsKey(key);

  /// Fixed colours for the wake and sleep anchors and the now line.
  static const wake = Color(0xFFFFC21A);
  static const wakeInk = Color(0xFF2A1E00);
  static const sleep = Color(0xFF5B5FD6);
  static const midnight = Color(0xFF5F6FB8);
  static const now = Color(0xFFFF5A3C);
  static const warn = Color(0xFFE0A400);
}

/// Colour maths shared by the theme (WCAG contrast, mixing, tuning).
class EcoColorMath {
  static double _lin(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  static double luminance(Color c) => 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

  static double contrast(Color a, Color b) {
    final x = luminance(a), y = luminance(b);
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
  }

  static Color mix(Color a, Color b, double f) => Color.lerp(a, b, f.clamp(0, 1))!;

  /// Moves [c] toward [to] in small steps until it reaches [min] contrast on [bg].
  static Color tune(Color c, Color bg, Color to, double min) {
    var f = 0.0;
    var x = c;
    while (contrast(x, bg) < min && f < 1) {
      f += 0.04;
      x = mix(c, to, f);
    }
    return x;
  }

  /// Ink for text or icons sitting on a filled [accent].
  static Color inkOn(Color accent) =>
      contrast(accent, Colors.white) >= 2.6 ? Colors.white : mix(accent, Colors.black, 0.84);

  static Color? parseHex(String? hex) {
    final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex?.trim() ?? '');
    if (m == null) return null;
    return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
  }

  static String toHex(Color c) {
    String h(double v) => (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${h(c.r)}${h(c.g)}${h(c.b)}';
  }
}
