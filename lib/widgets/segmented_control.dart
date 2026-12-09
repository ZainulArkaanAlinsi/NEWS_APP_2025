import 'package:flutter/cupertino.dart';

import '../theme/tokens.dart';
import '../utils/haptics.dart';

/// iOS sliding segmented control: `fill` track, `surface` thumb.
class SegmentedControl<T extends Object> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.scrollable = false,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  /// Wraps the control in a horizontal scroll view for many segments.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final control = CupertinoSlidingSegmentedControl<T>(
      groupValue: value,
      backgroundColor: t.fill,
      thumbColor: t.dark ? t.surfaceElevated : t.surface,
      padding: const EdgeInsets.all(2),
      onValueChanged: (v) {
        if (v == null || v == value) return;
        tick();
        onChanged(v);
      },
      children: {
        for (final e in options.entries)
          e.key: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Z.md,
                vertical: Z.xs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  e.value,
                  maxLines: 1,
                  style: t.footnote.copyWith(
                    color: t.label,
                    fontWeight: e.key == value
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      },
    );
    if (!scrollable) return SizedBox(width: double.infinity, child: control);
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: control,
      ),
    );
  }
}
