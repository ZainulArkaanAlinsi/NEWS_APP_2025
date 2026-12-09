import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Tap target with an iOS-like press: scales to 0.98 in 150 ms.
/// No Material ripple.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.scale = 0.98,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  final Stopwatch _held = Stopwatch();

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          _held
            ..reset()
            ..start();
          _set(true);
        },
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        // A long hold is not a tap (it may have opened a context menu).
        onTap: widget.onTap == null
            ? null
            : () {
                if (_held.elapsedMilliseconds < 500) widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: context.motion(Z.press),
          curve: Z.curve,
          child: widget.child,
        ),
      ),
    );
  }
}
