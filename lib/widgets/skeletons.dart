import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/tokens.dart';
import 'inset_group.dart';

/// Shimmer wrapper. Static when the user asked for reduced motion.
class _Shimmer extends StatelessWidget {
  const _Shimmer({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final base = Color.alphaBlend(t.fill, t.surface);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return ColorFiltered(
        colorFilter: ColorFilter.mode(base, BlendMode.srcIn),
        child: child,
      );
    }
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: t.surface,
      child: child,
    );
  }
}

Widget _block(double h, {double? w, double r = 6}) => Container(
  height: h,
  width: w,
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(r),
  ),
);

/// Same geometry as an ArticleRow.
class ArticleRowSkeleton extends StatelessWidget {
  const ArticleRowSkeleton({super.key, this.withImage = true});
  final bool withImage;

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Z.lg, Z.md, Z.lg, Z.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _block(13, w: 90),
                  const SizedBox(height: Z.sm),
                  _block(17),
                  const SizedBox(height: 5),
                  _block(17),
                  const SizedBox(height: 5),
                  _block(17, w: 120),
                  const SizedBox(height: Z.md),
                  _block(13, w: 110),
                ],
              ),
            ),
            if (withImage) ...[
              const SizedBox(width: Z.md),
              _block(Z.thumb, w: Z.thumb, r: Z.rImage),
            ],
          ],
        ),
      ),
    );
  }
}

/// Same geometry as a HeroCard (16:10, radius `card`).
class HeroSkeleton extends StatelessWidget {
  const HeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Z.pageInset),
      child: _Shimmer(
        child: AspectRatio(aspectRatio: 16 / 10, child: _block(0, r: Z.rCard)),
      ),
    );
  }
}

/// A grouped list of [count] row skeletons.
class RowsSkeleton extends StatelessWidget {
  const RowsSkeleton({super.key, this.count = 4});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat berita',
      child: InsetGroup(
        children: [for (var i = 0; i < count; i++) const ArticleRowSkeleton()],
      ),
    );
  }
}
