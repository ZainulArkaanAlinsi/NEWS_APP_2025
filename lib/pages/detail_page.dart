import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
  return Navigator.of(
    context,
  ).push(CupertinoPageRoute<void>(builder: (_) => DetailPage(article: article)));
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
    final time = shortTime(article.publishedAt);

    return Scaffold(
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
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.center,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0xB3000000)],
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
                      if (publisher != null || time != null)
                        Text(
                          [?publisher, ?time].join(' · '),
                          style: t.footnote.copyWith(
                            color: t.label,
                            fontWeight: FontWeight.w600,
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
                          color: t.accent,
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
