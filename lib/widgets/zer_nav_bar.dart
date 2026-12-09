import 'package:flutter/material.dart';

import '../theme/glass_surface.dart';
import '../theme/tokens.dart';

/// iOS large-title bar as a sliver. The big title (with an optional line
/// above it) collapses into a small centered title; a glass background and
/// hairline fade in once content has scrolled under it.
class ZerSliverBar extends StatelessWidget {
  const ZerSliverBar({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
    this.leading,
  });

  final String title;

  /// Small line above the large title (Beranda shows the date).
  final String? eyebrow;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final scaler = MediaQuery.textScalerOf(context);
    final large = scaler.scale(41) + Z.sm + (eyebrow != null ? scaler.scale(18) : 0);
    return SliverPersistentHeader(
      pinned: true,
      delegate: _BarDelegate(
        title: title,
        eyebrow: eyebrow,
        trailing: trailing,
        leading: leading,
        top: top,
        largeHeight: large,
        brightness: Theme.of(context).brightness,
      ),
    );
  }
}

class _BarDelegate extends SliverPersistentHeaderDelegate {
  _BarDelegate({
    required this.title,
    required this.eyebrow,
    required this.trailing,
    required this.leading,
    required this.top,
    required this.largeHeight,
    required this.brightness,
  });

  final Brightness brightness;
  final String title;
  final String? eyebrow;
  final Widget? trailing;
  final Widget? leading;
  final double top;
  final double largeHeight;

  static const double _row = Z.minTouch;

  @override
  double get minExtent => top + _row;
  @override
  double get maxExtent => top + _row + largeHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final t = context.zer;
    final p = (shrinkOffset / largeHeight).clamp(0.0, 1.0);
    final collapsed = shrinkOffset >= largeHeight - 1;
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: collapsed ? 1 : 0,
          child: GlassSurface(
            border: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(height: Z.hairline, color: t.separator),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: top,
          height: _row,
          child: Row(
            children: [
              SizedBox(
                width: Z.pageInset,
                child: leading == null ? null : Center(child: leading),
              ),
              Expanded(
                child: Opacity(
                  opacity: collapsed ? 1 : 0,
                  child: Center(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.headline,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: Z.sm),
                child: trailing ?? const SizedBox(width: Z.pageInset - Z.sm),
              ),
            ],
          ),
        ),
        Positioned(
          left: Z.pageInset,
          right: Z.pageInset,
          bottom: 0,
          height: largeHeight,
          child: Opacity(
            opacity: (1 - p * 1.6).clamp(0.0, 1.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Text(
                    eyebrow!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.caption.copyWith(letterSpacing: 0.4),
                  ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.largeTitle,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(covariant _BarDelegate old) =>
      title != old.title ||
      eyebrow != old.eyebrow ||
      trailing != old.trailing ||
      leading != old.leading ||
      top != old.top ||
      largeHeight != old.largeHeight ||
      brightness != old.brightness;
}
