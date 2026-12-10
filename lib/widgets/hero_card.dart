import 'package:flutter/material.dart';

import '../models/article.dart';
import '../pages/detail_page.dart';
import '../theme/tokens.dart';
import '../utils/formatting.dart';
import 'article_image.dart';
import 'pressable.dart';

/// Lead story: 4:3 photo with a bottom scrim and the publisher, headline
/// and time on top. Without a photo it is a `surface` card.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.article, this.onTap});

  final Article article;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final hasImage = article.imageUrl != null;
    final time = shortTime(article.publishedAt);
    final publisher = article.publisherName;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final lines = scale > 1.15 ? 2 : 3;
    final onImage = hasImage ? Colors.white : null;

    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Signature: the one place the crimson accent marks content.
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Z.sm,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                // Light-mode crimson in both themes: white on it is 4.96:1
                // (the brighter dark accent would only give 3.2:1).
                color: ZerTokens.light.accent,
                borderRadius: BorderRadius.circular(Z.xs + 2),
              ),
              child: Text('UTAMA', style: t.kicker.copyWith(color: t.onAccent)),
            ),
            if (publisher != null) ...[
              const SizedBox(width: Z.sm),
              Flexible(
                child: Text(
                  publisher.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.kicker.copyWith(
                    color: hasImage ? Colors.white : t.secondaryLabel,
                  ),
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Z.xs),
          child: Text(
            article.title,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: t.title1.copyWith(color: onImage ?? t.label),
          ),
        ),
        if (time != null)
          Text(
            time,
            style: t.footnote.copyWith(
              color: hasImage ? Colors.white70 : t.secondaryLabel,
            ),
          ),
      ],
    );

    final card = hasImage
        ? AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ArticleImage(article.imageUrl!),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(0, -0.1),
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xD9000000)],
                    ),
                  ),
                ),
                Positioned(left: Z.lg, right: Z.lg, bottom: Z.lg, child: text),
              ],
            ),
          )
        : Padding(padding: const EdgeInsets.all(Z.lg), child: text);

    return Pressable(
      onTap: onTap ?? () => openArticleDetail(context, article),
      semanticLabel: [?publisher, article.title, ?time].join('. '),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: Z.pageInset),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(Z.rCard),
          boxShadow: t.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Z.rCard),
          child: card,
        ),
      ),
    );
  }
}
