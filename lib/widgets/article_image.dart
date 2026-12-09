import 'package:flutter/cupertino.dart';

import '../theme/tokens.dart';

/// Network photo that never throws: a quiet `fill` block while loading or
/// when the image fails.
class ArticleImage extends StatelessWidget {
  const ArticleImage(this.url, {super.key, this.fit = BoxFit.cover});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final placeholder = ColoredBox(
      color: t.fill,
      child: Center(
        child: Icon(CupertinoIcons.photo, color: t.tertiaryLabel, size: 24),
      ),
    );
    return Image.network(
      url,
      fit: fit,
      excludeFromSemantics: true,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, _, _) => placeholder,
      frameBuilder: (context, child, frame, sync) {
        if (sync) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            placeholder,
            AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: context.motion(Z.state),
              child: child,
            ),
          ],
        );
      },
    );
  }
}
