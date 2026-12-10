import 'package:flutter/material.dart';

/// Fixed (theme independent) design tokens from docs/design/design-system.md.
abstract final class Z {
  // Spacing, 4-point grid.
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Horizontal page inset and gap between sections.
  static const double pageInset = 20;

  /// Widest the app column gets; wider windows center it (desktop/web).
  static const double maxContentWidth = 600;
  static const double sectionGap = 28;

  // Radius.
  static const double rImage = 14;
  static const double rCard = 20;
  static const double rSheet = 28;
  static const double rField = 14;
  static const double rPill = 999;
  static const double rTabBar = 28;

  // Sizes.
  static const double minTouch = 44;
  static const double pillHeight = 34;
  static const double fieldHeight = 44;
  static const double searchHeaderField = 52;
  static const double thumb = 84;
  static const double hairline = 0.5;
  static const double glassBlur = 24;
  static const double tabBarHeight = 64;
  static const double tabBarGap = 20;

  // Motion.
  static const Duration press = Duration(milliseconds: 150);
  static const Duration state = Duration(milliseconds: 250);
  static const Duration sheet = Duration(milliseconds: 350);
  static const Curve curve = Curves.easeOutCubic;
  static const Duration stagger = Duration(milliseconds: 40);
  static const int staggerCount = 6;

  /// Space the content needs at the bottom to clear the floating tab bar.
  static double tabBarClearance(BuildContext context) =>
      tabBarHeight + tabBarGap + MediaQuery.paddingOf(context).bottom + lg;
}

/// Theme dependent tokens, attached to `ThemeData.extensions`.
@immutable
class ZerTokens extends ThemeExtension<ZerTokens> {
  const ZerTokens({
    required this.dark,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.fill,
    required this.separator,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.accent,
    required this.accentFill,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.danger,
    required this.glassTint,
    required this.glassStroke,
    required this.barTint,
    required this.sheetBackground,
    required this.sheetGroup,
    required this.frameBackdrop,
  });

  final bool dark;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color fill;
  final Color separator;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color accent;

  /// Accent used as a FILL behind white text (buttons, capsules, badges).
  /// The same crimson in both themes: white on it is 4.96:1, while white on
  /// the brighter dark-mode `accent` would be only 3.2:1.
  final Color accentFill;
  final Color onAccent;
  final Color success;
  final Color warning;
  final Color danger;
  final Color glassTint;
  final Color glassStroke;

  /// Denser glass for the floating tab bar so labels stay legible over photos.
  final Color barTint;

  /// Modal sheets sit one tone above the page, their grouped rows one more.
  final Color sheetBackground;
  final Color sheetGroup;

  /// Area around the centered app column on wide windows.
  final Color frameBackdrop;

  static const light = ZerTokens(
    dark: false,
    background: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    fill: Color(0x1F767680),
    separator: Color(0x493C3C43),
    label: Color(0xFF0B0B0F),
    secondaryLabel: Color(0xFF6E6E73),
    tertiaryLabel: Color(0xFFAEAEB2),
    accent: Color(0xFFD7263D),
    accentFill: Color(0xFFD7263D),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF146A2A),
    warning: Color(0xFFB25000),
    danger: Color(0xFFD70015),
    glassTint: Color(0xB8FFFFFF),
    glassStroke: Color(0x99FFFFFF),
    barTint: Color(0xF5F9F9F9),
    sheetBackground: Color(0xFFF2F2F7),
    sheetGroup: Color(0xFFFFFFFF),
    frameBackdrop: Color(0xFFE5E5EA),
  );

  static const darkTokens = ZerTokens(
    dark: true,
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    surfaceElevated: Color(0xFF2C2C2E),
    fill: Color(0x3D767680),
    separator: Color(0x99545458),
    label: Color(0xFFF5F5F7),
    secondaryLabel: Color(0xFFA1A1A6),
    tertiaryLabel: Color(0xFF636366),
    accent: Color(0xFFFF4D5E),
    accentFill: Color(0xFFD7263D),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF30D158),
    warning: Color(0xFFFF9F0A),
    danger: Color(0xFFFF453A),
    glassTint: Color(0xB81C1C1E),
    glassStroke: Color(0x26FFFFFF),
    barTint: Color(0xF51C1C1E),
    sheetBackground: Color(0xFF1C1C1E),
    sheetGroup: Color(0xFF2C2C2E),
    frameBackdrop: Color(0xFF0A0A0B),
  );

  // Typography (iOS text styles, platform font).
  TextStyle _t(
    double size,
    double height,
    FontWeight w,
    double track, [
    Color? color,
  ]) => TextStyle(
    fontSize: size,
    height: height / size,
    fontWeight: w,
    letterSpacing: track,
    color: color ?? label,
  );

  TextStyle get largeTitle => _t(34, 41, FontWeight.w700, -0.4);
  TextStyle get title1 => _t(28, 34, FontWeight.w700, -0.3);
  TextStyle get title2 => _t(22, 28, FontWeight.w700, -0.2);
  TextStyle get title3 => _t(20, 25, FontWeight.w600, -0.2);
  TextStyle get headline => _t(17, 22, FontWeight.w600, -0.2);
  TextStyle get body => _t(17, 24, FontWeight.w400, -0.2);
  TextStyle get callout => _t(16, 21, FontWeight.w400, -0.1);
  TextStyle get subhead => _t(15, 20, FontWeight.w400, -0.1, secondaryLabel);
  TextStyle get footnote => _t(13, 18, FontWeight.w500, 0, secondaryLabel);
  TextStyle get caption => _t(12, 16, FontWeight.w500, 0, secondaryLabel);

  /// Publisher kicker above a headline: small caps feel, tracked, quiet.
  TextStyle get kicker => _t(12, 16, FontWeight.w700, 0.6, secondaryLabel);

  /// Card shadow: light theme only.
  List<BoxShadow> get cardShadow => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 24,
            offset: Offset(0, 6),
          ),
        ];

  List<BoxShadow> get tabBarShadow => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ];

  @override
  ZerTokens copyWith() => this;

  @override
  ZerTokens lerp(ThemeExtension<ZerTokens>? other, double t) =>
      other is ZerTokens && t >= 0.5 ? other : this;
}

extension ZerContext on BuildContext {
  ZerTokens get zer => Theme.of(this).extension<ZerTokens>()!;

  /// [d] unless the user asked for reduced motion.
  Duration motion(Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(this) ?? false ? Duration.zero : d;
}
