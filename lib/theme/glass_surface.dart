import 'dart:ui';

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Liquid-glass surface: blur + tint + 0.5 px edge + a faint top sheen.
///
/// Only for chrome that content scrolls under (tab bar, top bars, toolbars
/// over images). Falls back to a solid `surface` when high contrast or
/// "reduce transparency" is on.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 0,
    this.border = true,
    this.shape = BoxShape.rectangle,
    this.tint,
  });

  final Widget child;
  final double radius;
  final bool border;
  final BoxShape shape;

  /// Overrides the default `glassTint` (the tab bar uses a denser one).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final solid = MediaQuery.maybeHighContrastOf(context) ?? false;
    final br = BorderRadius.circular(radius);
    final side = border
        ? Border.all(color: t.glassStroke, width: Z.hairline)
        : null;

    Widget fill = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? t.surface : (tint ?? t.glassTint),
        borderRadius: shape == BoxShape.circle ? null : br,
        shape: shape,
        border: solid ? Border.all(color: t.separator, width: Z.hairline) : side,
        gradient: solid
            ? null
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [Color(0x14FFFFFF), Color(0x00FFFFFF)],
              ),
      ),
      child: child,
    );
    if (!solid) {
      fill = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: Z.glassBlur, sigmaY: Z.glassBlur),
        child: fill,
      );
    }
    return shape == BoxShape.circle
        ? ClipOval(child: fill)
        : ClipRRect(borderRadius: br, child: fill);
  }
}
