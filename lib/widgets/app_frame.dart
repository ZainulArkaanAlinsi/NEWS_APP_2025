import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Keeps the app a phone-like column on wide windows (desktop and web).
///
/// Everything below it, including sheets, dialogs and toasts, lives inside
/// the column. `MediaQuery.size` is narrowed too, so widgets that size
/// themselves from the screen width (hero images, detail photo) stay in
/// proportion.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    if (width <= Z.maxContentWidth) return child;

    final t = context.zer;
    return ColoredBox(
      color: t.frameBackdrop,
      child: Center(
        child: Container(
          width: Z.maxContentWidth,
          foregroundDecoration: BoxDecoration(
            border: Border.symmetric(
              vertical: BorderSide(color: t.separator, width: Z.hairline),
            ),
          ),
          child: MediaQuery(
            data: media.copyWith(
              size: Size(Z.maxContentWidth, media.size.height),
            ),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
