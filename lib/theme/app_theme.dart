import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/models.dart';

@immutable
class LiftLogPalette extends ThemeExtension<LiftLogPalette> {
  const LiftLogPalette({
    required this.bg,
    required this.surface,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
    required this.accentOn,
    required this.danger,
    required this.warn,
    required this.setNormal,
    required this.setDrop,
    required this.setMyo,
    required this.setCheat,
    required this.accentSoft,
  });

  final Color bg;
  final Color surface;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;
  final Color accentOn;
  final Color danger;
  final Color warn;
  final Color setNormal;
  final Color setDrop;
  final Color setMyo;
  final Color setCheat;
  final Color accentSoft;

  static const dark = LiftLogPalette(
    bg: Color(0xFF1A1A1A),
    surface: Color(0xFF2B2B2B),
    fg: Color(0xFFF3F3F3),
    muted: Color(0xFF949494),
    border: Color(0xFF3A3A3A),
    accent: Color(0xFF7EFFB2),
    accentOn: Color(0xFF0A2E18),
    danger: Color(0xFFE45757),
    warn: Color(0xFFE8C15A),
    setNormal: Color(0xFF4A4A4A),
    setDrop: Color(0xFFE45757),
    setMyo: Color(0xFF7A8CFF),
    setCheat: Color(0xFFE8C15A),
    accentSoft: Color(0x297EFFB2),
  );

  static const light = LiftLogPalette(
    bg: Color(0xFFF4F4F2),
    surface: Color(0xFFFFFFFF),
    fg: Color(0xFF1A1A1A),
    muted: Color(0xFF5F5F5F),
    border: Color(0xFFD8D8D4),
    accent: Color(0xFF0F8A4B),
    accentOn: Color(0xFFFFFFFF),
    danger: Color(0xFFC43C3C),
    warn: Color(0xFF9A7410),
    setNormal: Color(0xFF5A5A5A),
    setDrop: Color(0xFFC43C3C),
    setMyo: Color(0xFF3D4FD6),
    setCheat: Color(0xFF9A7410),
    accentSoft: Color(0x290F8A4B),
  );

  @override
  LiftLogPalette copyWith({
    Color? bg,
    Color? surface,
    Color? fg,
    Color? muted,
    Color? border,
    Color? accent,
    Color? accentOn,
    Color? danger,
    Color? warn,
    Color? setNormal,
    Color? setDrop,
    Color? setMyo,
    Color? setCheat,
    Color? accentSoft,
  }) {
    return LiftLogPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      fg: fg ?? this.fg,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      accentOn: accentOn ?? this.accentOn,
      danger: danger ?? this.danger,
      warn: warn ?? this.warn,
      setNormal: setNormal ?? this.setNormal,
      setDrop: setDrop ?? this.setDrop,
      setMyo: setMyo ?? this.setMyo,
      setCheat: setCheat ?? this.setCheat,
      accentSoft: accentSoft ?? this.accentSoft,
    );
  }

  @override
  LiftLogPalette lerp(ThemeExtension<LiftLogPalette>? other, double t) {
    if (other is! LiftLogPalette) return this;
    return LiftLogPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentOn: Color.lerp(accentOn, other.accentOn, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      setNormal: Color.lerp(setNormal, other.setNormal, t)!,
      setDrop: Color.lerp(setDrop, other.setDrop, t)!,
      setMyo: Color.lerp(setMyo, other.setMyo, t)!,
      setCheat: Color.lerp(setCheat, other.setCheat, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
    );
  }
}

/// Colors from Lift Log prototype `:root` oklch tokens (converted to sRGB).
/// Getters follow [AppColors.palette], which [LiftLogApp] updates with the theme.
abstract final class AppColors {
  static LiftLogPalette palette = LiftLogPalette.dark;

  static LiftLogPalette of(BuildContext context) {
    final fromTheme = Theme.of(context).extension<LiftLogPalette>();
    if (fromTheme != null) {
      palette = fromTheme;
      return fromTheme;
    }
    return palette;
  }

  static Color get bg => palette.bg;
  static Color get surface => palette.surface;
  static Color get fg => palette.fg;
  static Color get muted => palette.muted;
  static Color get border => palette.border;
  static Color get accent => palette.accent;
  static Color get accentOn => palette.accentOn;
  static Color get danger => palette.danger;
  static Color get warn => palette.warn;
  static Color get setNormal => palette.setNormal;
  static Color get setDrop => palette.setDrop;
  static Color get setMyo => palette.setMyo;
  static Color get setCheat => palette.setCheat;
  static Color get accentSoft => palette.accentSoft;
  static const radius = 12.0;
  static const radiusLg = 16.0;
}

Color colorForSetType(SetType type) => switch (type) {
  SetType.normal => AppColors.fg,
  SetType.drop => AppColors.setDrop,
  SetType.myo => AppColors.setMyo,
  SetType.cheat => AppColors.setCheat,
};

Color softForSetType(SetType type) => switch (type) {
  SetType.normal => AppColors.border,
  SetType.drop => AppColors.setDrop.withValues(alpha: 0.14),
  SetType.myo => AppColors.setMyo.withValues(alpha: 0.14),
  SetType.cheat => AppColors.setCheat.withValues(alpha: 0.14),
};

String get appFontFamily {
  if (kIsWeb) return 'Segoe UI';
  if (Platform.isIOS || Platform.isMacOS) return '.SF Pro Text';
  if (Platform.isWindows) return 'Segoe UI';
  return 'Roboto';
}

List<String> get appFontFallbacks => const [
  'SF Pro Text',
  'Segoe UI',
  'Helvetica Neue',
  'Roboto',
  'sans-serif',
];

List<String> get monoFontFallbacks => const [
  'SF Mono',
  'ui-monospace',
  'Menlo',
  'Consolas',
  'monospace',
];

TextStyle monoStyle({
  double fontSize = 14,
  FontWeight fontWeight = FontWeight.w500,
  Color? color,
  double? letterSpacing,
  double? height,
}) {
  return TextStyle(
    fontFamily: 'Consolas',
    fontFamilyFallback: monoFontFallbacks,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? AppColors.fg,
    letterSpacing: letterSpacing,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

ThemeData buildAppTheme({required bool light}) {
  final palette = light ? LiftLogPalette.light : LiftLogPalette.dark;
  AppColors.palette = palette;
  final brightness = light ? Brightness.light : Brightness.dark;

  final base = ThemeData(
    brightness: brightness,
    useMaterial3: true,
    scaffoldBackgroundColor: palette.bg,
    fontFamily: appFontFamily,
    extensions: [palette],
    colorScheme: ColorScheme(
      brightness: brightness,
      surface: palette.surface,
      primary: palette.accent,
      onPrimary: palette.accentOn,
      secondary: palette.accent,
      onSecondary: palette.accentOn,
      error: palette.danger,
      onError: Colors.white,
      onSurface: palette.fg,
      outline: palette.border,
    ),
  );

  final textTheme = base.textTheme.apply(
    bodyColor: palette.fg,
    displayColor: palette.fg,
    fontFamily: appFontFamily,
  );

  return base.copyWith(
    textTheme: textTheme,
    splashFactory: NoSplash.splashFactory,
    highlightColor: palette.fg.withValues(alpha: 0.06),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.bg,
      foregroundColor: palette.fg,
      elevation: 0,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radius),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radius),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radius),
        borderSide: BorderSide(color: palette.accent, width: 1.5),
      ),
      labelStyle: TextStyle(color: palette.muted),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dividerColor: palette.border,
  );
}
