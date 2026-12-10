import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/news_controller.dart';
import '../models/article.dart';
import '../theme/glass_surface.dart';
import '../theme/tokens.dart';
import '../utils/article_actions.dart';
import '../utils/formatting.dart';
import '../widgets/article_image.dart';
import '../widgets/article_row.dart';

/// Pushes the detail page with the native iOS slide and swipe-back.
Future<void> openArticleDetail(BuildContext context, Article article) {
  return Navigator.of(context).push(
    CupertinoPageRoute<void>(builder: (_) => DetailPage(article: article)),
  );
}

/// Article detail: photo, real publisher and time, the publisher's own
/// summary, and a button to the original article.
class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    final width = MediaQuery.sizeOf(context).width;
    final top = MediaQuery.paddingOf(context).top;
    final hasImage = article.imageUrl != null;
    final publisher = article.publisherName;

    // White status bar icons over the photo; the theme default otherwise.
    final page = Scaffold(
      backgroundColor: t.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasImage)
                  SizedBox(
                    width: width,
                    height: width * 0.8 + top,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ArticleImage(article.imageUrl!),
                        // Top: keeps the glass toolbar readable on bright
                        // photos. Bottom: melts the photo into the page so
                        // light mode has no dark band above the headline.
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0, 0.25, 0.7, 1],
                              colors: [
                                const Color(0x66000000),
                                const Color(0x00000000),
                                t.background.withValues(alpha: 0),
                                t.background,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(height: top + Z.minTouch + Z.sm),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Z.pageInset,
                    Z.xl,
                    Z.pageInset,
                    Z.xxxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (publisher != null)
                        Text(
                          publisher.toUpperCase(),
                          style: t.kicker.copyWith(color: t.accent),
                        ),
                      if (article.publishedAt != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            detailTime(article.publishedAt!),
                            style: t.footnote,
                          ),
                        ),
                      const SizedBox(height: Z.sm),
                      Semantics(
                        header: true,
                        child: Text(article.title, style: t.title1),
                      ),
                      const SizedBox(height: Z.xl),
                      Text('Ringkasan dari penerbit', style: t.caption),
                      const SizedBox(height: Z.xs),
                      Text(
                        article.excerpt ??
                            'Penerbit tidak menyertakan ringkasan. Buka artikel '
                                'asli untuk membacanya.',
                        style: article.excerpt == null
                            ? t.body.copyWith(color: t.secondaryLabel)
                            : t.body,
                      ),
                      if (article.author != null) ...[
                        const SizedBox(height: Z.lg),
                        Text('Oleh ${article.author}', style: t.footnote),
                      ],
                      const SizedBox(height: Z.xxl),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoButton.filled(
                          color: t.accentFill,
                          minimumSize: const Size.fromHeight(Z.minTouch + 4),
                          borderRadius: BorderRadius.circular(Z.rField),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Z.lg,
                            vertical: Z.md,
                          ),
                          onPressed: () => openOriginal(article),
                          child: Text(
                            publisher == null
                                ? 'Baca selengkapnya di sumber asli'
                                : 'Baca selengkapnya di $publisher',
                            textAlign: TextAlign.center,
                            style: t.callout.copyWith(
                              color: t.onAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (article.copyright != null) ...[
                        const SizedBox(height: Z.lg),
                        Text(article.copyright!, style: t.caption),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: top + Z.xs,
            left: Z.md,
            right: Z.md,
            child: Row(
              children: [
                _ToolbarButton(
                  icon: CupertinoIcons.back,
                  label: 'Kembali',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                Obx(() {
                  final saved = Get.find<NewsController>().favoriteArticles.any(
                    (a) => a.url == article.url,
                  );
                  return _ToolbarButton(
                    icon: saved
                        ? CupertinoIcons.bookmark_fill
                        : CupertinoIcons.bookmark,
                    label: saved ? 'Hapus dari Disimpan' : 'Simpan',
                    active: saved,
                    onTap: () => toggleSaved(article),
                  );
                }),
                const SizedBox(width: Z.sm),
                _ToolbarButton(
                  icon: CupertinoIcons.share,
                  label: 'Bagikan',
                  onTap: () => shareArticle(article),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!hasImage) return page;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: page,
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = context.zer;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: Z.minTouch,
          height: Z.minTouch,
          child: GlassSurface(
            radius: Z.minTouch / 2,
            child: Icon(icon, size: 22, color: active ? t.accent : t.label),
          ),
        ),
      ),
    );
  }
}
