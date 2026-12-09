import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// iOS inset-grouped container: rounded `surface`, hairline separators.
class InsetGroup extends StatelessWidget {
  const InsetGroup({super.key, required this.children, this.margin});

  final List<Widget> children;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Container(
      margin: margin ??
          const EdgeInsets.symmetric(horizontal: Z.pageInset),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(Z.rCard),
        boxShadow: t.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Z.rCard),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Container(
                  height: Z.hairline,
                  margin: const EdgeInsetsDirectional.only(start: Z.lg),
                  color: t.separator,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
