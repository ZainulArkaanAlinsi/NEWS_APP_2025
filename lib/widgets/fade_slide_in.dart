import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// New rows fade and slide 8 px up. Only the first [Z.staggerCount] are
/// staggered (40 ms apart); the rest appear immediately.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Animation<double>? _a;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    if (widget.index >= Z.staggerCount ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return;
    }
    final delay = Z.stagger * widget.index;
    final total = delay + Z.state;
    _c = AnimationController(vsync: this, duration: total)..forward();
    _a = CurvedAnimation(
      parent: _c!,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: Z.curve,
      ),
    );
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    if (a == null) return widget.child;
    return AnimatedBuilder(
      animation: a,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: a.value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - a.value)),
          child: child,
        ),
      ),
    );
  }
}
