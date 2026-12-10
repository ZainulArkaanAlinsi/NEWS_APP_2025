import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../utils/haptics.dart';
import 'pressable.dart';

/// Chip: 34 high, `fill` idle, inverted `label` selected (accent is kept for
/// primary actions; white on the dark accent is only 3.2:1), 40% disabled.
/// The tap area is padded to 44.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.selected = false,
    this.enabled = true,
    this.onTap,
    this.icon,
    this.onDisabledTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final VoidCallback? onDisabledTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final fg = selected ? t.background : t.label;
    final pill = AnimatedContainer(
      duration: context.motion(Z.state),
      curve: Z.curve,
      height: Z.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: Z.lg),
      decoration: BoxDecoration(
        color: selected ? t.label : t.fill,
        borderRadius: BorderRadius.circular(Z.rPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: Z.xs + 2),
          ],
          Text(
            label,
            style: t.callout.copyWith(
              color: fg,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      selected: selected,
      enabled: enabled,
      child: Pressable(
        scale: 0.96,
        onTap: enabled
            ? () {
                tick();
                onTap?.call();
              }
            : onDisabledTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Opacity(opacity: enabled ? 1 : 0.4, child: pill),
        ),
      ),
    );
  }
}
