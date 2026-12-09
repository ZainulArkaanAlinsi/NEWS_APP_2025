import 'package:flutter/material.dart';

import '../models/article.dart';
import '../pages/detail_page.dart';
import '../theme/tokens.dart';
import '../utils/formatting.dart';
import 'article_image.dart';
import 'pressable.dart';

/// Lead story: 16:10 photo with a bottom scrim and the publisher, headline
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
    final lines = scale > 1.15 ? 3 : 4;
    final onImage = hasImage ? Colors.white : null;

    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (publisher != null)
          Text(
            publisher,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.footnote.copyWith(
              color: onImage ?? t.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Z.xs),
          child: Text(
            article.title,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: t.title2.copyWith(color: onImage ?? t.label),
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
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ArticleImage(article.imageUrl!),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: Z.lg,
                  right: Z.lg,
                  bottom: Z.lg,
                  child: text,
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(Z.lg),
            child: text,
          );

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
