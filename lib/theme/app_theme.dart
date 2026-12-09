import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'tokens.dart';

/// Builds the app [ThemeData] from [ZerTokens].
abstract final class ZerTheme {
  static ThemeData get light => _build(ZerTokens.light);
  static ThemeData get dark => _build(ZerTokens.darkTokens);

  static ThemeData _build(ZerTokens t) {
    final brightness = t.dark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: t.accent,
      onPrimary: t.onAccent,
      secondary: t.accent,
      onSecondary: t.onAccent,
      error: t.danger,
      onError: t.onAccent,
      surface: t.surface,
      onSurface: t.label,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: t.separator,
      extensions: [t],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: t.accent,
        scaffoldBackgroundColor: t.background,
        barBackgroundColor: t.glassTint,
        textTheme: CupertinoTextThemeData(
          primaryColor: t.accent,
          textStyle: t.body,
          navTitleTextStyle: t.headline,
          navLargeTitleTextStyle: t.largeTitle,
          actionTextStyle: t.callout.copyWith(color: t.accent),
        ),
      ),
    );
  }
}
