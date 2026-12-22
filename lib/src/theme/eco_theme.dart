import 'package:flutter/material.dart';
import 'palette.dart';

/// The design tokens every app in the ecosystem paints with. Read them with
/// `EcoTokens.of(context)`.
@immutable
class EcoTokens extends ThemeExtension<EcoTokens> {
  const EcoTokens({
    required this.bg,
    required this.ink,
    required this.mute,
    required this.line,
    required this.panel,
    required this.sheet,
    required this.sun,
    required this.sunInk,
    required this.acc,
    required this.now,
  });

  /// Page background.
  final Color bg;
  /// Main text.
  final Color ink;
  /// Quiet text, times and hints.
  final Color mute;
  /// Hairlines and resting dotted lines.
  final Color line;
  /// Raised surfaces like chips and grouped panels.
  final Color panel;
  /// Bottom sheets and dialogs.
  final Color sheet;
  /// The accent fill (buttons, selected states).
  final Color sun;
  /// Ink on top of [sun].
  final Color sunInk;
  /// The accent as text on [bg], tuned for contrast.
  final Color acc;
  /// The now line and urgent marks.
  final Color now;

  static EcoTokens of(BuildContext context) => Theme.of(context).extension<EcoTokens>()!;

  factory EcoTokens.build({required Brightness brightness, Color accent = const Color(0xFFFFC21A)}) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF121210) : Colors.white;
    final isDefault = accent.toARGB32() == 0xFFFFC21A;
    final acc = isDefault
        ? (dark ? const Color(0xFFFFC21A) : const Color(0xFFB07C00))
        : dark
            ? EcoColorMath.tune(accent, const Color(0xFF121210), Colors.white, 3.2)
            : EcoColorMath.tune(accent, Colors.white, Colors.black, 3);
    return EcoTokens(
      bg: bg,
      ink: dark ? const Color(0xFFF3F0E6) : const Color(0xFF1B1A14),
      mute: dark ? const Color(0xFF9C9783) : const Color(0xFF77725F),
      line: dark ? const Color(0xFF2A2923) : const Color(0xFFECE8DC),
      panel: dark ? const Color(0xFF1C1B17) : const Color(0xFFF6F4EE),
      sheet: dark ? const Color(0xFF1A1915) : Colors.white,
      sun: accent,
      sunInk: isDefault ? const Color(0xFF2A1E00) : EcoColorMath.inkOn(accent),
      acc: acc,
      now: EcoPalette.now,
    );
  }

  @override
  EcoTokens copyWith({Color? bg, Color? ink, Color? mute, Color? line, Color? panel, Color? sheet, Color? sun, Color? sunInk, Color? acc, Color? now}) =>
      EcoTokens(
        bg: bg ?? this.bg,
        ink: ink ?? this.ink,
        mute: mute ?? this.mute,
        line: line ?? this.line,
        panel: panel ?? this.panel,
        sheet: sheet ?? this.sheet,
        sun: sun ?? this.sun,
        sunInk: sunInk ?? this.sunInk,
        acc: acc ?? this.acc,
        now: now ?? this.now,
      );

  @override
  EcoTokens lerp(ThemeExtension<EcoTokens>? other, double t) {
    if (other is! EcoTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return EcoTokens(
      bg: l(bg, other.bg),
      ink: l(ink, other.ink),
      mute: l(mute, other.mute),
      line: l(line, other.line),
      panel: l(panel, other.panel),
      sheet: l(sheet, other.sheet),
      sun: l(sun, other.sun),
      sunInk: l(sunInk, other.sunInk),
      acc: l(acc, other.acc),
      now: l(now, other.now),
    );
  }
}

/// Builds a full [ThemeData] around the shared tokens and the Outfit font.
class EcoTheme {
  static const fontFamily = 'Outfit';
  static const fontPackage = 'ecosystem_kit';

  static ThemeData build({required Brightness brightness, Color accent = const Color(0xFFFFC21A)}) {
    final t = EcoTokens.build(brightness: brightness, accent: accent);
    final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness).copyWith(
      primary: t.sun,
      onPrimary: t.sunInk,
      surface: t.bg,
      onSurface: t.ink,
      surfaceContainerHighest: t.panel,
      outline: t.line,
      error: t.now,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      package: fontPackage,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      splashFactory: InkSparkle.splashFactory,
      extensions: [t],
    );
    final text = base.textTheme.apply(bodyColor: t.ink, displayColor: t.ink, fontFamily: fontFamily, package: fontPackage);
    return base.copyWith(
      textTheme: text.copyWith(bodyMedium: text.bodyMedium?.copyWith(fontSize: 16, height: 1.45)),
      dividerColor: t.line,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.sheet,
        modalBackgroundColor: t.sheet,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        modalBarrierColor: const Color(0x73000000),
        showDragHandle: false,
        dragHandleColor: t.line,
      ),
      dialogTheme: DialogThemeData(backgroundColor: t.sheet, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.panel,
        hintStyle: TextStyle(color: t.mute),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.acc, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.sunInk : t.mute),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.sun : t.panel),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.sun : t.line),
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: t.acc, selectionHandleColor: t.acc, selectionColor: t.sun.withValues(alpha: 0.35)),
      snackBarTheme: SnackBarThemeData(backgroundColor: t.ink, contentTextStyle: TextStyle(color: t.bg, fontFamily: fontFamily, package: fontPackage)),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
  /// The black and white look: a true black (dark) or white (light) page,
  /// cool greys and thin lines. [accent] null is Default, white on black and
  /// black on white; any other app colour fills buttons and picked states.
  static ThemeData mono({required Brightness brightness, Color? accent, Color now = EcoPalette.now}) {
    final dark = brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF5F6F7) : const Color(0xFF0A0B0D);
    final bg = dark ? Colors.black : Colors.white;
    final sun = accent ?? ink;
    final t = EcoTokens(
      bg: bg,
      ink: ink,
      mute: const Color(0xFF8A8F98),
      line: dark ? const Color(0xFF1F2125) : const Color(0xFFE6E8EB),
      panel: dark ? const Color(0xFF111214) : const Color(0xFFF3F4F6),
      sheet: dark ? const Color(0xFF0B0C0E) : Colors.white,
      sun: sun,
      sunInk: accent == null ? bg : EcoColorMath.inkOn(accent),
      acc: accent == null ? ink : EcoColorMath.tune(accent, bg, dark ? Colors.white : Colors.black, dark ? 3.2 : 3),
      now: now,
    );
    final base = build(brightness: brightness, accent: sun);
    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
    return base.copyWith(
      extensions: [t],
      textTheme: text,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      dividerColor: t.line,
      colorScheme: base.colorScheme.copyWith(primary: t.sun, onPrimary: t.sunInk, surface: t.bg, onSurface: ink, surfaceContainerHighest: t.panel, outline: t.line, error: t.now),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(backgroundColor: t.sheet, modalBackgroundColor: t.sheet, modalBarrierColor: Color(dark ? 0x99000000 : 0x33000000)),
      dialogTheme: base.dialogTheme.copyWith(backgroundColor: t.sheet),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        fillColor: t.panel,
        hintStyle: TextStyle(color: t.mute),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.acc, width: 1)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.sunInk : t.mute),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.sun : t.panel),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.sun : t.line),
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: t.acc, selectionHandleColor: t.acc, selectionColor: t.acc.withValues(alpha: 0.25)),
      snackBarTheme: base.snackBarTheme.copyWith(backgroundColor: ink, contentTextStyle: TextStyle(color: bg, fontFamily: fontFamily, package: fontPackage)),
    );
  }
}
